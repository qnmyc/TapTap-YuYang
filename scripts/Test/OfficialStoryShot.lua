-- ============================================================================
-- OfficialStoryShot：正式第一章（规范化 TXT 导入）截图辅助（开发用）
-- 用法：UrhoXRuntime Test/OfficialStoryShot.lua -tapcode_dir=/workspace -tool_mode \
--       -graphicssurfaceless -screenshot=<绝对路径> -screenshot-frame=60 \
--       -step=<inner|tutorial|exploration> -skip_login
--   -step=inner       停在主角内心独白（紫色样式）
--   -step=tutorial    停在系统教程模态框（灵力教程）
--   -step=exploration 推完全部进入探索（对话盒常驻待命）
--   缺省停在开场旁白。
-- ============================================================================

local GameApp = require("GameApp")

local app_ = nil
local frames_ = 0
local step_ = ""
local reached_ = false

function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    if reached_ then
        return
    end
    local sr = app_:GetStory()
    local st = app_:GetStates():GetState("STORY")
    if not (st and st.dialogue_) then
        return
    end
    if step_ == "" then
        -- 默认：停在开场第一句旁白
        if sr:GetCurrentLine() ~= nil then
            reached_ = true
            return
        end
    elseif step_ == "inner" then
        local line = sr:GetCurrentLine()
        if line and line.type == "thought" then
            reached_ = true -- 停在内心独白
            return
        end
    elseif step_ == "tutorial" then
        if st and st.overlayActive_ and sr:GetWaitingFor() == "modal" then
            reached_ = true -- 停在教程模态框
            return
        end
    elseif step_ == "exploration" then
        local top = app_:GetStates():GetActiveState()
        if top and top.stateId == "EXPLORATION" then
            reached_ = true -- 进入探索后停止推进（保留常驻对话盒）
            return
        end
    end
    -- 未到目标：每 2 帧推进一次（确认覆盖层 / 推进台词）
    if frames_ % 2 == 0 then
        if st and st.overlayActive_ then
            st:ConfirmCurrentOverlay()
        elseif st then
            st:OnDialogueClick()
        end
    end
end

function HandleKeyDown(eventType, eventData)
end

function Start()
    local ok, args = pcall(GetArguments)
    if ok and type(args) == "table" then
        for _, arg in ipairs(args) do
            local prefix = "-step="
            if type(arg) == "string" and arg:sub(1, #prefix) == prefix then
                step_ = arg:sub(#prefix + 1)
            end
        end
    end
    app_ = GameApp.New()
    app_:Start()
    app_:StartOfficialStory("ch01")
    print("[OfficialShot] 截图模式 step=" .. (step_ ~= "" and step_ or "narration"))
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
