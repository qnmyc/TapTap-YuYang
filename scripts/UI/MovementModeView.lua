-- ============================================================================
-- MovementModeView：虚拟摇杆（左下角，MOVEMENT 模式下显示）
-- 职责：纯显示 + 触摸捕获。一个触点从按下到松开全程绑定同一 pointerId，
--       松开/取消时主动清零向量并复位摇杆头。
-- 不负责移动逻辑：把归一化向量通过 onMove 回调交给 PlayerController。
--
-- 输入优先级说明：
--   本视图通过 UI.Input 全局监听 PointerDown/Move/Up/Cancel（priority=10）。
--   是否响应受 enabled 门控（由 HudView 根据 EXPLORATION 活动状态 /
--   bottomMode / 覆盖层 控制），模态界面打开时会被禁用并强制释放。
--   点击黑色留边（安全画面外）不捕获。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Display = require("Core/Display")
local InputDebug = require("Core/InputDebug")

local MovementModeView = {}
MovementModeView.__index = MovementModeView
---@class MovementModeView

-- 视觉尺寸（基准像素）
local BASE_RADIUS = 88
local KNOB_RADIUS = 34
local MOVE_RADIUS = 58
local CAPTURE_RADIUS = 132
local DEAD_ZONE = 0.05

---@return MovementModeView
function MovementModeView.New()
    local self = setmetatable({}, MovementModeView)
    ---@type Widget|nil
    self.root_ = nil
    ---@type Widget|nil
    self.knob_ = nil
    ---@type Widget|nil
    self.captureBox_ = nil
    self.enabled_ = false
    self.capturedPointerId_ = nil
    ---@type function|nil
    self.onMove = nil
    self.downX_ = 0
    self.downY_ = 0
    self.vecX_ = 0
    self.vecY_ = 0
    self.listenerIds_ = {}
    return self
end

--- 构建摇杆 UI（左下角）。返回根容器。
---@return Widget
function MovementModeView:Build()
    local size = BASE_RADIUS * 2
    self.knob_ = UI.Panel {
        id = "movementJoystickKnob",
        position = "absolute",
        left = BASE_RADIUS - KNOB_RADIUS,
        top = BASE_RADIUS - KNOB_RADIUS,
        width = KNOB_RADIUS * 2,
        height = KNOB_RADIUS * 2,
        backgroundColor = { 255, 255, 255, 190 },
        borderColor = { 255, 255, 255, 255 },
        borderWidth = 1,
        borderRadius = KNOB_RADIUS,
        pointerEvents = "none",
    }
    self.root_ = UI.Panel {
        id = "movementJoystick",
        position = "absolute",
        left = 28,
        bottom = 28,
        width = size,
        height = size,
        pointerEvents = "box-none",
        children = {
            -- 底盘
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundColor = { 0, 0, 0, 110 },
                borderColor = { 255, 255, 255, 120 },
                borderWidth = 2,
                borderRadius = BASE_RADIUS,
                pointerEvents = "none",
            },
            -- 内圈指示
            UI.Panel {
                position = "absolute",
                left = BASE_RADIUS * 0.5 - 1, top = BASE_RADIUS * 0.5 - 1,
                width = BASE_RADIUS, height = BASE_RADIUS,
                borderColor = { 255, 255, 255, 70 },
                borderWidth = 1,
                borderRadius = BASE_RADIUS * 0.5,
                pointerEvents = "none",
            },
            -- 摇杆头
            self.knob_,
        },
    }
    self:RegisterInput()
    return self.root_
end

--- 注册全局指针监听（一次注册，用 enabled 门控响应）
function MovementModeView:RegisterInput()
    self.listenerIds_[1] = UI.Input.On("PointerDown", function(event)
        self:OnPointerDown(event)
    end, 10)
    self.listenerIds_[2] = UI.Input.On("PointerMove", function(event)
        self:OnPointerMove(event)
    end, 10)
    self.listenerIds_[3] = UI.Input.On("PointerUp", function(event)
        self:OnPointerUp(event)
    end, 10)
    self.listenerIds_[4] = UI.Input.On("PointerCancel", function(event)
        self:OnPointerCancel(event)
    end, 10)
end

function MovementModeView:Shutdown()
    for _, id in ipairs(self.listenerIds_) do
        UI.Input.Off("PointerDown", id)
        UI.Input.Off("PointerMove", id)
        UI.Input.Off("PointerUp", id)
        UI.Input.Off("PointerCancel", id)
    end
    self.listenerIds_ = {}
end

-- ---------------------------------------------------------------------------
-- 门控
-- ---------------------------------------------------------------------------

--- 启用/禁用摇杆。禁用时强制释放当前触点并清零向量。
---@param enabled boolean
function MovementModeView:SetEnabled(enabled)
    if enabled == self.enabled_ then
        return
    end
    self.enabled_ = enabled
    if not enabled then
        self:Release()
    end
end

---@return boolean
function MovementModeView:IsEnabled()
    return self.enabled_
end

---@return boolean
function MovementModeView:IsCapturing()
    return self.capturedPointerId_ ~= nil
end

-- ---------------------------------------------------------------------------
-- 触摸处理
-- ---------------------------------------------------------------------------

--- 当前捕获区域中心（绝对坐标，基准像素）。每次按下时刷新。
---@return number, number
function MovementModeView:GetCenter()
    if not self.root_ then
        return 0, 0
    end
    local l = self.root_:GetAbsoluteLayout()
    return l.x + l.w * 0.5, l.y + l.h * 0.5
end

--- 全局指针事件坐标为「屏幕像素」，摇杆布局（GetAbsoluteLayout）为「基准像素」。
--- 与 StateStack 一致：按 UI.GetScale() 归一化后再参与命中/偏移计算，
--- 否则 DPR>1 / 密度自适应窗口下摇杆捕获区域与视觉位置偏移。
---@param event table
---@return number baseX, number baseY
function MovementModeView:ToBasePixel(event)
    local x, y = event.x, event.y
    local scale = UI.GetScale()
    if scale and scale > 0 and scale ~= 1 then
        x = x / scale
        y = y / scale
    end
    return x, y
end

function MovementModeView:OnPointerDown(event)
    if not self.enabled_ or self.capturedPointerId_ ~= nil then
        return
    end
    local bx, by = self:ToBasePixel(event)
    -- 黑色留边区域不响应
    if not Display.IsPointInSafeArea(bx, by) then
        return
    end
    local cx, cy = self:GetCenter()
    local dx = bx - cx
    local dy = by - cy
    if math.sqrt(dx * dx + dy * dy) > CAPTURE_RADIUS then
        return
    end
    self.capturedPointerId_ = event.pointerId
    self.downX_ = bx
    self.downY_ = by
    self:UpdateFromPointer(bx, by)
    if InputDebug.IsEnabled() then
        InputDebug.Log("摇杆捕获 pointerId=%s base=(%s,%s) 中心=(%s,%s)",
            tostring(event.pointerId), bx, by, cx, cy)
    end
end

function MovementModeView:OnPointerMove(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    local bx, by = self:ToBasePixel(event)
    self:UpdateFromPointer(bx, by)
end

function MovementModeView:OnPointerUp(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    self:Release()
end

function MovementModeView:OnPointerCancel(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    self:Release()
end

--- 根据手指位置更新向量与摇杆头
---@param px number 屏幕基准像素 X
---@param py number 屏幕基准像素 Y
function MovementModeView:UpdateFromPointer(px, py)
    local cx, cy = self:GetCenter()
    local dx = px - cx
    local dy = py - cy
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist > MOVE_RADIUS then
        dx = dx * (MOVE_RADIUS / dist)
        dy = dy * (MOVE_RADIUS / dist)
    end

    -- 摇杆头位置
    if self.knob_ then
        self.knob_:SetStyle({ left = BASE_RADIUS - KNOB_RADIUS + dx, top = BASE_RADIUS - KNOB_RADIUS + dy })
    end

    -- 向量 = 偏移 / 最大行程，夹在 0~1（摇杆偏移量控制移动速度）
    local magnitude = math.min(dist / MOVE_RADIUS, 1)
    local vx, vy = 0, 0
    if magnitude > DEAD_ZONE then
        -- 死区外重映射到 0~1
        local remap = (magnitude - DEAD_ZONE) / (1 - DEAD_ZONE)
        vx = (dx / MOVE_RADIUS) * remap
        vy = (dy / MOVE_RADIUS) * remap
    end
    self.vecX_ = vx
    self.vecY_ = vy
    if self.onMove then
        self.onMove(vx, vy)
    end
end

--- 释放当前触点：清零向量、复位摇杆头
function MovementModeView:Release()
    self.capturedPointerId_ = nil
    self.vecX_ = 0
    self.vecY_ = 0
    if self.knob_ then
        self.knob_:SetStyle({ left = BASE_RADIUS - KNOB_RADIUS, top = BASE_RADIUS - KNOB_RADIUS })
    end
    if self.onMove then
        self.onMove(0, 0)
    end
end

---@return number, number
function MovementModeView:GetVector()
    return self.vecX_, self.vecY_
end

return MovementModeView
