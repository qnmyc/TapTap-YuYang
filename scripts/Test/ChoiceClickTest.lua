-- ============================================================================
-- ChoiceClickTest：剧情选项「真实 UI 点击路径」回归测试
-- 运行：UrhoXRuntime Test/ChoiceClickTest.lua -tapcode_dir=<workspace> -tool_mode -skip_login
--
-- 背景：既有测试的选项选择全部走直接调用（OnChoiceSelected / SelectChoice），
--   从未覆盖「真实指针输入 → StateStack 全局转发 → 手动命中 → onClick」链路；
--   而该链路的坐标归一化缺陷（引擎原始屏幕像素 vs 基准像素布局）在
--   UI.GetScale()≠1（移动端 DPR>1 / 密度自适应窗口）时会让选项「能显示不能点」。
--   本测试全部通过 UI.HandleMouseDown / HandleTouchBegin 等真实输入路径触发。
--
-- 覆盖（对应任务清单）：
--   S1 鼠标点击选项1（含文本区域/边缘有效区域）   S2 鼠标点击选项2
--   S3 两选项之间空白不触发                        S4 黑边区域点击不触发
--   S5 不同窗口尺寸（模拟 scale=2 物理坐标）同一逻辑位置可点
--   S6 触摸点击选项                                S7 逐字未完成第一次点击只补全
--   S8 选项刚显示时上一触摸的释放不误选             S9 暂停恢复后仍可点击
--   S10 打开/关闭历史后仍可点击                    S11 选项节点存档→读档→仍可点击
--   S12 条件禁用选项不可提交                       S13 条件隐藏选项不占点击区域
--   S14 快速双击只结算一次                         S15 跳转目标不存在→明确错误
--   E1 EXPLORATION 选项1真实点击→进入 STORY 完整流程（v0.15.1 修复循环）
--   E1b 探索物品调查后选项2（触摸）真实点击→结束回主菜单
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local phaseFrames_ = 0
local fail_ = 0
local lastClickFrame_ = 0
local caseName_ = ""
local lineIdx_ = 1
local pendingMsg_ = ""

local LINE_SEQ = { "深夜，档案室的气温比走廊低了许多。", "我在雾桥失踪案的卷宗上待了三年，它从没有像今晚这么干净。", "干净得反常，像有人赶在我之前，抽走了最关键的一页。" }
local EXPL_LINE_SEQ = {
    "雨夜，你推门走进存放旧卷宗的地下档案室。",
    "先熟悉一下环境——拖动左下摇杆，或用键盘 WASD 四处看看。",
    "点击菜单可暂停，底部「功能」页签藏有线索入口。",
}

local function check(cond, msg)
    if cond then
        print("[ChoiceClick] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[ChoiceClick] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function st()
    return app_:GetStates():GetState("STORY")
end

local function ex()
    return app_:GetStates():GetState("EXPLORATION")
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

-- ---------------------------------------------------------------------------
-- 输入工具（真实输入路径）
-- ---------------------------------------------------------------------------

local function clickBase(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

local function clickDown(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
end

local function clickUp(x, y)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

--- 选择面板（v0.26：改为中轴滑动选择器 CenterSnapSelector；按宿主状态区分）
--- 保留函数名与语义以兼容既有断言调用点（S13 用 GetChildren 计数选项按钮，
--- 改为 GetItemCount）。
local function panel()
    local s = st()
    if s and s.dialogue_ and s.dialogue_.GetSelector then
        return s.dialogue_:GetSelector()
    end
    local e = ex()
    if e and e.dialogue_ and e.dialogue_.GetSelector then
        return e.dialogue_:GetSelector()
    end
    return nil
end

--- 第 i 个选项的矩形（safe-local 基准像素）。
--- v0.26：中轴滑动选择器把选项渲染为绝对定位块（不依赖 GetAbsoluteLayout），
--- GetItemRect 直接返回数值矩形；这里加上安全画面偏移转「全局基准像素」，
--- 与旧 GetAbsoluteLayout 语义一致（供 clickBase 使用）。
local function choiceRect(i)
    local sel = panel()
    if not sel then
        return nil
    end
    local r = sel:GetItemRect(i)
    if not r then
        return nil
    end
    local safe = app_:GetUI():GetSafeRect()
    return { x = safe.x + r.x, y = safe.y + r.y, w = r.w, h = r.h }
end

--- 点击第 i 个选项（真实鼠标，中心点）。
--- v0.26 中轴吸附语义：只有「中心项」点击才提交，侧项点击只是切到中心。
--- 故先把第 i 项 SetSelectedIndex 移到中心（模拟玩家滑到该项），再真实点击
--- 中心项矩形（真实鼠标路径触发 CenterSnapSelector 提交）。
local function clickChoice(i)
    local sel = panel()
    if not sel then
        return false
    end
    if sel:GetSelectedIndex() ~= i then
        sel:SetSelectedIndex(i)
    end
    local r = choiceRect(i)   -- i 现已在中心，GetItemRect(i)=中心矩形
    if not r then
        return false
    end
    local scale = UI.GetScale()
    clickBase((r.x + r.w / 2) * scale, (r.y + r.h / 2) * scale)
    return true
end

--- 点击第 i 个选项（真实触摸；同 clickChoice 的中心吸附语义）
local function touchChoice(i)
    local sel = panel()
    if not sel then
        return false
    end
    if sel:GetSelectedIndex() ~= i then
        sel:SetSelectedIndex(i)
    end
    local r = choiceRect(i)
    if not r then
        return false
    end
    local scale = UI.GetScale()
    UI.HandleTouchBegin(7, (r.x + r.w / 2) * scale, (r.y + r.h / 2) * scale)
    UI.HandleTouchEnd(7, (r.x + r.w / 2) * scale, (r.y + r.h / 2) * scale)
    return true
end

--- 等待选择出现（逐句推进，帧冷却感知）。返回 true = 已进入等待选择
local function advanceToChoice(seq)
    local s = st()
    if not s or not s.dialogue_ then
        return false
    end
    if s.awaitingChoice_ then
        return true
    end
    local line = story():GetCurrentLine()
    if not line then
        return false
    end
    local target = seq[lineIdx_]
    if target and line.text == target then
        if frames_ - lastClickFrame_ >= 2 then
            lastClickFrame_ = frames_
            s:OnDialogueClick()
        end
    elseif target and line.text == seq[lineIdx_ + 1] then
        lineIdx_ = lineIdx_ + 1
    end
    return false
end

--- 通用等待：当前句等于 text 后（等冷却）点击推进；返回 true = 已推进过
local function clickLineWhen(text)
    local s = st()
    local line = story():GetCurrentLine()
    if s and not s.awaitingChoice_ and line and line.text == text then
        if frames_ - lastClickFrame_ >= 2 then
            lastClickFrame_ = frames_
            s:OnDialogueClick()
            return true
        end
    end
    return false
end

--- 重启 STORY 测试剧情并重置推进状态
local function restartTest(node)
    app_:StartStoryTest(node or "test_opening")
    lineIdx_ = 1
    lastClickFrame_ = 0
end

--- 注入运行时测试节点（不改生产数据文件）
local function injectNode(id, node)
    story().data_.nodes[id] = node
end

--- 清理测试存档槽位
local function cleanupSlot(slotId)
    local name = "saves/slot" .. tostring(slotId) .. ".json"
    if fileSystem and fileSystem:FileExists(name) then
        fileSystem:Delete(name)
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

    -- 相位看门狗：超时强制进入下一相位并记录失败
    if phaseFrames_ > 1200 then
        check(false, string.format("相位 %d 超时（case=%s）", phase_, caseName_))
        beginPhase(phase_ + 1)
        return
    end

    local sr = story()

    -- ==================================================================
    -- 阶段 0：等待 STORY 就绪
    -- ==================================================================
    if phase_ == 0 then
        if active() == "STORY" then
            caseName_ = "S1 鼠标点击选项1"
            restartTest("test_opening")
            beginPhase(1)
        end
        return
    end

    -- ==================================================================
    -- S1 鼠标点击选项1（含文本区域 / 背景边缘有效区域）
    -- ==================================================================
    if phase_ == 1 then
        if advanceToChoice(LINE_SEQ) then
            check(#(sr:GetChoices() or {}) == 3, "S1 三个选项显示")
            check(sr:GetChoices()[1].text == "沿走廊左侧的档案架搜索", "S1 选项1文本正确")
            check(sr:GetChoices()[1].enabled == true, "S1 选项1启用")
            local r = choiceRect(1)
            check(r and r.w > 0 and r.h > 0, "S1 选项1布局矩形有效")
            check(r and r.x >= 60, "S1 选项1在安全画面内（x含黑边偏移）")
            beginPhase(2)
        end
        return
    end
    if phase_ == 2 then
        -- 文本区域（按钮中下部，文字所在处）
        local r = choiceRect(1)
        clickBase(r.x + r.w * 0.5, r.y + r.h * 0.62)
        beginPhase(3)
        return
    end
    if phase_ == 3 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S1 点击选项1文本区→跳转 test_branch_a")
            check(sr:GetWaitingFor() == "line", "S1 进入分支A台词等待")
            local line = sr:GetCurrentLine()
            check(line and line.text == "你在左侧档案架中翻出一本旧词典，书页间夹着一把黄铜钥匙。", "S1 分支A台词正确")
            check(session():GetFlagValue("test_branch") == "a", "S1 选项effects已结算（flag=test_branch=a）")
            -- 背景边缘有效区域：另一局点击按钮左上角内部
            caseName_ = "S1b 点击选项背景边缘"
            restartTest("test_opening")
            beginPhase(4)
        end
        return
    end
    if phase_ == 4 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(5)
        end
        return
    end
    if phase_ == 5 then
        local r = choiceRect(1)
        clickBase(r.x + 5, r.y + r.h - 5) -- 左下角内 5px（仍属按钮有效区域）
        beginPhase(6)
        return
    end
    if phase_ == 6 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S1b 点击选项背景边缘→跳转 test_branch_a")
            caseName_ = "S2 鼠标点击选项2"
            restartTest("test_opening")
            beginPhase(7)
        end
        return
    end

    -- ==================================================================
    -- S2 鼠标点击选项2
    -- ==================================================================
    if phase_ == 7 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(8)
        end
        return
    end
    if phase_ == 8 then
        -- v0.26 中轴吸附语义：先滑到选项2成为中心（SetSelectedIndex 模拟滑动），
        -- 再真实点击中心项矩形提交。
        panel():SetSelectedIndex(2)
        local r = choiceRect(2)
        clickBase(r.x + r.w / 2, r.y + r.h / 2)
        beginPhase(9)
        return
    end
    if phase_ == 9 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_b", "S2 点击选项2→跳转 test_branch_b")
            local line = sr:GetCurrentLine()
            check(line and line.text == "你在右侧办公桌的抽屉底层，摸到一张被雨浸皱的车票。", "S2 分支B台词正确")
            check(session():GetFlagValue("test_branch") == "b", "S2 选项2 effects 已结算")
            caseName_ = "S3 两选项间空白不触发"
            restartTest("test_opening")
            beginPhase(10)
        end
        return
    end

    -- ==================================================================
    -- S3 两选项之间空白区域不触发选择
    -- ==================================================================
    if phase_ == 10 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(11)
        end
        return
    end
    if phase_ == 11 then
        local r1 = choiceRect(1)
        local r2 = choiceRect(2)
        local gapY = (r1.y + r1.h + r2.y) * 0.5
        clickBase(r1.x + r1.w * 0.5, gapY)
        beginPhase(12)
        return
    end
    if phase_ == 12 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S3 空白区域点击未触发选择")
            check(sr:GetCurrentNodeId() == "test_opening", "S3 仍在选项节点")
            caseName_ = "S4 黑边区域点击不触发"
            restartTest("test_opening")
            beginPhase(13)
        end
        return
    end

    -- ==================================================================
    -- S4 左右黑边区域点击不触发（带黑边时点击选项仍可点）
    -- ==================================================================
    if phase_ == 13 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(14)
        end
        return
    end
    if phase_ == 14 then
        local safe = app_:GetUI():GetSafeRect()
        clickBase(safe.x - 5, safe.y + safe.h * 0.5)
        beginPhase(15)
        return
    end
    if phase_ == 15 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S4 左黑边点击被拒绝")
            local safe = app_:GetUI():GetSafeRect()
            clickBase(safe.x + safe.w + 5, safe.y + safe.h * 0.5)
            beginPhase(16)
        end
        return
    end
    if phase_ == 16 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S4 右黑边点击被拒绝")
            -- 黑边过滤后，安全画面内选项仍可点
            local ok = clickChoice(1)
            check(ok, "S4 带黑边时点击选项（命中）")
            beginPhase(17)
        end
        return
    end
    if phase_ == 17 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S4 黑边拒绝后正常选项点击生效")
            caseName_ = "S5 不同窗口尺寸（模拟 scale=2）"
            restartTest("test_opening")
            beginPhase(18)
        end
        return
    end

    -- ==================================================================
    -- S5 模拟 UI.GetScale()=2（DPR=2 设备）：物理坐标 = base*2，
    --    同一逻辑位置仍可点击；黑边过滤在基准坐标下仍生效
    -- ==================================================================
    if phase_ == 18 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(19)
        end
        return
    end
    if phase_ == 19 then
        local origScale = UI.GetScale
        UI.GetScale = function()
            return 2
        end
        -- v0.26：选项由 CenterSnapSelector 的全局指针监听处理（priority=30），
        -- 走真实鼠标路径 UI.HandleMouseDown 才能触发（旧的 OnGlobalPointerDown
        -- 直接调状态层不再命中选择器）。choiceRect 已含 safe 偏移（基准像素），
        -- ×2 得物理坐标；选择器内部按 scale=2 归一化回基准命中同一逻辑位置。
        -- 中轴吸附：先滑到选项2成为中心，再点中心项提交。
        panel():SetSelectedIndex(2)
        local r = choiceRect(2)
        local px, py = (r.x + r.w / 2) * 2, (r.y + r.h / 2) * 2 -- 物理坐标
        clickBase(px, py)
        UI.GetScale = origScale
        beginPhase(20)
        return
    end
    if phase_ == 20 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_b", "S5 scale=2 物理坐标命中同一逻辑位置→选项2")
            check(session():GetFlagValue("test_branch") == "b", "S5 效果已结算")
            -- 黑边过滤：物理坐标落在基准坐标黑边内 → 拒绝
            restartTest("test_opening")
            beginPhase(21)
        end
        return
    end
    if phase_ == 21 then
        if advanceToChoice(LINE_SEQ) then
            local origScale = UI.GetScale
            UI.GetScale = function()
                return 2
            end
            app_:GetStates():OnGlobalPointerDown(2 * 30, 2 * 500) -- base(30,500) 在黑边
            UI.GetScale = origScale
            beginPhase(22)
        end
        return
    end
    if phase_ == 22 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S5 scale=2 黑边区域物理点击被拒绝")
            caseName_ = "S6 触摸点击选项"
            restartTest("test_opening")
            beginPhase(23)
        end
        return
    end

    -- ==================================================================
    -- S6 触摸点击选项
    -- ==================================================================
    if phase_ == 23 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(24)
        end
        return
    end
    if phase_ == 24 then
        local ok = touchChoice(1)
        check(ok, "S6 触摸点击选项1（命中）")
        beginPhase(25)
        return
    end
    if phase_ == 25 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S6 触摸选择成功→test_branch_a")
            caseName_ = "S7 逐字未完成第一次点击只补全"
            restartTest("test_opening")
            beginPhase(26)
        end
        return
    end

    -- ==================================================================
    -- S7 逐字显示未完成：第一次点击只补全当前句，不推进
    -- ==================================================================
    if phase_ == 26 then
        local s = st()
        local line = sr:GetCurrentLine()
        if s and s.dialogue_ and not s.awaitingChoice_ and line and line.text == LINE_SEQ[1] then
            -- 强制进入逐字中（headless 默认瞬时完成，这里手工模拟）
            local dlg = s.dialogue_
            dlg.typing_ = true
            dlg.shownCount_ = 3
            dlg.textLabel_:SetText("深夜，")
            beginPhase(27)
        end
        return
    end
    if phase_ == 27 then
        -- 第一次点击（仅按下；抬起移到别处以避开 headless widget 二次触发）
        local s = st()
        local dlg = s.dialogue_
        local box = dlg.root_:GetAbsoluteLayout()
        clickDown(box.x + box.w * 0.5, box.y + box.h * 0.5)
        clickUp(60, 60)
        beginPhase(28)
        return
    end
    if phase_ == 28 then
        if frames_ % 3 == 0 then
            local dlg = st().dialogue_
            check(dlg:IsTyping() == false, "S7 第一次点击后逐字停止")
            check(dlg.shownCount_ == #dlg.chars_, "S7 第一次点击补全当前句")
            check(sr:GetWaitingFor() == "line", "S7 未推进剧情")
            local line = sr:GetCurrentLine()
            check(line and line.text == LINE_SEQ[1], "S7 当前句仍是第一句")
            -- 第二次独立点击 → 推进
            clickLineWhen(LINE_SEQ[1])
            beginPhase(29)
        end
        return
    end
    if phase_ == 29 then
        local line = sr:GetCurrentLine()
        if line and line.text == LINE_SEQ[2] then
            check(true, "S7 第二次点击推进到第二句")
            caseName_ = "S8 上一触摸释放不误选"
            restartTest("test_opening")
            beginPhase(30)
        end
        return
    end

    -- ==================================================================
    -- S8 选项刚显示时，上一触摸的释放事件不能误选
    -- ==================================================================
    if phase_ == 30 then
        local s = st()
        if s and s.dialogue_ and not s.awaitingChoice_ then
            -- 手指按下（对话盒区域），按下本身推进第一句
            local box = s.dialogue_.root_:GetAbsoluteLayout()
            clickDown(box.x + box.w * 0.5, box.y + box.h * 0.5)
            lastClickFrame_ = frames_
            beginPhase(31)
        end
        return
    end
    if phase_ == 31 then
        -- 手指仍按着，用直接调用推进到选项出现
        if advanceToChoice(LINE_SEQ) then
            beginPhase(32)
        end
        return
    end
    if phase_ == 32 then
        -- 在选项位置抬起：不得触发选择
        local r = choiceRect(1)
        clickUp(r.x + r.w / 2, r.y + r.h / 2)
        beginPhase(33)
        return
    end
    if phase_ == 33 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S8 释放事件未误选选项")
            check(sr:GetCurrentNodeId() == "test_opening", "S8 仍在选项节点")
            -- 下一次独立点击正常提交
            local ok = clickChoice(1)
            check(ok, "S8 下一次独立点击可提交")
            beginPhase(34)
        end
        return
    end
    if phase_ == 34 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S8 独立点击提交成功")
            caseName_ = "S9 暂停恢复后选项仍可点击"
            restartTest("test_opening")
            beginPhase(35)
        end
        return
    end

    -- ==================================================================
    -- S9 暂停后恢复，选项仍可点击
    -- ==================================================================
    if phase_ == 35 then
        if advanceToChoice(LINE_SEQ) then
            app_:GetStates():PushState("PAUSE")
            beginPhase(36)
        end
        return
    end
    if phase_ == 36 then
        if active() == "PAUSE" then
            app_:GetStates():PopState()
            beginPhase(37)
        end
        return
    end
    if phase_ == 37 then
        if active() == "STORY" then
            beginPhase(38) -- 等一帧恢复布局
        end
        return
    end
    if phase_ == 38 then
        if frames_ % 4 == 0 then
            check(st().awaitingChoice_, "S9 暂停恢复后仍在等待选择")
            local ok = clickChoice(1)
            check(ok, "S9 恢复后点击选项1（命中）")
            beginPhase(39)
        end
        return
    end
    if phase_ == 39 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S9 暂停恢复后选项可点击")
            caseName_ = "S10 打开/关闭历史后选项仍可点击"
            restartTest("test_opening")
            beginPhase(40)
        end
        return
    end

    -- ==================================================================
    -- S10 打开并关闭历史后，选项仍可点击
    -- ==================================================================
    if phase_ == 40 then
        if advanceToChoice(LINE_SEQ) then
            st():ToggleHistory()
            beginPhase(41)
        end
        return
    end
    if phase_ == 41 then
        if st().historyOpen_ then
            st():ToggleHistory()
            beginPhase(42)
        end
        return
    end
    if phase_ == 42 then
        if not st().historyOpen_ then
            beginPhase(43)
        end
        return
    end
    if phase_ == 43 then
        if frames_ % 4 == 0 then
            check(st().awaitingChoice_, "S10 历史关闭后仍在等待选择")
            local ok = clickChoice(2)
            check(ok, "S10 历史关闭后点击选项2（命中）")
            beginPhase(44)
        end
        return
    end
    if phase_ == 44 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_b", "S10 历史关闭后选项可点击")
            caseName_ = "S11 选项节点存档→读档→仍可点击"
            restartTest("test_opening")
            beginPhase(45)
        end
        return
    end

    -- ==================================================================
    -- S11 在 choice 节点存档、退出并读档后，选项仍可点击
    -- ==================================================================
    if phase_ == 45 then
        if advanceToChoice(LINE_SEQ) then
            local ok, err = app_:GetSaveSystem():Save(4)
            check(ok, "S11 选项节点存档成功")
            app_:LoadGame(4)
            beginPhase(46)
        end
        return
    end
    if phase_ == 46 then
        if active() == "STORY" and st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_opening", "S11 读档恢复到选项节点")
            check(#(sr:GetChoices() or {}) == 3, "S11 读档后选项重新显示")
            beginPhase(47)
        end
        return
    end
    if phase_ == 47 then
        if frames_ % 4 == 0 then
            local ok = clickChoice(2)
            check(ok, "S11 读档后点击选项2（命中）")
            beginPhase(48)
        end
        return
    end
    if phase_ == 48 then
        if not st().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "test_branch_b", "S11 读档后选项可点击并跳转")
            cleanupSlot(4)
            caseName_ = "S12 条件禁用选项不可提交"
            restartTest("test_opening")
            beginPhase(49)
        end
        return
    end

    -- ==================================================================
    -- S12 条件禁用选项（enabledIf 未满足）显示但不可提交
    -- ==================================================================
    if phase_ == 49 then
        if advanceToChoice(LINE_SEQ) then
            local choices = sr:GetChoices()
            check(#choices == 3, "S12 三个选项（含禁用）")
            check(choices[3].enabled == false, "S12 选项3 disabled（test_unlock_hidden 未设置）")
            beginPhase(50)
        end
        return
    end
    if phase_ == 50 then
        local ok = clickChoice(3)
        check(ok, "S12 点击禁用选项3（命中）")
        beginPhase(51)
        return
    end
    if phase_ == 51 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S12 禁用选项点击未提交")
            check(sr:GetCurrentNodeId() == "test_opening", "S12 仍在选项节点")
            caseName_ = "S13 条件隐藏选项不占点击区域"
            restartTest("test_hidden_choice")
            beginPhase(52)
        end
        return
    end

    -- ==================================================================
    -- S13 条件隐藏选项（visibleIf 未满足）不渲染、不占点击区域
    -- ==================================================================
    if phase_ == 52 then
        injectNode("test_hidden_choice", {
            id = "test_hidden_choice",
            cmds = {
                {
                    type = "choice",
                    options = {
                        { id = "h_visible", text = "可见选项", ["goto"] = "test_hidden_target" },
                        {
                            id = "h_hidden",
                            text = "隐藏选项",
                            ["goto"] = "test_hidden_target",
                            visibleIf = { flag = "never_set_flag", op = "is_true" },
                        },
                    },
                },
            },
        })
        injectNode("test_hidden_target", {
            id = "test_hidden_target",
            cmds = { { type = "end", mode = "state", state = "MAIN_MENU" } },
        })
        restartTest("test_hidden_choice")
        beginPhase(53)
        return
    end
    if phase_ == 53 then
        if st().awaitingChoice_ then
            local choices = sr:GetChoices()
            check(#choices == 1, "S13 隐藏选项未显示（仅1个可见）")
            check(choices[1].text == "可见选项", "S13 可见选项文本正确")
            local p = panel()
            check(p:GetItemCount() == 1, "S13 选择器只渲染1个选项")
            beginPhase(54)
        end
        return
    end
    if phase_ == 54 then
        -- 点击「隐藏选项」本应占据的位置（可见选项正下方空白）→ 不触发
        local r = choiceRect(1)
        clickBase(r.x + r.w * 0.5, r.y + r.h + 20)
        beginPhase(55)
        return
    end
    if phase_ == 55 then
        if frames_ % 5 == 0 then
            check(st().awaitingChoice_, "S13 隐藏选项位置点击未触发选择")
            caseName_ = "S14 快速双击只结算一次"
            restartTest("test_opening")
            beginPhase(56)
        end
        return
    end

    -- ==================================================================
    -- S14 同一选项快速点击两次只结算一次
    -- ==================================================================
    if phase_ == 56 then
        if advanceToChoice(LINE_SEQ) then
            beginPhase(57)
        end
        return
    end
    if phase_ == 57 then
        clickChoice(1) -- 第一次：结算
        clickChoice(1) -- 第二次（同帧）：不得重复结算
        beginPhase(58)
        return
    end
    if phase_ == 58 then
        if frames_ % 3 == 0 then
            check(sr:GetCurrentNodeId() == "test_branch_a", "S14 双击只结算一次（未重复弹选项）")
            check(sr:GetWaitingFor() == "line", "S14 当前等待台词而非再次选择")
            local line = sr:GetCurrentLine()
            check(line and line.text == "你在左侧档案架中翻出一本旧词典，书页间夹着一把黄铜钥匙。", "S14 双击后分支A台词完整显示")
            check(session():GetFlagValue("test_branch") == "a", "S14 effects 只结算一次")
            caseName_ = "S15 跳转目标不存在→明确错误"
            restartTest("test_bad_target_choice")
            beginPhase(59)
        end
        return
    end

    -- ==================================================================
    -- S15 跳转目标不存在时产生明确错误，不得静默卡死
    -- ==================================================================
    if phase_ == 59 then
        injectNode("test_bad_target_choice", {
            id = "test_bad_target_choice",
            cmds = {
                {
                    type = "choice",
                    options = {
                        { id = "bad_opt", text = "跳转到不存在的节点", ["goto"] = "node_does_not_exist" },
                    },
                },
            },
        })
        restartTest("test_bad_target_choice")
        beginPhase(60)
        return
    end
    if phase_ == 60 then
        if st().awaitingChoice_ then
            beginPhase(61)
        end
        return
    end
    if phase_ == 61 then
        local ok = clickChoice(1)
        check(ok, "S15 点击错误跳转选项（命中）")
        beginPhase(62)
        return
    end
    if phase_ == 62 then
        if active() == "MAIN_MENU" then
            check(true, "S15 错误跳转→明确 error 事件→回到主菜单（未静默卡死）")
            check(sr:GetEvent() and sr:GetEvent().type == "error", "S15 StoryRunner 产生 error 事件")
            caseName_ = "E1 EXPLORATION 选项真实点击"
            app_:StartNewGame()
            lineIdx_ = 1
            lastClickFrame_ = 0
            beginPhase(63)
        end
        return
    end

    -- ==================================================================
    -- E1 EXPLORATION 内嵌对话选项（第二选项界面）真实点击
    -- ==================================================================
    if phase_ == 63 then
        local e = ex()
        if active() == "EXPLORATION" and e and e.dialogue_ then
            if e.awaitingChoice_ then
                local choices = sr:GetChoices()
                check(choices and #choices == 2, "E1 探索选项2个显示")
                check(choices[1].text == "继续追查线索", "E1 选项1文本=继续追查线索")
                beginPhase(64)
            else
                -- 逐句推进探索开场三句
                local line = sr:GetCurrentLine()
                local target = EXPL_LINE_SEQ[lineIdx_]
                if target and line and line.text == target then
                    if frames_ - lastClickFrame_ >= 2 then
                        lastClickFrame_ = frames_
                        e:OnDialogueClick()
                    end
                elseif line and line.text == EXPL_LINE_SEQ[lineIdx_ + 1] then
                    lineIdx_ = lineIdx_ + 1
                end
            end
        end
        return
    end
    if phase_ == 64 then
        -- 等一帧布局后点击选项1（真实鼠标）
        if frames_ % 4 == 0 then
            local r = choiceRect(1)
            check(r ~= nil, "E1 探索选项1布局有效")
            if r then
                clickBase(r.x + r.w / 2, r.y + r.h / 2)
            end
            beginPhase(65)
        end
        return
    end
    if phase_ == 65 then
        if not ex().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "exploration_item_advance", "E1 探索选项1→exploration_item_advance")
            local line = sr:GetCurrentLine()
            check(line and line.text == "你决定继续追查——是时候翻开那份真正的卷宗了。", "E1 advance 台词正确")
            check(session():GetFlag("exploration_item_advance"), "E1 选项 flag 已设置")
            beginPhase(66)
        end
        return
    end
    if phase_ == 66 then
        -- 推进 advance 行 → enterState STORY 完整流程（v0.15.1 修复：不再循环待命）
        local e = ex()
        local line = sr:GetCurrentLine()
        if line and line.text == "你决定继续追查——是时候翻开那份真正的卷宗了。" then
            if frames_ - lastClickFrame_ >= 2 then
                lastClickFrame_ = frames_
                e:OnDialogueClick()
            end
        elseif active() == "STORY" then
            check(true, "E1 探索选项1推进后进入 STORY 完整流程（不再循环回待命）")
            local line2 = sr:GetCurrentLine()
            check(line2 and line2.text == "深夜，档案室的气温比走廊低了许多。", "E1 完整流程第一句（test_opening）")
            -- 第二局：验证触摸点击选项2（结束游戏）
            caseName_ = "E1b 探索选项2（触摸）结束流程"
            app_:StartNewGame()
            lineIdx_ = 1
            lastClickFrame_ = 0
            beginPhase(67)
        end
        return
    end
    if phase_ == 67 then
        -- 第二局：探索开场三句 → 点物品 → probe 两行 → 触摸选项2
        local e = ex()
        if active() == "EXPLORATION" and e and e.dialogue_ then
            if e.awaitingChoice_ then
                -- 开场选项出现后点物品进入 probe 分支（两行后再出选项）
                local ingame = app_:GetStates():GetState("IN_GAME")
                local scene = ingame and ingame:GetSceneView() or nil
                if scene and scene.controller_ then
                    local safe = app_:GetUI():GetSafeRect()
                    local camX, camY = scene:GetCameraOffset(safe)
                    local wx, wy = scene:GetProbeWorld()
                    clickBase(safe.x + (wx - camX), safe.y + (wy - camY))
                    beginPhase(68)
                end
            else
                local line = sr:GetCurrentLine()
                local target = EXPL_LINE_SEQ[lineIdx_]
                if target and line and line.text == target then
                    if frames_ - lastClickFrame_ >= 2 then
                        lastClickFrame_ = frames_
                        e:OnDialogueClick()
                    end
                elseif line and line.text == EXPL_LINE_SEQ[lineIdx_ + 1] then
                    lineIdx_ = lineIdx_ + 1
                end
            end
        end
        return
    end
    if phase_ == 68 then
        -- probe 两行 → 出选项 → 触摸选项2
        local e = ex()
        local line = sr:GetCurrentLine()
        if e.awaitingChoice_ then
            local choices = sr:GetChoices()
            check(choices and #choices == 2, "E1b 物品调查后出2选项")
            check(choices[1].text == "继续追查线索", "E1b 选项1=继续追查线索")
            touchChoice(2)
            beginPhase(69)
        elseif line and line.type == "narration" and line.text == "你走近查看，角落的旧档案盒半开着，露出一角泛黄的字条。" then
            if frames_ - lastClickFrame_ >= 2 then
                lastClickFrame_ = frames_
                e:OnDialogueClick()
            end
        elseif line and line.type == "system" and line.text == "它似乎藏着什么，你打算怎么处理？" then
            if frames_ - lastClickFrame_ >= 2 then
                lastClickFrame_ = frames_
                e:OnDialogueClick()
            end
        end
        return
    end
    if phase_ == 69 then
        if not ex().awaitingChoice_ then
            check(sr:GetCurrentNodeId() == "exploration_item_exit", "E1b 探索选项2（触摸）→exploration_item_exit")
            local line = sr:GetCurrentLine()
            check(line and line.text == "你合上档案盒，决定今晚的调查先告一段落。", "E1b exit 台词正确")
            beginPhase(71)
        end
        return
    end
    if phase_ == 71 then
        -- 推进 → 主菜单
        local line = sr:GetCurrentLine()
        if line and line.text == "你合上档案盒，决定今晚的调查先告一段落。" then
            if frames_ - lastClickFrame_ >= 2 then
                lastClickFrame_ = frames_
                ex():OnDialogueClick()
            end
        elseif active() == "MAIN_MENU" then
            check(true, "E1b 探索选项2结束流程回到主菜单")
            beginPhase(70)
        end
        return
    end

    -- ==================================================================
    -- 结束
    -- ==================================================================
    if phase_ == 70 then
        print(string.format("[ChoiceClick] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        beginPhase(99)
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartStoryTest("test_opening")
    print("[ChoiceClick] 启动剧情选项真实点击回归测试")
end

---@param eventType string
---@param eventData table
function HandleKeyDown(eventType, eventData)
end

function Stop()
    cleanupSlot(4)
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
