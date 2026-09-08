-- ============================================================================
-- ClickTest：新游戏后点击链路测试（双击画面 → 右侧菜单 → 点外部返回）
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0
local pauseWait_ = 0

local function check(cond, msg)
    if cond then
        print("[ClickTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[ClickTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

--- 模拟鼠标点击（走完整 InputAdapter → StateStack/手动命中链路）
---@param x number
---@param y number
local function click(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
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
            app_:StartNewGame()
            phase_ = 1
        end
        return
    end
    if phase_ == 1 then
        if active() == "EXPLORATION" then
            check(true, "新游戏进入 EXPLORATION")
            phase_ = 2
        end
        return
    end
    if phase_ == 2 then
        -- 等一帧让布局渲染完成
        phase_ = 3
        return
    end
    if phase_ == 3 then
        -- 热区外双击不响应；随后两次 PointerDown 命中右侧小热区。
        local safe = app_:GetUI():GetSafeRect()
        local outsideX, outsideY = safe.x + safe.w * 0.50, safe.y + safe.h * 0.40
        app_:GetUI():HandleSafeDoubleTapPointerDown({ x=outsideX, y=outsideY, pointerType="mouse", button=MOUSEB_LEFT })
        app_:GetUI():HandleSafeDoubleTapPointerDown({ x=outsideX, y=outsideY, pointerType="mouse", button=MOUSEB_LEFT })
        check(active() == "EXPLORATION", "右侧热区外双击不打开菜单")
        local x, y = safe.x + safe.w * 0.90, safe.y + safe.h * 0.40
        app_:GetUI():HandleSafeDoubleTapPointerDown({ x=x, y=y, pointerType="mouse", button=MOUSEB_LEFT })
        app_:GetUI():HandleSafeDoubleTapPointerDown({ x=x, y=y, pointerType="mouse", button=MOUSEB_LEFT })
        phase_ = 4
        return
    end
    if phase_ == 4 then
        if active() == "PAUSE" then
            check(true, "双击安全画面 → PAUSE 压入")
            phase_ = 5
        end
        return
    end
    if phase_ == 5 then
        pauseWait_ = pauseWait_ + 1
        if pauseWait_ >= 18 then
            local safe = app_:GetUI():GetSafeRect()
            click(safe.x + safe.w * 0.2, safe.y + safe.h * 0.5)
            phase_ = 6
        end
        return
    end
    if phase_ == 6 then
        if active() == "EXPLORATION" then
            check(true, "点击四个菜单键以外位置 → 滑出并返回 EXPLORATION")
            phase_ = 7
        end
        return
    end
    if phase_ == 7 then
        print(string.format("[ClickTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 20
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[ClickTest] 启动点击链路测试")
end

function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
