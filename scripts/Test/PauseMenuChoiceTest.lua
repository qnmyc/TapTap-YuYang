-- ============================================================================
-- PauseMenuChoiceTest：验证剧情选项显示期间，右侧小热区仍可双击呼出菜单。
-- ============================================================================

local UI = require("urhox-libs/UI")
local GameApp = require("GameApp")

local app_ = nil
local phase_ = 0
local failed_ = 0

local function check(ok, name)
    if ok then
        print("[PauseChoiceTest] PASS " .. name)
    else
        failed_ = failed_ + 1
        print("[PauseChoiceTest] FAIL " .. name)
    end
end

local function active()
    local state = app_ and app_:GetStates():GetActiveState()
    return state and state.stateId or nil
end

local function click(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

function HandleUpdate(eventType, eventData)
    if not app_ then return end
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phase_ == 0 then
        app_:StartStoryTest("ch01_talisman_choice")
        phase_ = 1
    elseif phase_ == 1 then
        local state = app_:GetStates():GetActiveState()
        if active() == "STORY" and state.awaitingChoice_ then
            check(app_:GetStory():GetChoices() ~= nil, "剧情选项已显示")
            local safe = app_:GetUI():GetSafeRect()
            local x, y = safe.x + safe.w * 0.90, safe.y + safe.h * 0.40
            click(x, y)
            click(x, y)
            phase_ = 2
        end
    elseif phase_ == 2 then
        check(active() == "PAUSE", "选项期间双击右侧热区打开菜单")
        print("[PauseChoiceTest] 结果：" .. tostring(failed_) .. " 项失败")
        engine:Exit()
        phase_ = 3
    end
end

function HandleKeyDown(eventType, eventData)
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    SubscribeToEvent("Update", "HandleUpdate")
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
