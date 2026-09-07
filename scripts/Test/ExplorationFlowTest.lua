-- ============================================================================
-- ExplorationFlowTest：EXPLORATION 流程集成测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ExplorationFlowTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
-- 验证项：
--   1. HUD 菜单按钮 → PAUSE → 设置 → PLACEHOLDER → 返回 → PAUSE
--   2. INVENTORY（真实背包覆盖层）从 EXPLORATION 压入 → 返回 EXPLORATION
--   3. EXPLORATION 内存档 → 读档 → 恢复到 EXPLORATION（HP/SP 一致）
-- ============================================================================

local GameApp = require("GameApp")
local HudView = require("UI/HudView")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0
local hud_ = nil

local function check(cond, msg)
    if cond then
        print("[FlowTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[FlowTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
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

    if phase_ == 0 then
        if active() == "EXPLORATION" then
            check(true, "进入 EXPLORATION")
            phase_ = 1
        end
        return
    end

    -- 1. HUD 菜单按钮（走真实按钮回调）→ PAUSE
    if phase_ == 1 then
        hud_ = HudView.Get()
        hud_:OpenPause()
        phase_ = 2
        return
    end
    if phase_ == 2 then
        if active() == "PAUSE" then
            check(true, "HUD 菜单按钮 → PAUSE")
            phase_ = 3
        end
        return
    end

    -- PAUSE → 设置 → PLACEHOLDER
    if phase_ == 3 then
        states:PushState("PLACEHOLDER", { title = "设置", message = "设置功能尚未实现" })
        phase_ = 4
        return
    end
    if phase_ == 4 then
        if active() == "PLACEHOLDER" then
            check(true, "PAUSE → 设置 PLACEHOLDER")
            -- ESC 关闭
            states:GetState("PLACEHOLDER"):OnKeyDown(KEY_ESCAPE)
            phase_ = 5
        end
        return
    end
    if phase_ == 5 then
        if active() == "PAUSE" then
            check(true, "PLACEHOLDER 返回 → PAUSE")
            states:PopState() -- 关闭 PAUSE
            phase_ = 6
        end
        return
    end

    -- 2. 从 EXPLORATION 打开真实背包覆盖层（INVENTORY）
    if phase_ == 6 then
        if active() == "EXPLORATION" then
            check(true, "Pop PAUSE 返回 EXPLORATION")
            hud_:OpenInventory()
            phase_ = 7
        end
        return
    end
    if phase_ == 7 then
        if active() == "INVENTORY" then
            check(true, "背包覆盖层已打开（INVENTORY）")
            states:PopState()
            phase_ = 8
        end
        return
    end
    if phase_ == 8 then
        if active() == "EXPLORATION" then
            check(true, "背包关闭返回 EXPLORATION")
            phase_ = 9
        end
        return
    end

    -- 3. EXPLORATION 存档 → 读档恢复
    if phase_ == 9 then
        local session = app_:GetSession()
        session:SetHp(42)
        session:SetSp(33)
        local ok, err = app_:GetSaveSystem():Save(1)
        check(ok, "EXPLORATION 内保存槽位1" .. (err and ("（" .. err .. "）") or ""))
        phase_ = 10
        return
    end
    if phase_ == 10 then
        -- 模拟退出重启（丢弃内存进度）
        app_:SetSession(nil)
        app_:GetStory():Reset()
        local ok, err = app_:LoadGame(1)
        if not ok then
            return -- 等待文件写入稳定
        end
        check(true, "读取槽位1成功")
        check(active() == "EXPLORATION", "读档恢复到 EXPLORATION（当前=" .. active() .. "）")
        local s = app_:GetSession()
        check(s.hp == 42 and s.sp == 33, "读档恢复 HP=42 SP=33")
        local hud = HudView.Get()
        hud:RefreshStatusBars()
        check(hud.statusBars_.hpFill_.props.width == "42.0%", "读档后状态条 HP 42%")
        check(hud.statusBars_.spFill_.props.width == "33.0%", "读档后状态条 SP 33%")
        check(active() == "EXPLORATION" and app_:GetStates():GetState("EXPLORATION").controller_ ~= nil, "读档后 EXPLORATION 重建测试场景")
        phase_ = 11
        return
    end
    if phase_ == 11 then
        print(string.format("[FlowTest] 结果：%d 项失败", fail_))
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
    print("[FlowTest] 启动流程集成测试")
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
