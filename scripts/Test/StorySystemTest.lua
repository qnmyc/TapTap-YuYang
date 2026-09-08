-- ============================================================================
-- StorySystemTest：数据驱动剧情系统全链路测试
-- 运行：UrhoXRuntime Test/StorySystemTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
--
-- 覆盖验收项（测试剧情树 test_opening，数据集中在 Data/TestStoryData.lua）：
--   1. 从测试入口启动指定剧情节点；不存在的节点清晰报错
--   2. 旁白/对白/内心独白正确区分
--   3. 选择效果只执行一次；禁用/重复提交被拒绝
--   4. 条件选项正确显示/隐藏/禁用（可见性 + 可用性）
--   5. 两条分支汇合到公共节点（condition 依据 flag 走不同路径）
--   6. set_flag / condition 正常工作
--   7. goto / call / return 正常工作（调用栈深度与返回位置）
--   8. enter_state → INVESTIGATION；调查剧情结束后返回来源状态；外层恢复
--   9. 系统提示 toast/banner/modal 三形态
--   10. 手机消息显示并继续剧情
--   11. 单页文档打开、关闭并继续剧情
--   12. checkpoint 创建检查点
--   13. 选择前/选择后/子节点内存档序列化往返均能恢复正确位置
--   14. 未知/预留指令清晰报错（不静默跳过）
--   15. 对话历史记录（只记旁白/对白/独白）
--   16. end 必须显式去向；source 返回来源状态
--
-- 说明：剧情推进的冷却（2 帧）由 StoryState 实现；本测试的相位机按
--   帧对齐推进，并用「已消费文本」去重，保证确定性。
-- ============================================================================

local GameApp = require("GameApp")
local GameSession = require("Core/GameSession")
local DialogueView = require("UI/DialogueView")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
--- 已消费的台词文本（防止同一句重复推进）
local lastConsumed_ = nil
--- 自动存档轮询帧数
local autoWait_ = 0
--- checkpoint 已确认（防止重复断言）
local checkpointConfirmed_ = false

local function check(cond, msg)
    if cond then
        print("[StoryTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[StoryTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function story()
    return app_:GetStory()
end

local function session()
    return app_:GetSession()
end

--- 直接驱动对话推进（与既有测试一致的确定性方式）
local function advance()
    local st = app_:GetStates():GetState("STORY")
    if st and not st.overlayActive_ then
        st:OnDialogueClick()
    end
end

--- 尝试推进：仅当当前行匹配期望文本、非重复消费、且满足帧间隔时执行。
---@param expectedFind string|nil 当前行文本需包含的子串（nil = 任意行）
---@return boolean 是否执行了推进
local function tryAdvance(expectedFind)
    local sr = story()
    local line = sr:GetCurrentLine()
    if not line then
        return false
    end
    if line.text == lastConsumed_ then
        return false
    end
    if expectedFind and not line.text:find(expectedFind) then
        return false
    end
    -- 推进冷却 = 2 帧（StoryState.ADVANCE_COOLDOWN_FRAMES），偶数帧推进
    if frameCount_ % 2 ~= 0 then
        return false
    end
    advance()
    -- 推进可能被冷却吞掉（如选择提交后同帧内 widget 路径背景点击被 ADVANCE_COOLDOWN
    -- 拦截）：仅当当前行实际变化后才算消费，否则下一帧重试。
    local lineAfter = sr:GetCurrentLine()
    if lineAfter and lineAfter.text == line.text then
        return false
    end
    lastConsumed_ = line.text
    return true
end

--- 确认当前覆盖层
local function confirmOverlay()
    local st = app_:GetStates():GetState("STORY")
    if st then
        st:ConfirmCurrentOverlay()
    end
end

--- 存档序列化往返（数据层验证：文件级存取已由 AutoTest 覆盖）
---@param s GameSession
---@return GameSession
local function roundTrip(s)
    local data = cjson.decode(cjson.encode(s:ToSaveData()))
    ---@type GameSession
    local rs = GameSession.New()
    rs:RestoreFromSaveData(data)
    return rs
end

-- ---------------------------------------------------------------------------
-- 单元级：Runner 直接驱动（不经状态层）
-- ---------------------------------------------------------------------------

local function runUnitTests()
    app_:StartStoryTest("test_opening")
    local sr = story()

    -- 1. 启动：节点存在、处于激活态
    check(sr:IsActive(), "启动后剧情处于激活态")
    check(sr:GetCurrentNodeId() == "test_opening", "当前节点 = test_opening")
    check(sr:GetWaitingFor() == "line", "等待输入类型 = line")

    -- 2. 三种文本类型按序出现
    local line = sr:GetCurrentLine()
    check(line ~= nil and line.type == "narration", "第1条 = 旁白")
    sr:Advance()
    line = sr:GetCurrentLine()
    check(line ~= nil and line.type == "say" and line.speaker == "陈默", "第2条 = 对白（说话人=陈默）")
    sr:Advance()
    line = sr:GetCurrentLine()
    check(line ~= nil and line.type == "thought" and line.speaker == "陈默", "第3条 = 内心独白")

    -- 3. 选择出现：3 个可见选项（A/B/隐藏通道），隐藏通道禁用
    sr:Advance()
    local choices = sr:GetChoices()
    check(choices ~= nil and #choices == 3, "出现 3 个选项")
    check(choices[1].text:find("档案架") ~= nil, "选项1 = 沿档案架搜索")
    check(choices[2].text:find("办公桌") ~= nil, "选项2 = 查看办公桌")
    check(choices[3].enabled == false, "选项3（隐藏通道）显示但不可选")

    -- 选择前存档往返：恢复后仍在同一选择点、效果未执行
    sr:SyncToSession()
    check(session().pendingStoryUI == "choice", "存档：等待界面类型 = choice")
    local rs = roundTrip(session())
    check(rs.currentStoryNode == "test_opening", "恢复：选择前节点 = test_opening")
    check(rs.pendingStoryUI == "choice", "恢复：等待界面 = choice")
    check(rs:GetFlagValue("test_branch") == nil, "恢复：选择前 flag 未设置")

    -- 禁用选项提交被拒绝
    sr:SelectChoice(3)
    check(sr:GetChoices() ~= nil and #sr:GetChoices() == 3, "禁用选项提交被拒绝（选项仍在）")

    -- 4. 选择 A：flag 设置 + 跳转分支 A；重复提交被拒绝
    sr:SelectChoice(1)
    check(session():GetFlagValue("test_branch") == "a", "选择A设置 flag test_branch=a")
    line = sr:GetCurrentLine()
    check(line ~= nil and line.text:find("黄铜钥匙") ~= nil, "进入分支A文本")
    sr:SelectChoice(1) -- 已离开选择态 → 无效
    check(sr:GetCurrentNodeId() == "test_branch_a", "重复提交选择无效（不重复跳转）")

    -- 选择后存档往返：效果已持久化、指令位置越过 choice（恢复不重复结算）
    sr:SyncToSession()
    local rs2 = roundTrip(session())
    check(rs2:GetFlagValue("test_branch") == "a", "恢复：选择效果已持久化")
    check(rs2.currentStoryNode == "test_branch_a", "恢复：选择后节点 = test_branch_a")
    check(rs2.currentCommandIndex ~= nil, "恢复：指令位置已保存")

    -- 5. 分支汇合：推进 → goto test_merge → condition → saw_a
    sr:Advance()
    line = sr:GetCurrentLine()
    check(line ~= nil and line.text:find("旧报纸") ~= nil, "两条分支汇合到公共节点")
    sr:Advance()
    line = sr:GetCurrentLine()
    check(line ~= nil and line.text:find("左侧档案架") ~= nil, "condition 依据 flag=a 走 saw_a 分支")

    -- 6. call / return：推进到公共节点 → call 子节点
    sr:Advance()
    line = sr:GetCurrentLine()
    check(line ~= nil and line.text:find("目击证词") ~= nil, "进入公共节点（call 前）")
    sr:Advance()
    check(sr:GetCurrentNodeId() == "test_sub_call", "call 进入子节点 test_sub_call")
    check(sr:GetCallStackDepth() == 1, "调用栈深度 = 1")

    -- 子节点内存档往返：调用栈持久化（帧节点与返回下标正确）
    sr:SyncToSession()
    local rs3 = roundTrip(session())
    check(rs3.storyCallStack ~= nil and #rs3.storyCallStack == 1, "恢复：子节点内调用栈 1 帧")
    check(rs3.storyCallStack[1].node == "test_merge_common", "恢复：调用栈帧节点 = test_merge_common")
    check(rs3.storyCallStack[1].index == 3, "恢复：调用栈帧返回下标 = 3")

    sr:Advance() -- 子节点文本 → return → 回调用位置 → 第3句
    line = sr:GetCurrentLine()
    check(line ~= nil and line.text:find("证词读毕") ~= nil, "return 返回调用位置（继续公共节点）")
    check(sr:GetCallStackDepth() == 0, "return 后调用栈深度 = 0")

    -- 7. enter_state → INVESTIGATION（外层恢复点记录）；set_flag 在推进后执行
    sr:Advance()
    check(session():GetFlagValue("test_sub_called") == true, "set_flag test_sub_called 已设置")
    local event = sr:GetEvent()
    check(event ~= nil and event.type == "enterState" and event.state == "INVESTIGATION",
        "enter_state 事件 → INVESTIGATION")
    check(session().storyOuterReturnPending == true, "外层恢复点已记录")
    check(session().storyOuterNode == "test_merge_common", "外层恢复点节点 = test_merge_common")
    check(session().storyOuterIndex == 6, "外层恢复点下标 = 6（enter_state 的下一条）")
    check(sr:IsPaused(), "enter_state 后剧情暂停")
    -- 暂停期间普通推进无效
    sr:Advance()
    check(sr:GetCurrentNodeId() == "test_merge_common", "暂停期间 Advance 无效")

    -- 外层剧情恢复（模拟调查完成后继续）
    local ev = sr:ResumeOuterStory()
    check(ev ~= nil and ev.type == "line", "ResumeOuterStory 恢复外层剧情")
    line = sr:GetCurrentLine()
    check(line ~= nil and line.text:find("回到值班室") ~= nil, "外层恢复 → test_after_investigation")
    check(session().storyOuterReturnPending == false, "外层恢复后标记已清理")

    -- 8. 未知指令 / 预留指令清晰报错；不存在的节点报错
    sr:Begin("test_bad_cmd")
    local badEvent = sr:GetEvent()
    check(badEvent ~= nil and badEvent.type == "error"
        and badEvent.message:find("未知剧情指令") ~= nil, "未知指令清晰报错（不静默跳过）")
    sr:Begin("test_reserved_cmd")
    local resEvent = sr:GetEvent()
    check(resEvent ~= nil and resEvent.type == "error"
        and resEvent.message:find("预留演出指令") ~= nil, "预留演出指令清晰报错")
    local ok2, err2 = sr:Begin("no_such_node_xyz")
    check(ok2 == false and err2 ~= nil and err2:find("不存在") ~= nil, "不存在的节点报错")

    -- 同一节点重复启动被拒绝
    sr:Begin("test_opening")
    local okDup = sr:Begin("test_opening")
    check(okDup == false, "同一剧情节点重复启动被拒绝")

    -- 9. end 显式去向：source 返回来源状态（显式指定）
    sr:Begin("test_ending", { source = "EXPLORATION" })
    check(sr:GetSourceState() == "EXPLORATION", "Begin 记录显式来源状态")
    sr:Advance()
    local endEvent = sr:GetEvent()
    check(endEvent ~= nil and endEvent.type == "finished" and endEvent.state == "EXPLORATION",
        "end source 返回来源状态（不写死）")
    check(sr:IsFinished(), "end 后剧情已结束")

    -- 10. 对话历史：只记录旁白/对白/独白，不记录系统/内部指令
    local hist = session():GetDialogueHistory()
    local histTypes = {}
    for _, h in ipairs(hist) do
        histTypes[h.type] = (histTypes[h.type] or 0) + 1
    end
    check((histTypes.narration or 0) >= 1, "历史包含旁白")
    check((histTypes.say or 0) >= 1, "历史包含对白")
    check((histTypes.thought or 0) >= 1, "历史包含内心独白")
    check(histTypes.system == nil, "历史不包含系统提示")
    check(#hist <= GameSession.MAX_HISTORY, "历史不超过上限")
    print("[StoryTest] 单元级测试完成")
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frameCount_ = frameCount_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phase_ > 40 then
        return
    end

    local sr = story()
    local s = session()

    if phase_ == 0 then
        runUnitTests()
        phase_ = 1
        return
    end

    -- ===== 端到端：经 STORY 状态走完整测试树（含调查/短信旁白/文档/检查点） =====
    if phase_ == 1 then
        app_:StartStoryTreeTest()
        lastConsumed_ = nil
        check(active() == "STORY", "端到端：进入 STORY 状态（测试树入口）")
        phase_ = 2
        return
    end

    -- 推进三句（旁白/对白/独白）到选择
    if phase_ == 2 then
        if tryAdvance("档案室的气温") then phase_ = 3 end
        return
    end
    if phase_ == 3 then
        if tryAdvance("雾桥失踪案") then phase_ = 4 end
        return
    end
    if phase_ == 4 then
        if tryAdvance("干净得反常") then phase_ = 5 end
        return
    end

    -- 出现选择 → 选 B（验证另一条分支）
    if phase_ == 5 then
        local st = app_:GetStates():GetState("STORY")
        if st.awaitingChoice_ and sr:GetChoices() then
            check(#sr:GetChoices() == 3, "端到端：出现 3 个选项")
            st:OnChoiceSelected(2)
            check(s:GetFlagValue("test_branch") == "b", "端到端：选择B设置 flag=b")
            phase_ = 6
        end
        return
    end

    -- 分支B → 汇合 → saw_b → 公共节点 → call 子节点 → return → enter_state
    if phase_ == 6 then
        if tryAdvance("车票") then phase_ = 7 end
        return
    end
    if phase_ == 7 then
        if tryAdvance("旧报纸") then phase_ = 8 end
        return
    end
    if phase_ == 8 then
        if tryAdvance("查的是右侧办公桌") then
            check(true, "端到端：condition 依据 flag=b 走 saw_b")
            phase_ = 9
        end
        return
    end
    if phase_ == 9 then
        if tryAdvance("目击证词") then phase_ = 10 end
        return
    end
    if phase_ == 10 then
        if sr:GetCurrentNodeId() == "test_sub_call" and tryAdvance(nil) then
            phase_ = 11
        end
        return
    end
    if phase_ == 11 then
        if tryAdvance("证词读毕") then phase_ = 12 end
        return
    end

    -- enter_state → INVESTIGATION
    if phase_ == 12 then
        if active() == "INVESTIGATION" then
            check(true, "端到端：enter_state 进入 INVESTIGATION")
            check(s.storyOuterReturnPending == true, "外层恢复点已记录（经状态链路）")
            phase_ = 13
        end
        return
    end

    -- 调查测试物品（首次）→ 调查剧情返回调查状态
    if phase_ == 13 then
        local invState = app_:GetStates():GetState("INVESTIGATION")
        check(not s:IsTargetInvestigated("test_item"), "调查前目标未调查")
        invState:OnTargetClick("test_item")
        phase_ = 14
        return
    end
    if phase_ == 14 then
        -- 调查剧情（旧格式节点）播完返回调查状态
        if active() == "INVESTIGATION" and s:IsTargetInvestigated("test_item") then
            check(true, "调查子剧情结束返回来源状态（不写死）")
            lastConsumed_ = nil
            phase_ = 15
        else
            advance()
        end
        return
    end

    -- 外层恢复：继续剧情 → STORY 恢复
    if phase_ == 15 then
        local invState = app_:GetStates():GetState("INVESTIGATION")
        check(s.storyOuterReturnPending == true, "继续剧情前外层恢复点有效")
        invState:ResumeOuterStory()
        phase_ = 16
        return
    end
    if phase_ == 16 then
        if active() == "STORY" then
            check(true, "端到端：继续剧情恢复 STORY（外层恢复）")
            phase_ = 17
        end
        return
    end

    -- 恢复后：旁白 → 选择（条件选项出现）
    if phase_ == 17 then
        if tryAdvance("回到值班室") then phase_ = 18 end
        return
    end
    if phase_ == 18 then
        local st = app_:GetStates():GetState("STORY")
        if st.awaitingChoice_ and sr:GetChoices() then
            local choices = sr:GetChoices()
            check(#choices == 2, "外层恢复后出现 2 个选项（基础+条件选项）")
            local foundExtra = false
            for _, c in ipairs(choices) do
                if c.id == "extra_from_flag" then
                    foundExtra = true
                end
            end
            check(foundExtra, "根据已有 Flag 出现的额外选项可见")
            st:OnChoiceSelected(2)
            check(s:GetFlagValue("test_extra_chosen") == true, "额外选项效果已执行（flag 设置）")
            phase_ = 19
        end
        return
    end

    -- 手机内容只作剧情旁白
    if phase_ == 19 then
        if tryAdvance("别再查雾桥案了") then
            check(true, "手机内容以普通剧情旁白显示")
            phase_ = 20
        end
        return
    end

    -- 手机后对白
    if phase_ == 20 then
        if tryAdvance("盯着屏幕") then phase_ = 21 end
        return
    end

    -- 文档
    if phase_ == 21 then
        local st = app_:GetStates():GetState("STORY")
        if st.overlayActive_ then
            check(true, "文档覆盖层已打开")
            confirmOverlay()
            phase_ = 22
        end
        return
    end

    -- 系统模态框
    if phase_ == 22 then
        local st = app_:GetStates():GetState("STORY")
        if st.overlayActive_ then
            check(true, "系统模态框已打开")
            confirmOverlay()
            phase_ = 23
        end
        return
    end

    -- checkpoint + 结束旁白 → end source
    if phase_ == 23 then
        local line = sr:GetCurrentLine()
        if not (line and line.text:find("卷宗合拢") ~= nil) then
            return
        end
        -- checkpoint 存档（文件写入有延迟：轮询等待；用存档节点区分新旧检查点，
        -- 测试树检查点节点 = test_phone_doc，与历史检查点节点不同）
        if not checkpointConfirmed_ then
            autoWait_ = autoWait_ + 1
            local info = app_:GetSaveSystem():GetSlotInfo("auto")
            if not (info.exists and info.currentStoryNode == "test_phone_doc") then
                if autoWait_ > 300 then
                    check(false, "checkpoint 自动存档未在时限内写入")
                    checkpointConfirmed_ = true
                else
                    return
                end
            else
                check(true, "checkpoint 已创建检查点（存档节点 = test_phone_doc）")
                checkpointConfirmed_ = true
            end
        end
        if tryAdvance("卷宗合拢") then
            phase_ = 24
        end
        return
    end

    -- end source → 返回来源状态（测试会话兜底主菜单）
    if phase_ == 24 then
        if active() == "MAIN_MENU" then
            check(true, "end source 结束（测试会话兜底主菜单）")
            check(s.storyOuterReturnPending == false, "剧情结束后外层恢复点已清理")
            check(s.currentCommandIndex == nil, "剧情结束后指令进度已清理")
            phase_ = 25
        end
        return
    end

    if phase_ == 25 then
        -- ===== 检查点读档恢复（文件级）：加载 auto 检查点 → 从检查点位置继续 =====
        -- 检查点保存位置 = checkpoint 之后的安全完成位置（test_phone_doc @ goto）。
        -- LoadGame → ResetTo(STORY) → ResumeFromSession 同步恢复并继续执行：
        -- goto test_ending → 重新完整显示当前句（播放完毕旁白）。
        app_:SetSession(nil)
        app_:GetStory():Reset()
        local ok, err = app_:LoadGame("auto")
        check(ok, "读档：加载检查点存档（auto）" .. (err and ("（" .. err .. "）") or ""))
        local s2 = app_:GetSession()
        check(s2:GetFlagValue("test_extra_chosen") == true, "读档：选择效果已持久化（不重复结算）")
        phase_ = 26
        return
    end

    if phase_ == 26 then
        -- 读档后自动恢复剧情：从检查点继续（跳过已执行的 checkpoint 指令）
        if active() == "STORY" then
            local line = sr:GetCurrentLine()
            if line and line.text:find("卷宗合拢") ~= nil then
                check(sr:GetCurrentNodeId() == "test_ending",
                    "读档恢复：从检查点继续执行（跳过 checkpoint，到达 test_ending）")
                check(true, "读档恢复：重新完整显示当前句")
                lastConsumed_ = nil
                phase_ = 27
            end
        end
        return
    end

    if phase_ == 27 then
        if tryAdvance("卷宗合拢") then
            phase_ = 28
        end
        return
    end

    if phase_ == 28 then
        if active() == "MAIN_MENU" then
            check(true, "读档恢复后继续推进 → end source → 结束（不重复结算）")
            phase_ = 29
        end
        return
    end

    if phase_ == 29 then
        print(string.format("[StoryTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 40
    end
end

function Start()
    local paged = DialogueView.SplitTextPages(
        "这是第一个需要保留完整语意的句子。这是第二个用来验证对话框自动分页的较长句子！", 20)
    check(#paged >= 2, "超长句子自动拆分为多个对话页")
    check(table.concat(paged, "") == "这是第一个需要保留完整语意的句子。这是第二个用来验证对话框自动分页的较长句子！",
        "对话分页不丢失原文字符")
    app_ = GameApp.New()
    app_:Start()
    print("[StoryTest] 启动数据驱动剧情系统全链路测试")
    phase_ = 0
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
