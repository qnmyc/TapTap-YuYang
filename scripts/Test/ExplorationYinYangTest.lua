-- ============================================================================
-- ExplorationYinYangTest：阴阳眼模式验收测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ExplorationYinYangTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
--
-- 覆盖验收项：
--   1  进入探索场景阴阳眼默认关闭
--   2  点击按钮可开启/关闭
--   3  开启后 SP 按配置速度（5/秒）下降
--   4  关闭后 SP 不再下降
--   5  暂停 / 覆盖层打开时 SP 不下降；内嵌对话播放时稳定扣除（v0.17.1 语义）
--   6  恢复探索后继续下降
--   7  SP 到 0 自动关闭且提示一次
--   8  SP 为 0 不能开启
--   9  三种测试对象按模式正确显隐
--   10 隐藏对象不进交互候选列表
--   11 重叠对象关闭阴阳眼后选中目标正确刷新
--   12 离开探索 / 进入战斗占位自动关闭
--   13 存档/读档不恢复「正在开启」瞬时状态
--   14 滤色层不遮挡输入、位于安全区内（结构断言；视觉另截图）
--   15 多次进出暂停不重复扣 SP
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")
local HudView = require("UI/HudView")
local YinYangSystem = require("Core/YinYangSystem")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0

local function check(cond, msg)
    if cond then
        print("[YYTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[YYTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function ex()
    return app_:GetStates():GetState("EXPLORATION")
end

local function yy()
    return app_:GetYinYang()
end

local function session()
    return app_:GetSession()
end

local function blocks()
    local ingame = app_:GetStates():GetState("IN_GAME")
    local scene = ingame and ingame:GetSceneView() or nil
    return scene and scene:GetYinYangBlocks() or {}
end

local function blockById(id)
    for _, b in ipairs(blocks()) do
        if b.data.id == id then
            return b
        end
    end
    return nil
end

--- 模拟点击阴阳眼按钮（走按钮 onClick，与真实点击同一入口）
local function clickYinYangButton()
    local hud = HudView.Get()
    if hud.yinyangBtn_ and hud.yinyangBtn_.props.onClick then
        hud.yinyangBtn_.props.onClick()
        return true
    end
    return false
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

    if phase_ > 40 then
        return
    end

    -- ============ 0. 进入探索，默认关闭 ============
    -- 注意：保留开场内嵌对话（storyActive_ 真实为 true），后续消耗断言
    -- 即在「对话播放中」进行——验证稳定扣除（v0.17.1 语义）。
    if phase_ == 0 then
        if active() == "EXPLORATION" and ex() and ex().controller_ then
            check(yy():IsActive() == false, "验收1 进入探索阴阳眼默认关闭")
            check(yy():IsAvailable() == true, "场景默认可用")
            check(ex().storyActive_ == true, "前置：内嵌对话播放中（真实流程）")
            local hud = HudView.Get()
            check(hud.yinyangBtn_ and not hud.yinyangBtn_:IsVisible(),
                "首次阴阳眼教程前按钮隐藏")
            session():SetFlag("yinyang_unlocked", true)
            hud:RefreshYinYangVisibility()
            check(hud.yinyangBtn_ and hud.yinyangBtn_:IsVisible(),
                "教程解锁后探索状态显示按钮")
            phase_ = 1
        end
        return
    end

    -- ============ 1-2. 点击按钮开启/关闭 ============
    if phase_ == 1 then
        clickYinYangButton()
        check(yy():IsActive() == true, "验收2 点击按钮开启阴阳眼")
        check(yy():GetLastReason() == YinYangSystem.REASON.PLAYER_TOGGLE, "变更原因=玩家切换")
        clickYinYangButton()
        check(yy():IsActive() == false, "验收2 再次点击关闭阴阳眼")
        phase_ = 2
        return
    end

    -- ============ 3. 开启后按配置速度扣 SP ============
    if phase_ == 2 then
        yy():TryEnable("TEST")
        local sp0 = session().sp
        app_:OnUpdate(0.4) -- EXPLORATION 栈顶 → 驱动 yinyang:Update(0.4)
        local sp1 = session().sp
        local cost = YinYangSystem.CONFIG.spCostPerSecond * 0.4
        check(math.abs((sp0 - sp1) - cost) < 0.001,
            string.format("验收3 开启后扣 SP=%.2f（期望 %.2f）", sp0 - sp1, cost))
        phase_ = 3
        return
    end

    -- ============ 4. 关闭后不再扣 ============
    if phase_ == 3 then
        yy():Disable("TEST")
        local sp0 = session().sp
        app_:OnUpdate(0.4)
        check(session().sp == sp0, "验收4 关闭后 SP 不下降")
        phase_ = 4
        return
    end

    -- ============ 5a. 暂停时不扣 ============
    if phase_ == 4 then
        yy():TryEnable("TEST")
        app_:GetStates():PushState("PAUSE")
        phase_ = 5
        return
    end
    if phase_ == 5 then
        if active() == "PAUSE" then
            local sp0 = session().sp
            for _ = 1, 10 do
                app_:OnUpdate(0.05)
            end
            check(session().sp == sp0, "验收5 暂停时 SP 不下降")
            check(yy():IsActive() == true, "暂停保留开启标记")
            app_:GetStates():PopState()
            phase_ = 6
        end
        return
    end

    -- ============ 6. 恢复探索后继续扣 ============
    if phase_ == 6 then
        if active() == "EXPLORATION" then
            local sp0 = session().sp
            app_:OnUpdate(0.2)
            check(session().sp < sp0, "验收6 恢复探索后继续扣 SP")
            yy():Disable("TEST")
            phase_ = 7
        end
        return
    end

    -- ============ 5b. 内嵌对话播放时稳定扣除（v0.17.1 语义） ============
    if phase_ == 7 then
        -- 前置：开场内嵌对话仍在播放（storyActive_=true），开启后应稳定扣
        check(ex().storyActive_ == true, "5b 前置：内嵌对话播放中")
        yy():TryEnable("TEST")
        local sp0 = session().sp
        app_:OnUpdate(0.4)
        local cost = YinYangSystem.CONFIG.spCostPerSecond * 0.4
        check(math.abs((sp0 - session().sp) - cost) < 0.001,
            string.format("5b 内嵌对话播放中稳定扣 SP=%.2f（期望 %.2f）", sp0 - session().sp, cost))
        -- 保留的宿主级暂停接口仍有效（未来 INVESTIGATION 等接入用）：
        yy():SetConsumptionPaused(true)
        local sp1 = session().sp
        app_:OnUpdate(0.4)
        check(session().sp == sp1, "5b 显式 SetConsumptionPaused(true) 停耗（预留接口）")
        yy():SetConsumptionPaused(false)
        local sp2 = session().sp
        app_:OnUpdate(0.2)
        check(session().sp < sp2, "5b 恢复后继续扣")
        yy():Disable("TEST")
        phase_ = 8
        return
    end

    -- ============ 7-8. SP 耗尽自动关闭 + 提示一次 + 不能开启 ============
    if phase_ == 8 then
        -- 拦截 Toast 计数
        local toastCount = 0
        local origShow = UI.Toast.Show
        UI.Toast.Show = function(msg, opts)
            toastCount = toastCount + 1
            return origShow(msg, opts)
        end

        session():SetSp(3)
        yy():TryEnable("TEST")
        app_:OnUpdate(1.0) -- 3 - 5 = 耗尽 → 自动关闭
        check(yy():IsActive() == false, "验收7 SP 耗尽自动关闭")
        check(yy():GetLastReason() == YinYangSystem.REASON.SP_DEPLETED, "原因=SP耗尽")
        check(session().sp == 0, "SP 已归零")
        check(toastCount == 1, "验收7 耗尽提示一次（count=" .. toastCount .. "）")

        -- SP=0 不能开启
        local ok, reason = yy():TryEnable("TEST")
        check(ok == false and reason == "no_sp", "验收8 SP 为 0 不能开启")

        UI.Toast.Show = origShow -- 还原
        phase_ = 9
        return
    end

    -- ============ 9. 三种对象显隐 ============
    if phase_ == 9 then
        session():SetSp(100)
        local white = blockById("block_white")
        local purple = blockById("block_purple")
        local yellow = blockById("block_yellow")
        check(white ~= nil and purple ~= nil and yellow ~= nil, "三个测试方块已注册")

        -- 关闭状态
        yy():Disable("TEST")
        check(yy():IsObjectVisible(white) == true, "验收9 NORMAL 白块普通可见")
        check(yy():IsObjectVisible(purple) == false, "验收9 YINYANG_ONLY 紫块普通隐藏")
        check(yy():IsObjectVisible(yellow) == true, "验收9 NORMAL_ONLY 黄块普通可见")
        check(purple.widget:IsVisible() == false, "紫块 widget 已隐藏")
        check(yellow.widget:IsVisible() == true, "黄块 widget 已显示")

        -- 开启状态
        yy():TryEnable("TEST")
        check(yy():IsObjectVisible(white) == true, "验收9 白块开启仍可见")
        check(yy():IsObjectVisible(purple) == true, "验收9 紫块开启可见")
        check(yy():IsObjectVisible(yellow) == false, "验收9 黄块开启隐藏")
        check(purple.widget:IsVisible() == true, "紫块 widget 已显示")
        check(yellow.widget:IsVisible() == false, "黄块 widget 已隐藏")
        yy():Disable("TEST")
        phase_ = 10
        return
    end

    -- ============ 10-11. 交互候选过滤 + 重叠选中刷新 ============
    -- 布局：白+紫重叠（1200,650），黄块独立（1000,550）
    if phase_ == 10 then
        -- 把角色移到白/紫重叠点
        ex().controller_.x = 1200
        ex().controller_.y = 650

        -- 关闭状态：白在候选，紫（YINYANG_ONLY）被显隐过滤
        yy():Disable("TEST")
        app_:OnUpdate(0.0001) -- 触发候选刷新
        local cands = ex():GetInteractCandidates()
        local hasWhite, hasPurple = false, false
        for _, c in ipairs(cands) do
            if c.data.id == "block_white" then hasWhite = true end
            if c.data.id == "block_purple" then hasPurple = true end
        end
        check(hasWhite, "验收10 关闭时白块在候选")
        check(hasPurple == false, "验收10 关闭时紫块不在候选（隐藏过滤）")

        -- 开启阴阳眼：紫块可见进入候选（与白块重叠）
        yy():TryEnable("TEST")
        app_:OnUpdate(0.0001)
        cands = ex():GetInteractCandidates()
        hasWhite, hasPurple = false, false
        for _, c in ipairs(cands) do
            if c.data.id == "block_white" then hasWhite = true end
            if c.data.id == "block_purple" then hasPurple = true end
        end
        check(hasWhite and hasPurple, "验收11 开启后白+紫都在候选（重叠）")

        -- 模拟玩家选中紫块，然后关闭阴阳眼 → 选中目标必须刷新为白块
        ex().interactSelected_ = blockById("block_purple")
        yy():Disable("TEST")
        app_:OnUpdate(0.0001)
        local sel = ex():GetInteractSelected()
        check(sel and sel.data.id == "block_white",
            "验收11 关闭阴阳眼后重叠选中刷新为白块（实际=" .. (sel and sel.data.id or "nil") .. "）")

        -- 验收10 隐藏对象点击不响应：角色移到独立黄块（1000,550）
        ex().controller_.x = 1000
        ex().controller_.y = 550
        yy():TryEnable("TEST") -- 黄块（NORMAL_ONLY）此刻隐藏
        app_:OnUpdate(0.0001)
        local ingame = app_:GetStates():GetState("IN_GAME")
        local scene = ingame:GetSceneView()
        local safe = app_:GetUI():GetSafeRect()
        local camX, camY = scene:GetCameraOffset(safe)
        local hitHidden = ex():TryInteractYinYangBlock(1000 - camX, 550 - camY)
        check(hitHidden == false, "验收10 隐藏对象（黄块开启时）点击不响应")
        -- 关闭阴阳眼后黄块可见：同位置点击应可交互
        yy():Disable("TEST")
        app_:OnUpdate(0.0001)
        local hitVisible = ex():TryInteractYinYangBlock(1000 - camX, 550 - camY)
        check(hitVisible == true, "验收10 可见对象（黄块关闭时）可交互")
        phase_ = 11
        return
    end

    -- ============ 12. 离开探索 / 进战斗自动关闭 ============
    if phase_ == 11 then
        yy():TryEnable("TEST")
        check(yy():IsActive() == true, "进入战斗前已开启")
        app_:GetStates():ReplaceState("BATTLE")
        phase_ = 12
        return
    end
    if phase_ == 12 then
        if active() == "BATTLE" then
            check(yy():IsActive() == false, "验收12 进入战斗占位自动关闭阴阳眼")
            check(yy():GetLastReason() == YinYangSystem.REASON.LEAVE_EXPLORATION, "原因=离开探索")
            phase_ = 13
        end
        return
    end

    -- ============ 13. 存档/读档不恢复瞬时开启 ============
    if phase_ == 13 then
        -- 重新进入探索并开启
        app_:GetStates():ReplaceState("EXPLORATION")
        phase_ = 14
        return
    end
    if phase_ == 14 then
        if active() == "EXPLORATION" then
            ex().storyActive_ = false
            yy():TryEnable("TEST")
            check(yy():IsActive() == true, "读档前阴阳眼开启")
            session():SetSp(77)
            app_:GetSaveSystem():Save(1)
            phase_ = 15
        end
        return
    end
    if phase_ == 15 then
        app_:SetSession(nil)
        app_:GetStory():Reset()
        local ok = app_:LoadGame(1)
        if not ok then
            return
        end
        check(yy():IsActive() == false, "验收13 读档后阴阳眼默认关闭")
        check(session().sp == 77, "读档恢复 SP=77（永久数值正常存档）")
        phase_ = 16
        return
    end

    -- ============ 14. 滤色层结构（不遮挡输入、位于安全区） ============
    if phase_ == 16 then
        if active() == "EXPLORATION" then
            ex().storyActive_ = false
            local uic = app_:GetUI()
            local tint = uic.yinyangTint_
            check(tint ~= nil, "滤色层存在")
            check(tint.props.pointerEvents == "none", "验收14 滤色层不拦截输入")
            -- 滤色层挂在 safePanel 内 → 不覆盖黑边（Widget 父节点是 .parent 字段）
            check(tint.parent == uic:GetSafePanel(), "验收14 滤色层位于 16:9 安全区内")
            -- 开启时可见，关闭时隐藏
            yy():TryEnable("TEST")
            check(tint:IsVisible() == true, "验收14 开启时滤色层显示")
            yy():Disable("TEST")
            check(tint:IsVisible() == false, "验收14 关闭时滤色层隐藏")
            phase_ = 17
        end
        return
    end

    -- ============ 15. 多次进出暂停不重复扣 ============
    if phase_ == 17 then
        session():SetSp(100)
        yy():TryEnable("TEST")
        local sp0 = session().sp
        -- 反复进出暂停 3 次
        for _ = 1, 3 do
            app_:GetStates():PushState("PAUSE")
            app_:OnUpdate(0.2) -- 暂停中不扣
            app_:GetStates():PopState()
        end
        -- 回到探索：只有恢复后的帧才扣；这里不主动 OnUpdate，仅验证暂停段未扣
        check(session().sp == sp0, "验收15 暂停段未扣 SP（sp=" .. session().sp .. "）")
        yy():Disable("TEST")
        phase_ = 18
        return
    end

    -- ============ 完成 ============
    if phase_ == 18 then
        print(string.format("[YYTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 40
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartExplorationTest()
    print("[YYTest] 启动阴阳眼验收测试")
end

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
