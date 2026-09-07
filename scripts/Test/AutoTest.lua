-- ============================================================================
-- AutoTest：自动化流程测试（仅 -autotest 启动参数启用，不参与正式游戏）
-- 在 headless validate 模式下自动驱动完整验收流程：
--   BOOT → MAIN_MENU → 新游戏 → 剧情 → 调查(首次/重复) → 结束剧情 → 自动存档
--   → 暂停/存读档栈 → 保存/重启/读取恢复 → 损坏/版本/不存在存档 → 简单选择
-- ============================================================================

local AutoTest = {}
AutoTest.__index = AutoTest
---@class AutoTest
local T = {}
T.checks = 0
T.failures = 0

function T.check(cond, msg)
    T.checks = T.checks + 1
    if cond then
        print("[AutoTest] PASS " .. msg)
    else
        T.failures = T.failures + 1
        print("[AutoTest] FAIL " .. msg)
    end
end

---@param app table
---@return table
function AutoTest.Run(app)
    local self = setmetatable({}, AutoTest)
    self.app = app
    self.phase_ = 0
    self.timeout_ = 0
    self.done_ = false
    -- 可选参数 -autotest-state=<状态id>：到达指定状态后停止驱动（用于截图验证）
    local ok, args = pcall(GetArguments)
    if ok and type(args) == "table" then
        for _, arg in ipairs(args) do
            local prefix = "-autotest-state="
            if type(arg) == "string" and arg:sub(1, #prefix) == prefix then
                self.pauseState_ = arg:sub(#prefix + 1)
            end
        end
    end
    if self.pauseState_ then
        print("[AutoTest] 目标截图状态：" .. self.pauseState_)
    end
    app.autoTest_ = self
    print("[AutoTest] 自动化测试启动（仅测试用）")
    return self
end

function AutoTest:OnUpdate(dt)
    if self.done_ then
        return
    end
    self.timeout_ = self.timeout_ + dt
    if self.timeout_ > 40 then
        T.check(false, "阶段 " .. self.phase_ .. " 超时（active=" .. tostring(self:Active()) .. "）")
        self:Finish()
        return
    end
    local ok, err = pcall(function()
        self:Drive()
    end)
    if not ok then
        T.check(false, "驱动异常: " .. tostring(err))
        self:Finish()
    end
end

function AutoTest:Finish()
    if self.done_ then
        return
    end
    self.done_ = true
    print(string.format("[AutoTest] 结果：%d 项检查，%d 项失败", T.checks, T.failures))
    print("[AutoTest] === 自动化测试结束 ===")
end

function AutoTest:Active()
    local top = self.app:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

function AutoTest:ClickStory()
    local storyState = self.app:GetStates():GetState("STORY")
    storyState:OnDialogueClick()
end

--- 推进剧情直到到达目标状态（每帧点击一次，期间 active 必须处于 STORY 或已到达目标）
function AutoTest:AdvanceStoryUntil(target, label)
    local active = self:Active()
    if active == target then
        print("[AutoTest] " .. label .. " → " .. target)
        self.phase_ = self.phase_ + 1
        return
    end
    if active == "STORY" then
        self:ClickStory()
        return
    end
    T.check(false, "流程异常：期望 " .. target .. "，当前为 " .. active)
    self:Finish()
end

-- ---------------------------------------------------------------------------
-- 阶段驱动
-- ---------------------------------------------------------------------------

function AutoTest:Drive()
    -- 截图模式：到达指定状态后停止驱动
    if self.pauseState_ then
        if self:Active() == self.pauseState_ then
            print("[AutoTest] 已到达目标状态 " .. self.pauseState_ .. "，停止驱动等待截图")
            self.done_ = true
            return
        end
        -- 覆盖层状态不会在主流程中停留，需要主动构建场景
        if not self.sceneBuilt_ then
            if self.pauseState_ == "EXPLORATION" then
                self.sceneBuilt_ = true
                self.app:StartExplorationTest()
                return
            elseif self.pauseState_ == "PAUSE" then
                self.sceneBuilt_ = true
                self.app:StartNewGame()
                self.app:GetStates():PushState("PAUSE")
                return
            elseif self.pauseState_ == "SAVE_LOAD" then
                self.sceneBuilt_ = true
                self.app:StartNewGame()
                self.app:GetStates():PushState("PAUSE")
                self.app:GetStates():PushState("SAVE_LOAD", { mode = "SAVE" })
                return
            elseif self.pauseState_ == "REASONING" then
                self.sceneBuilt_ = true
                self.app:StartExplorationTest()
                self.app:GetStates():PushState("REASONING", { source = "autotest" })
                return
            end
        end
    end
    local phase = self.phase_

    if phase == 0 then
        -- BOOT → MAIN_MENU
        if self:Active() == "MAIN_MENU" then
            print("[AutoTest] BOOT → MAIN_MENU")
            self.phase_ = 1
        end

    elseif phase == 1 then
        -- 新游戏 → IN_GAME + EXPLORATION（本阶段新游戏内容 = 探索测试场景）
        self.app:StartNewGame()
        T.check(self.app:IsInGame(), "新游戏进入 IN_GAME")
        T.check(self:Active() == "EXPLORATION", "新游戏活动子状态为 EXPLORATION")
        local hud = self.app:GetUI():GetSafePanel():FindById("hudRoot")
        T.check(hud ~= nil and hud:IsVisible(), "新游戏后 HUD 已挂载且可见")
        self.phase_ = 2

    elseif phase == 2 then
        -- EXPLORATION 验证完成后，用剧情测试入口跑剧情流程
        if self:Active() == "EXPLORATION" then
            self.app:ExitToMainMenu()
            self.app:StartStoryTest("intro")
            self.phase_ = 3
        end

    elseif phase == 3 then
        -- intro 剧情 → INVESTIGATION
        self:AdvanceStoryUntil("INVESTIGATION", "intro 剧情播放结束")

    elseif phase == 4 then
        -- 首次调查
        if self:Active() == "INVESTIGATION" then
            local session = self.app:GetSession()
            T.check(session:IsTargetInvestigated("test_item") == false, "首次调查前目标未调查")
            self.app:GetStates():GetState("INVESTIGATION"):OnTargetClick("test_item")
            self.phase_ = 5
        end

    elseif phase == 5 then
        -- 首次调查文本 → 返回调查
        self:AdvanceStoryUntil("INVESTIGATION", "首次调查文本播放结束")

    elseif phase == 6 then
        if self:Active() == "INVESTIGATION" then
            local session = self.app:GetSession()
            T.check(session:IsTargetInvestigated("test_item"), "首次调查已记录目标")
            T.check(session:IsDialogueRead("investigate_item_first"), "首次调查台词已记录")
            T.check(session:GetFlag("investigated_test_item"), "调查 setFlag 已设置")
            T.check(self.app:GetInvestigation():IsFlowComplete() == false, "未完成全部调查条件")
            self.app:GetStates():GetState("INVESTIGATION"):OnTargetClick("test_item")
            self.phase_ = 7
        end

    elseif phase == 7 then
        -- 重复调查文本 → 返回 → 自动结束剧情 → 主菜单
        self:AdvanceStoryUntil("MAIN_MENU", "重复调查 + 结束剧情")

    elseif phase == 8 then
        if self:Active() == "MAIN_MENU" then
            -- 沙箱文件系统写入有延迟：先轮询等待自动存档写入稳定，再做断言
            local info = self.app:GetSaveSystem():GetSlotInfo("auto")
            if not info.exists or info.corrupt then
                return
            end
            local session = self.app:GetSession()
            T.check(session:GetFlag("test_flow_completed"), "结束剧情 flag 已设置")
            T.check(session:IsDialogueRead("investigate_item_repeat"), "重复调查台词已记录")
            T.check(session.hp == 100 and session.sp == 100, "HP/SP 默认值 100")
            T.check(info.exists, "自动存档检查点已创建")
            T.check(info.corrupt == false, "自动存档未损坏")
            T.check(info.currentStoryNode == "investigation_complete", string.format(
                "自动存档节点为 investigation_complete（实际=%s）", tostring(info.currentStoryNode)))
            T.check(info.currentState == "STORY", string.format(
                "自动存档状态为 STORY（实际=%s）", tostring(info.currentState)))
            print("[AutoTest] 主流程验证完成")
            self.phase_ = 9
        end

    elseif phase == 9 then
        self:RunStackTest()
        self.phase_ = 10

    elseif phase == 10 then
        self:RunSaveRoundTrip()
        if not self.subPhase_ then
            self.phase_ = 11
        end

    elseif phase == 11 then
        -- 读档后：槽位1 保存的是 EXPLORATION（RunSaveRoundTrip），先确认恢复
        if self:Active() == "EXPLORATION" then
            print("[AutoTest] 读档后恢复 EXPLORATION，切换剧情测试继续验证")
            self.app:StartStoryTest("intro")
            self.phase_ = 12
        end

    elseif phase == 12 then
        -- 读取存档后的剧情继续推进（intro → 调查）
        self:AdvanceStoryUntil("INVESTIGATION", "读档后剧情推进")

    elseif phase == 13 then
        if self:Active() == "INVESTIGATION" then
            self.app:GetStates():GetState("INVESTIGATION"):OnTargetClick("test_item")
            self.phase_ = 14
        end

    elseif phase == 14 then
        -- 调查后保存槽位2 → 模拟重启 → 读取验证恢复
        self:RunSecondSaveRoundTrip()
        if not self.subPhase_ then
            self.phase_ = 15
        end

    elseif phase == 15 then
        self:RunCorruptTests()
        self.phase_ = 16

    elseif phase == 16 then
        -- 简单选择测试
        self.app:StartStoryTest("choice_demo")
        self.phase_ = 17

    elseif phase == 17 then
        local story = self.app:GetStory()
        if story:GetChoices() then
            T.check(#story:GetChoices() == 2, "选择项数量 == 2")
            self.app:GetStates():GetState("STORY"):ApplyEvent(story:SelectChoice(1))
            self.phase_ = 18
        else
            self:ClickStory()  -- 先推进旁白行
        end

    elseif phase == 18 then
        self:AdvanceStoryUntil("MAIN_MENU", "选择后剧情结束")

    elseif phase == 19 then
        if self:Active() == "MAIN_MENU" then
            T.check(self.app:GetSession():GetFlag("choice_a"), "选择 A 的 flag 已设置")
            print("[AutoTest] 全部阶段完成")
            self:Finish()
        end
    end
end

-- ---------------------------------------------------------------------------
-- 子流程
-- ---------------------------------------------------------------------------

function AutoTest:RunStackTest()
    local states = self.app:GetStates()
    self.app:StartNewGame()
    T.check(self.app:IsInGame(), "栈测试：新游戏进入 IN_GAME")
    T.check(self:Active() == "EXPLORATION", "栈测试：新游戏 → EXPLORATION")
    local hudRoot = self.app:GetUI():GetSafePanel() and self.app:GetUI():GetSafePanel():FindById("hudRoot")
    T.check(hudRoot ~= nil, "栈测试：IN_GAME HUD 层已挂载")

    states:PushState("PAUSE")
    T.check(self:Active() == "PAUSE", "栈测试：Push PAUSE")

    states:PushState("SAVE_LOAD", { mode = "SAVE" })
    T.check(self:Active() == "SAVE_LOAD", "栈测试：Push SAVE_LOAD（覆盖 PAUSE）")

    states:PopState()
    T.check(self:Active() == "PAUSE", "栈测试：Pop SAVE_LOAD → PAUSE")

    states:PopState()
    T.check(self:Active() == "EXPLORATION", "栈测试：Pop PAUSE → 返回 EXPLORATION")
    T.check(self.app:IsInGame(), "栈测试：暂停关闭后仍在 IN_GAME")

    states:PushState("PAUSE")
    self.app:ExitToMainMenu()
    T.check(self:Active() == "MAIN_MENU", "栈测试：退出到主菜单")
    T.check(self.app:IsInGame() == false, "栈测试：退出主菜单后不在 IN_GAME")
end

function AutoTest:RunSaveRoundTrip()
    local app = self.app
    local save = app:GetSaveSystem()

    if not self.subPhase_ then
        self.subPhase_ = "save"
        self.savedOnce_ = nil
        app:StartNewGame()
        local session = app:GetSession()
        session.hp = 77
        session.sp = 66
        session:SetFlag("test_flag", true)
    end

    if self.subPhase_ == "save" then
        if not self.savedOnce_ then
            self.savedOnce_ = true
            local ok, err = save:Save(1)
            T.check(ok, "存档：保存槽位1" .. (err and ("（" .. err .. "）") or ""))
        end
        -- 等待写入稳定后再读取校验
        local info = save:GetSlotInfo(1)
        if info.exists and info.corrupt then
            return
        end
        T.check(info.exists and info.currentState == "EXPLORATION", "存档：槽位1信息正确（EXPLORATION）")
        T.check(info.savedAt ~= nil, "存档：记录了保存时间")
        self.subPhase_ = "restart"
    elseif self.subPhase_ == "restart" then
        -- 模拟退出重启（丢弃内存进度）
        if not self.restarted_ then
            app:SetSession(nil)
            app:GetStory():Reset()
            self.restarted_ = true
        end
        local ok, err = app:LoadGame(1)
        if not ok then
            return -- 等待文件写入稳定后重试
        end
        local s = app:GetSession()
        T.check(true, "读档：读取槽位1")
        T.check(s.currentState == "EXPLORATION", "读档：恢复 EXPLORATION")
        T.check(s.hp == 77 and s.sp == 66, "读档：恢复 HP=77 SP=66")
        T.check(s:GetFlag("test_flag"), "读档：恢复 flag test_flag")
        self.subPhase_ = nil
        self.restarted_ = nil
    end
end

function AutoTest:RunSecondSaveRoundTrip()
    local app = self.app
    local save = app:GetSaveSystem()

    if not self.subPhase_ then
        self.subPhase_ = "save"
        self.savedOnce_ = nil
    end

    if self.subPhase_ == "save" then
        if not self.savedOnce_ then
            self.savedOnce_ = true
            local ok, err = save:Save(2)
            T.check(ok, "存档：调查后保存槽位2" .. (err and ("（" .. err .. "）") or ""))
        end
        local info = save:GetSlotInfo(2)
        if info.exists and info.corrupt then
            return
        end
        self.subPhase_ = "restart"
    elseif self.subPhase_ == "restart" then
        if not self.restarted_ then
            app:SetSession(nil)
            app:GetStory():Reset()
            self.restarted_ = true
        end
        local ok, err = app:LoadGame(2)
        if not ok then
            return -- 等待文件写入稳定后重试
        end
        local s = app:GetSession()
        T.check(true, "读档：读取槽位2")
        T.check(s.currentStoryNode == "investigate_item_first", "读档：恢复剧情节点 investigate_item_first")
        T.check(s:IsTargetInvestigated("test_item"), "读档：恢复调查目标状态")
        T.check(s:IsDialogueRead("investigate_item_first"), "读档：恢复已读台词")
        T.check(s:GetFlag("investigated_test_item"), "读档：恢复调查 flag")
        -- 槽位2 是在 StartStoryTest("intro") 新建的默认会话上保存的（HP/SP=100/100；
        -- 槽位1 的 HP=77/SP=66 往返已在上一个用例覆盖）
        T.check(s.hp == 100 and s.sp == 100, string.format(
            "读档：恢复 HP/SP（hp=%d sp=%d）", s.hp, s.sp))
        self.subPhase_ = nil
        self.restarted_ = nil
    end
end

function AutoTest:RunCorruptTests()
    local save = self.app:GetSaveSystem()

    -- 损坏存档
    local f = File(save:FileName(3), FILE_WRITE)
    if f:IsOpen() then
        f:WriteString("{ this is not valid json !!!")
        f:Close()
    end
    local s, err = save:Load(3)
    T.check(s == nil and err ~= nil and string.find(err, "损坏") ~= nil, "损坏存档被安全拒绝（" .. tostring(err) .. "）")

    -- 版本不兼容
    local f2 = File(save:FileName(2), FILE_WRITE)
    if f2:IsOpen() then
        f2:WriteString(cjson.encode({ saveVersion = 99, hp = 5 }))
        f2:Close()
    end
    local s2, err2 = save:Load(2)
    T.check(s2 == nil and err2 ~= nil and string.find(err2, "版本") ~= nil, "版本不兼容被安全拒绝（" .. tostring(err2) .. "）")

    -- 存档不存在
    local s3, err3 = save:Load(999)
    T.check(s3 == nil and err3 ~= nil and string.find(err3, "不存在") ~= nil, "不存在存档被安全拒绝（" .. tostring(err3) .. "）")
end

return AutoTest
