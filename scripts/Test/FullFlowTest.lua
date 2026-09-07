-- ============================================================================
-- FullFlowTest：一次完整游戏流程覆盖全部对话功能（端到端回归）
-- 运行：UrhoXRuntime Test/FullFlowTest.lua -tapcode_dir=<workspace> -tool_mode -skip_login
--
-- 目标（v0.15.1）：修复「继续推进游戏」无限待命循环后，「一次完整游戏流程」
-- 可以测到全部对话功能。本测试从 StartNewGame 真实链路开始，一路走完：
--
--   新游戏 → EXPLORATION（场景/摇杆/HUD/开场对话同屏）
--   → 开场三句（旁白/对白/系统）→ 分支选项
--   → 「继续追查线索」（真实鼠标点击）→ advance 行
--   → 进入 STORY 完整测试树 test_opening：
--       旁白/对白/内心独白 → 3 选项（真实点击选项1）
--       → 分支A → 汇合 → condition(flag) → call/return
--       → enter_state INVESTIGATION → 调查测试物品 → 「继续剧情」
--       → 外层恢复 → 条件选项（flag 解锁额外选项）→ banner
--       → toast → 手机 → 对白 → 文档 → modal → checkpoint
--       → 结束旁白 → end source → 回 EXPLORATION
--   → 探索待命（最后一句播完，对话收起，留在探索）
--
-- 说明：台词推进/覆盖层确认走直接调用（确定性，与既有测试一致）；
--   关键选项（探索「继续追查线索」、STORY 选项1、条件选项）走真实 UI 点击路径
--   （UI.HandleMouseDown，验证真实输入链路在全流程中可用）。
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local phaseFrames_ = 0
local fail_ = 0
local lastClickFrame_ = 0
local lineIdx_ = 1

local EXPL_LINE_SEQ = {
    "雨夜，你推门走进存放旧卷宗的地下档案室。",
    "先熟悉一下环境——拖动左下摇杆，或用键盘 WASD 四处看看。",
    "点击菜单可暂停，底部「功能」页签藏有线索入口。",
}

local function check(cond, msg)
    if cond then
        print("[FullFlow] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[FullFlow] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function ex()
    return app_:GetStates():GetState("EXPLORATION")
end

local function stState()
    return app_:GetStates():GetState("STORY")
end

local function story()
    return app_:GetStory()
end

local function session()
    return app_:GetSession()
end

local function beginPhase(n)
    phase_ = n
    phaseFrames_ = 0
end

--- 点击当前行推进（按活动状态路由到 EXPLORATION / STORY 的 OnDialogueClick）。
--- 返回 true = 已执行点击；false = 冷却中或不可点击。
local function advanceDialogue()
    local target = stState()
    if active() == "STORY" and target and not target.awaitingChoice_ and not target.overlayActive_ then
        if frames_ - lastClickFrame_ >= 2 then
            lastClickFrame_ = frames_
            target:OnDialogueClick()
            return true
        end
    else
        local e = ex()
        if e and e.storyActive_ and not e.awaitingChoice_ then
            if frames_ - lastClickFrame_ >= 2 then
                lastClickFrame_ = frames_
                e:OnDialogueClick()
                return true
            end
        end
    end
    return false
end

--- 等待当前行等于期望文本后推进；返回 true = 已执行推进（行已变化）。
--- 点击可能被状态内推进冷却（ADVANCE_COOLDOWN_FRAMES=2）吞掉，
--- 此时行未变化，返回 false 让相位机下一帧重试。
local function waitLineAndAdvance(text)
    local line = story():GetCurrentLine()
    if line and line.text == text then
        if advanceDialogue() then
            local after = story():GetCurrentLine()
            if after and after.text == text then
                return false
            end
            return true
        end
    end
    return false
end

--- 真实鼠标点击（down + up）
local function clickBase(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

--- 真实点击第 i 个选项（中轴滑动选择器；v0.26 起选项由 CenterSnapSelector 渲染）。
--- 中轴吸附语义：先滑到第 i 项成为中心（模拟玩家滑动），再真实点击中心项确认。
--- GetItemRect 返回 safe-local 矩形 → 加安全画面偏移 → ×UI.GetScale() 转屏幕坐标。
local function clickChoice(i)
    local e = ex()
    local ss = stState()
    local dlg = nil
    if active() == "STORY" and ss then
        dlg = ss.dialogue_
    elseif e then
        dlg = e.dialogue_
    end
    local sel = dlg and dlg.GetSelector and dlg:GetSelector() or nil
    if not sel then
        return false
    end
    if sel:GetSelectedIndex() ~= i then
        sel:SetSelectedIndex(i)
    end
    local r = sel:GetItemRect(i)   -- i 现已在中心
    if not r then
        return false
    end
    local safe = app_:GetUI():GetSafeRect()
    local scale = UI.GetScale()
    local sx = (safe.x + r.x + r.w * 0.5) * scale
    local sy = (safe.y + r.y + r.h * 0.5) * scale
    clickBase(sx, sy)
    return true
end

--- 确认当前覆盖层（手机/文档/模态框）
local function confirmOverlay()
    local ss = stState()
    if ss and ss.overlayActive_ then
        ss:ConfirmCurrentOverlay()
    end
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    phaseFrames_ = phaseFrames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phaseFrames_ > 1200 then
        check(false, string.format("相位 %d 超时（active=%s node=%s waiting=%s）",
            phase_, active(), tostring(story():GetCurrentNodeId()),
            tostring(story():GetWaitingFor())))
        beginPhase(phase_ + 1)
        return
    end

    local sr = story()

    -- ==================================================================
    -- 新游戏 → 探索开场三句 → 分支选项
    -- ==================================================================
    if phase_ == 0 then
        local e = ex()
        if active() == "EXPLORATION" and e and e.dialogue_ then
            check(e.storyActive_, "新游戏开场对话已激活（exploration_start）")
            check(app_:IsInGame(), "IN_GAME 在栈中（场景/HUD/摇杆同屏）")
            beginPhase(1)
        end
        return
    end
    if phase_ == 1 then
        if waitLineAndAdvance(EXPL_LINE_SEQ[1]) then beginPhase(2) end
        return
    end
    if phase_ == 2 then
        if waitLineAndAdvance(EXPL_LINE_SEQ[2]) then beginPhase(3) end
        return
    end
    if phase_ == 3 then
        if waitLineAndAdvance(EXPL_LINE_SEQ[3]) then beginPhase(4) end
        return
    end
    if phase_ == 4 then
        local e = ex()
        if e.awaitingChoice_ then
            local choices = sr:GetChoices()
            check(choices and #choices == 2, "开场播完出 2 个分支选项")
            check(choices[1].text == "继续追查线索", "选项1=继续追查线索")
            check(choices[2].text == "就此收手离开", "选项2=就此收手离开")
            beginPhase(5)
        end
        return
    end
    if phase_ == 5 then
        -- 真实点击「继续追查线索」
        if frames_ % 3 == 0 then
            local ok = clickChoice(1)
            check(ok, "探索选项1真实点击命中")
            beginPhase(6)
        end
        return
    end
    if phase_ == 6 then
        -- advance 行 → 推进 → enterState STORY
        if waitLineAndAdvance("你决定继续追查——是时候翻开那份真正的卷宗了。") then beginPhase(7) end
        return
    end
    if phase_ == 7 then
        if active() == "STORY" then
            check(true, "「继续追查线索」进入 STORY 完整剧情流程（不再循环待命）")
            check(session():GetFlagValue("exploration_intro_done") == true, "flag exploration_intro_done 已设置")
            check(session():GetFlagValue("exploration_item_probed") == true, "flag exploration_item_probed 已设置")
            beginPhase(8)
        end
        return
    end

    -- ==================================================================
    -- STORY 测试树：旁白/对白/独白 → 3 选项（真实点击选项1）
    -- ==================================================================
    if phase_ == 8 then
        local line = sr:GetCurrentLine()
        if line and line.text == "深夜，档案室的气温比走廊低了许多。" then
            check(true, "完整流程第1句：旁白")
            if advanceDialogue() then beginPhase(9) end
        end
        return
    end
    if phase_ == 9 then
        if waitLineAndAdvance("我在雾桥失踪案的卷宗上待了三年，它从没有像今晚这么干净。") then beginPhase(10) end
        return
    end
    if phase_ == 10 then
        if waitLineAndAdvance("干净得反常，像有人赶在我之前，抽走了最关键的一页。") then beginPhase(11) end
        return
    end
    if phase_ == 11 then
        local ss = stState()
        if ss.awaitingChoice_ then
            local choices = sr:GetChoices()
            check(choices and #choices == 3, "完整流程出 3 个选项（含条件禁用）")
            check(choices[3].enabled == false, "选项3 条件禁用（test_unlock_hidden 未设置）")
            beginPhase(12)
        end
        return
    end
    if phase_ == 12 then
        -- 真实点击选项1（走左边）
        if frames_ % 3 == 0 then
            local ok = clickChoice(1)
            check(ok, "STORY 选项1真实点击命中")
            beginPhase(13)
        end
        return
    end
    if phase_ == 13 then
        if waitLineAndAdvance("你在左侧档案架中翻出一本旧词典，书页间夹着一把黄铜钥匙。") then
            check(session():GetFlagValue("test_branch") == "a", "分支A flag test_branch=a")
            beginPhase(14)
        end
        return
    end

    -- ==================================================================
    -- 分支 → 汇合 → condition → call/return → enter_state INVESTIGATION
    -- ==================================================================
    if phase_ == 14 then
        if waitLineAndAdvance("两条线索，最后都指向窗台边那叠旧报纸。") then beginPhase(15) end
        return
    end
    if phase_ == 15 then
        if waitLineAndAdvance("记录显示，我刚才走的是左侧档案架的路线。") then
            check(true, "condition 依据 flag 走 saw_a")
            beginPhase(16)
        end
        return
    end
    if phase_ == 16 then
        if waitLineAndAdvance("该调阅卷宗里夹着的那份目击证词了。") then beginPhase(17) end
        return
    end
    if phase_ == 17 then
        if waitLineAndAdvance("证词摘要：雾桥失踪当晚，有人看见一辆没挂牌的黑色轿车停在桥头。") then
            check(true, "call 子节点播放")
            beginPhase(18)
        end
        return
    end
    if phase_ == 18 then
        if waitLineAndAdvance("证词读毕，线索又回到主线卷宗上。") then
            check(session():GetFlagValue("test_sub_called") == true, "call 返回后 flag test_sub_called")
            beginPhase(19)
        end
        return
    end
    if phase_ == 19 then
        if active() == "INVESTIGATION" then
            check(true, "enter_state → INVESTIGATION（跨状态暂停）")
            check(session().storyOuterReturnPending == true, "外层恢复点已记录")
            beginPhase(20)
        end
        return
    end

    -- ==================================================================
    -- 调查测试物品 → 「继续剧情」→ 外层恢复 → 条件选项
    -- ==================================================================
    if phase_ == 20 then
        local inv = app_:GetInvestigation()
        local invState = app_:GetStates():GetState("INVESTIGATION")
        if inv and invState then
            invState:OnTargetClick("test_item")
            check(session():IsTargetInvestigated("test_item"), "调查测试物品完成")
            check(session():GetFlagValue("investigated_test_item") == true, "flag investigated_test_item 已设置")
            beginPhase(21)
        end
        return
    end
    if phase_ == 21 then
        -- 调查子剧情（旧格式）播完返回调查状态，然后「继续剧情」
        if active() == "INVESTIGATION" and session():IsTargetInvestigated("test_item") then
            if frames_ % 20 == 0 then
                local invState = app_:GetStates():GetState("INVESTIGATION")
                invState:ResumeOuterStory()
                beginPhase(22)
            end
        else
            -- 调查子剧情播放中：推进
            if active() == "STORY" then
                advanceDialogue()
            end
        end
        return
    end
    if phase_ == 22 then
        if active() == "STORY" then
            local line = sr:GetCurrentLine()
            if line and line.text == "你回到值班室，把零散的线索在桌上摊开。" then
                check(true, "外层恢复：继续 test_after_investigation")
                if advanceDialogue() then beginPhase(23) end
            end
        end
        return
    end
    if phase_ == 23 then
        local ss = stState()
        if ss.awaitingChoice_ then
            local choices = sr:GetChoices()
            check(choices and #choices == 2, "条件选项：flag 解锁额外选项（2 项）")
            check(choices[1].text == "继续核对档案索引", "选项1=继续核对档案索引")
            check(choices[2].text == "提及旧档案盒里的那张字条", "选项2=提及字条（visibleIf 满足）")
            beginPhase(24)
        end
        return
    end
    if phase_ == 24 then
        -- 真实点击「继续前进」
        if frames_ % 3 == 0 then
            local ok = clickChoice(1)
            check(ok, "条件选项1真实点击命中")
            beginPhase(25)
        end
        return
    end

    -- ==================================================================
    -- toast/banner → 手机 → 对白 → 文档 → modal → checkpoint → 结束
    -- ==================================================================
    if phase_ == 25 then
        local ss = stState()
        if ss.overlayActive_ then
            check(sr:GetWaitingFor() == "phone", "手机消息出现（show_phone）")
            confirmOverlay()
            beginPhase(26)
        end
        return
    end
    if phase_ == 26 then
        if waitLineAndAdvance("我盯着屏幕，拇指悬在键盘上方，迟迟没有按下回复。") then beginPhase(27) end
        return
    end
    if phase_ == 27 then
        local ss = stState()
        if ss.overlayActive_ then
            check(sr:GetWaitingFor() == "document", "文档出现（show_document）")
            confirmOverlay()
            beginPhase(28)
        end
        return
    end
    if phase_ == 28 then
        local ss = stState()
        if ss.overlayActive_ then
            check(sr:GetWaitingFor() == "modal", "系统模态框出现（system_message modal）")
            confirmOverlay()
            beginPhase(29)
        end
        return
    end
    if phase_ == 29 then
        -- checkpoint 后 goto test_ending
        local line = sr:GetCurrentLine()
        if line and line.text == "卷宗合拢，档案室重归寂静——雾桥的雾，似乎更浓了。" then
            check(true, "检查点后到达结束节点（test_ending）")
            if advanceDialogue() then beginPhase(30) end
        end
        return
    end

    -- ==================================================================
    -- end source → 回 EXPLORATION → 待命（可再点对话框出「结束游戏」）
    -- ==================================================================
    if phase_ == 30 then
        if active() == "EXPLORATION" then
            check(true, "完整流程 end source 回到 EXPLORATION")
            -- 回探索后 currentStoryNode 应已被重置为 exploration_idle（而非被污染
            -- 成 test_ending），使玩家随时可点对话框出「继续推进/结束游戏」选项。
            local node = session().currentStoryNode
            check(node == "exploration_idle", "回探索后 currentStoryNode 重置为 exploration_idle（实际=" .. tostring(node) .. "）")
            check(ex() and ex().storyActive_, "回探索后对话盒待命常驻（storyActive=true）")
            beginPhase(31)
        end
        return
    end
    if phase_ == 31 then
        -- 待命句播放中：推进到出选项；选项出现后切到 32
        local e = ex()
        if e.awaitingChoice_ then
            local choices = sr:GetChoices()
            check(choices and #choices == 2, "回探索后待命选项出现（count=2）")
            check(choices[2].text == "就此收手离开", "回探索后选项2=就此收手离开")
            beginPhase(32)
        else
            local line = sr:GetCurrentLine()
            if line and line.text == "暂无新线索：点按对话框查看下一步，或再查一次角落的旧档案盒。" then
                advanceDialogue()
            end
        end
        return
    end
    if phase_ == 32 then
        -- 等选项布局就绪后真实点击「结束游戏」
        local e = ex()
        if frames_ % 4 == 0 then
            local ok = clickChoice(2)
            check(ok, "回探索后真实点击「结束游戏」命中")
            beginPhase(33)
        end
        return
    end
    if phase_ == 33 then
        local e = ex()
        if not e.awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "exploration_item_exit", "回探索后点「结束游戏」→ exploration_item_exit")
            check(sr:GetWaitingFor() == "line", "回探索后结束游戏 exit 行等待")
            beginPhase(34)
        end
        return
    end
    if phase_ == 34 then
        if waitLineAndAdvance("你合上档案盒，决定今晚的调查先告一段落。") then
            beginPhase(35)
        end
        return
    end
    if phase_ == 35 then
        if active() == "MAIN_MENU" then
            check(true, "完整流程回探索后再点「结束游戏」→ 回到主菜单")
            check(app_:IsInGame() == false, "回到主菜单后不在 IN_GAME")
            beginPhase(36)
        end
        return
    end

    -- ==================================================================
    -- 结束
    -- ==================================================================
    if phase_ == 36 then
        print(string.format("[FullFlow] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        beginPhase(99)
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartNewGame()
    print("[FullFlow] 启动完整游戏流程测试（全部对话功能）")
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
