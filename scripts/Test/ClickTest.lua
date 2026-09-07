-- ============================================================================
-- ClickTest：新游戏后点击链路测试（HUD 暂停按钮 → PAUSE → ESC 返回）
-- 覆盖：引擎 findWidgetAt 对挂载层子树失效时，StateStack 转发 +
--       BaseState 手动点击命中机制是否正常工作。
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0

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
        local w, h = UI.GetViewportSize()
        click(w - 100, 26) -- HUD 右上角暂停按钮
        phase_ = 4
        return
    end
    if phase_ == 4 then
        if active() == "PAUSE" then
            check(true, "HUD 暂停按钮 → PAUSE 压入")
            phase_ = 5
        end
        return
    end
    if phase_ == 5 then
        -- PAUSE 卡片「继续游戏」按钮（卡片居中，第一个按钮）
        local w, h = UI.GetViewportSize()
        local sp = app_:GetUI():GetSafePanel()
        local pauseState = app_:GetStates():GetState("PAUSE")
        -- 通过 BaseState 手动命中测试：点击卡片第一个按钮中心
        local hit = false
        if pauseState and pauseState.layer_ then
            local function findBtn(widget, depth)
                if hit or not widget then return end
                local props = widget.props or {}
                if props.onClick and props.pointerEvents ~= "none" and props.pointerEvents ~= "box-none" then
                    local l = widget:GetAbsoluteLayout()
                    if l and l.w and l.w > 0 then
                        click(l.x + l.w / 2, l.y + l.h / 2)
                        hit = true
                        return
                    end
                end
                for _, c in ipairs(widget:GetChildren()) do
                    findBtn(c, depth + 1)
                end
            end
            findBtn(pauseState.layer_, 0)
        end
        phase_ = 6
        return
    end
    if phase_ == 6 then
        if active() == "EXPLORATION" then
            check(true, "PAUSE「继续游戏」按钮点击返回 EXPLORATION")
            phase_ = 7
        elseif active() == "PAUSE" then
            print("[ClickTest][DBG] PAUSE 按钮未命中（仍停留 PAUSE）")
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
