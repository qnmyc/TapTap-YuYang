-- ============================================================================
-- ChoiceShot：选项界面截图辅助（开发用）
-- 用法：UrhoXRuntime Test/ChoiceShot.lua -tapcode_dir=<workspace> -tool_mode \
--       -graphicssurfaceless -screenshot=<绝对路径> -screenshot-frame=90 -skip_login
-- 可选 -debug-input：显示选项 HitRect 调试边框（青色），用于核对视觉与点击区域。
-- ============================================================================

local GameApp = require("GameApp")

local app_ = nil
local frames_ = 0
local lastClick_ = 0
local lineIdx_ = 1

local LINE_SEQ = { "深夜，档案室的气温比走廊低了许多。", "我在雾桥失踪案的卷宗上待了三年，它从没有像今晚这么干净。", "干净得反常，像有人赶在我之前，抽走了最关键的一页。" }

function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    local s = app_:GetStates():GetState("STORY")
    if not (s and s.dialogue_) then
        return
    end
    if s.awaitingChoice_ then
        return -- 保持选项画面等待截图
    end
    local line = app_:GetStory():GetCurrentLine()
    if not line then
        return
    end
    local target = LINE_SEQ[lineIdx_]
    if target and line.text == target then
        if frames_ - lastClick_ >= 2 then
            lastClick_ = frames_
            s:OnDialogueClick()
        end
    elseif target and line.text == LINE_SEQ[lineIdx_ + 1] then
        lineIdx_ = lineIdx_ + 1
    end
end

function HandleKeyDown(eventType, eventData)
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartStoryTest("test_opening")
    print("[ChoiceShot] 选项界面截图模式")
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
