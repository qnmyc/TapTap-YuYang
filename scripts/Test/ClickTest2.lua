-- ============================================================================
-- ClickTest2：全链路点击测试（主菜单按钮 / 对话推进 / PAUSE 按钮）
-- 覆盖：主菜单「新游戏」书脊热区 → 正式第一幕 STORY（v0.21.1 接线）→
--       点击对话盒推进 → 双击唤出右侧菜单 → 点外部返回 STORY。
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0
local pauseWait_ = 0
---@type string|nil
local firstLine_ = nil

local function check(cond, msg)
    if cond then
        print("[Click2] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[Click2] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function click(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

--- 找层内第一个可点击 widget 并点击其中心
local function clickFirstButton(state)
    if not (state and state.layer_) then
        return false
    end
    local clicked = false
    local function findBtn(widget)
        if clicked or not widget then
            return
        end
        local props = widget.props or {}
        if props.onClick and props.pointerEvents ~= "none" and props.pointerEvents ~= "box-none" then
            local l = widget:GetAbsoluteLayout()
            if l and l.w and l.w > 0 and l.h and l.h > 0 then
                click(l.x + l.w / 2, l.y + l.h / 2)
                clicked = true
                return
            end
        end
        for _, c in ipairs(widget:GetChildren()) do
            findBtn(c)
        end
    end
    findBtn(state.layer_)
    return clicked
end

function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phase_ > 20 then
        return
    end

    if phase_ == 0 then
        if active() == "MAIN_MENU" then
            phase_ = 1 -- 等一帧让主菜单布局渲染完成
        end
        return
    end
    if phase_ == 1 then
        -- 主菜单「新游戏」书脊热区（相对 safe 区域 89.53%..96.72% x 57.55%..94.4%）
        local safe = app_:GetUI():GetSafeRect()
        local bx = safe.x + safe.w * (89.53 + 7.19 / 2) / 100
        local by = safe.y + safe.h * (57.55 + 36.85 / 2) / 100
        click(bx, by)
        phase_ = 2
        return
    end
    if phase_ == 2 then
        -- v0.21.1：新游戏接正式第一幕 → STORY 开场
        if active() == "STORY" and app_:GetStory():GetCurrentLine() then
            firstLine_ = app_:GetStory():GetCurrentLine().text
            check(true, "主菜单点击「新游戏」→ 正式第一幕 STORY")
            phase_ = 3
        end
        return
    end
    if phase_ == 3 then
        phase_ = 4 -- 等一帧渲染
        return
    end
    if phase_ == 4 then
        -- STORY 背景面板/对话盒点击 → OnDialogueClick 推进（逐字先补全再推进，
        -- 连点两下保证越过首句）
        local safe = app_:GetUI():GetSafeRect()
        click(safe.x + safe.w * 0.5, safe.y + safe.h * 0.5)
        click(safe.x + safe.w * 0.5, safe.y + safe.h * 0.5)
        phase_ = 5
        return
    end
    if phase_ == 5 then
        local line = app_:GetStory():GetCurrentLine()
        check(line and line.text and line.text ~= firstLine_,
            "点击对话推进剧情（首句已越过）")
        phase_ = 6
        return
    end
    if phase_ == 6 then
        local safe = app_:GetUI():GetSafeRect()
        local x, y = safe.x + safe.w * 0.90, safe.y + safe.h * 0.40
        app_:GetUI():HandleSafeDoubleTapPointerDown({ x=x, y=y, pointerType="mouse", button=MOUSEB_LEFT })
        app_:GetUI():HandleSafeDoubleTapPointerDown({ x=x, y=y, pointerType="mouse", button=MOUSEB_LEFT })
        phase_ = 7
        return
    end
    if phase_ == 7 then
        if active() == "PAUSE" then
            check(true, "双击安全画面 → PAUSE")
            phase_ = 8
        end
        return
    end
    if phase_ == 8 then
        pauseWait_ = pauseWait_ + 1
        if pauseWait_ >= 18 then
            local safe = app_:GetUI():GetSafeRect()
            click(safe.x + safe.w * 0.2, safe.y + safe.h * 0.5)
            phase_ = 9
        end
        return
    end
    if phase_ == 9 then
        if active() == "STORY" then
            check(true, "点击四键以外位置 → 滑出并返回 STORY")
            phase_ = 10
        end
        return
    end
    if phase_ == 10 then
        print(string.format("[Click2] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 20
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[Click2] 启动全链路点击测试")
end

function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
