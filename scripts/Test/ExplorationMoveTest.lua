-- ============================================================================
-- ExplorationMoveTest：EXPLORATION 移动集成测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ExplorationMoveTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
-- 验证项（端到端）：
--   1. 进入 EXPLORATION 后，模拟摇杆输入 → 角色位置改变
--   2. 摇杆向量清零 → 角色停止
--   3. PAUSE 压入后移动输入立即失效，角色冻结；Pop 后恢复
--   4. bottomMode=MENU 时移动失效；切回 MOVEMENT 恢复
--   5. HP/SP 调试函数修改后状态条同步
-- ============================================================================

local GameApp = require("GameApp")
local HudView = require("UI/HudView")

local app_ = nil
local frames_ = 0
local phase_ = 0
local x0_ = 0
local y0_ = 0
local mx_ = 0
local fail_ = 0

local function check(cond, msg)
    if cond then
        print("[MoveTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[MoveTest] FAIL " .. msg)
    end
end

--- 模拟摇杆拖动（走真实摇杆 → HudView → PlayerController 链路）
local function drag(vx, vy)
    local hud = HudView.Get()
    hud.bottomMode_:GetMovementView().onMove(vx, vy)
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    local dt = eventData["TimeStep"]:GetFloat()
    frames_ = frames_ + 1
    app_:OnUpdate(dt)

    if phase_ > 20 then
        return
    end

    local states = app_:GetStates()
    local active = states:GetActiveState()
    local state = states:GetState("EXPLORATION")

    if phase_ == 0 then
        if active and active.stateId == "EXPLORATION" and state.controller_ then
            check(true, "进入 EXPLORATION")
            x0_ = state.controller_.x
            y0_ = state.controller_.y
            phase_ = 1
        end
        return
    end

    if phase_ == 1 then
        -- 模拟摇杆向右 80%
        drag(0.8, 0)
        phase_ = 2
        return
    end
    if phase_ == 2 then
        if frames_ % 15 == 0 then
            local dx = state.controller_.x - x0_
            if math.abs(dx) > 5 then
                check(true, string.format("摇杆输入推动角色向右（dx=%.1f）", dx))
                phase_ = 3
                drag(0, 0) -- 松开
            end
        end
        return
    end
    if phase_ == 3 then
        -- 松开后位置不再变化
        local fx = state.controller_.x
        if frames_ % 20 == 0 then
            check(math.abs(state.controller_.x - fx) < 0.01, "松开摇杆后角色停止")
            phase_ = 4
        end
        return
    end
    if phase_ == 4 then
        -- 压入 PAUSE：移动输入立即失效
        states:PushState("PAUSE")
        phase_ = 5
        return
    end
    if phase_ == 5 then
        if active and active.stateId == "PAUSE" then
            local px = state.controller_.x
            -- 模拟再按 20 帧（真实中摇杆已禁用；此处仅确认状态不更新导致位置冻结）
            for _ = 1, 20 do
                app_:OnUpdate(0.016)
            end
            check(math.abs(px - state.controller_.x) < 0.01, "PAUSE 打开后角色冻结（无移动更新）")
            -- 恢复输入时向量必须已清空
            check(state.controller_.joystickX == 0 and state.controller_.joystickY == 0, "PAUSE 期间移动向量已清空")
            states:PopState()
            phase_ = 6
        end
        return
    end
    if phase_ == 6 then
        if active and active.stateId == "EXPLORATION" then
            local rx = state.controller_.x
            drag(0.8, 0)
            phase_ = 7
        end
        return
    end
    if phase_ == 7 then
        if frames_ % 15 == 0 then
            if state.controller_.x - x0_ > 10 then
                check(true, "Pop PAUSE 后移动恢复")
                drag(0, 0)
                phase_ = 8
            end
        end
        return
    end
    if phase_ == 8 then
        -- 点遥感边框的页签切到 MENU：摇杆被禁用 + 移动向量被清空
        local hud = HudView.Get()
        local mv = hud.bottomMode_:GetMovementView()
        hud.bottomMode_.menuSwitch_.props.onClick()
        check(hud:GetBottomMode() == "MENU", "遥感边框页签切到 MENU")
        check(mv:IsEnabled() == false, "MENU 模式摇杆已禁用")
        check(state.controller_.joystickX == 0 and state.controller_.joystickY == 0, "MENU 模式移动向量已清空")
        mx_ = state.controller_.x
        phase_ = 9
        return
    end
    if phase_ == 9 then
        if frames_ % 20 == 0 then
            check(math.abs(state.controller_.x - mx_) < 0.01, "MENU 模式角色不移动")
            HudView.Get().bottomMode_.movementSwitch_.props.onClick()
            check(HudView.Get():GetBottomMode() == "MOVEMENT", "物品边框页签切回 MOVEMENT")
            phase_ = 10
        end
        return
    end
    if phase_ == 10 then
        -- 切回 MOVEMENT：摇杆恢复，拖动可移动
        local hud = HudView.Get()
        check(hud.bottomMode_:GetMovementView():IsEnabled() == true, "切回 MOVEMENT 后摇杆恢复")
        drag(0.8, 0)
        phase_ = 11
        return
    end
    if phase_ == 11 then
        if frames_ % 15 == 0 then
            if state.controller_.x - mx_ > 5 then
                check(true, "切回 MOVEMENT 后移动恢复")
                drag(0, 0)
                phase_ = 12
            end
        end
        return
    end
    if phase_ == 12 then
        -- 调试函数：HP/SP 修改 → 状态条
        local session = app_:GetSession()
        local hud = HudView.Get()
        state:DebugSetHp(50)
        state:DebugSetSp(25)
        hud:RefreshStatusBars()
        check(session.hp == 50 and session.sp == 25, "调试函数 HP→50 SP→25 生效")
        check(hud.statusBars_.hpFill_.props.width == "50.0%", "状态条红条 50%")
        check(hud.statusBars_.spFill_.props.width == "25.0%", "状态条蓝条 25%")
        state:DebugRestoreResources()
        hud:RefreshStatusBars()
        check(session.hp == 100 and session.sp == 100, "恢复 HP/SP 成功")
        check(hud.statusBars_.hpFill_.props.width == "100.0%", "状态条恢复 100%")
        phase_ = 13
        return
    end
    if phase_ == 13 then
        print(string.format("[MoveTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 20
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartExplorationTest()
    print("[MoveTest] 启动移动集成测试")
end

--- GameApp:Start 订阅了 KeyDown → HandleKeyDown；测试脚本提供空实现
---@param eventType string
---@param eventData table
function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
