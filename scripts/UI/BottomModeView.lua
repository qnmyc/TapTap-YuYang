-- ============================================================================
-- BottomModeView：左下角双状态容器（MOVEMENT 移动 / MENU 功能入口）
-- 职责：构建一次两个子视图（不重复创建），通过两张边框素材自带的页签切换模式，
--       切换时保证同一时刻只有一种模式响应输入。
-- 移动输入门控：
--   MOVEMENT 模式 → 摇杆可用，功能入口隐藏
--   MENU 模式 → 摇杆强制禁用并清零向量（键盘移动由 EXPLORATION 依据
--                HudView:GetBottomMode() 一并停用）
-- ============================================================================

local UI = require("urhox-libs/UI")
local MovementModeView = require("UI/MovementModeView")
local MenuModeView = require("UI/MenuModeView")
local HudLayout = require("UI/HudLayout")

local HUD_DIR = "image/Assets/HUD/"

---@class BottomModeView
---@field movementView_ MovementModeView
---@field menuView_ MenuModeView
local BottomModeView = {}
BottomModeView.__index = BottomModeView

BottomModeView.MODE_MOVEMENT = "MOVEMENT"
BottomModeView.MODE_MENU = "MENU"

---@return BottomModeView
function BottomModeView.New()
    local self = setmetatable({}, BottomModeView)
    self.mode_ = BottomModeView.MODE_MOVEMENT
    ---@type MovementModeView
    self.movementView_ = MovementModeView.New()
    ---@type MenuModeView
    self.menuView_ = MenuModeView.New()
    ---@type Widget|nil
    self.movementRoot_ = nil
    ---@type Widget|nil
    self.menuRoot_ = nil
    ---@type Widget|nil
    self.movementFrame_ = nil
    ---@type Widget|nil
    self.menuFrame_ = nil
    ---@type Widget|nil
    self.movementSwitch_ = nil
    ---@type Widget|nil
    self.menuSwitch_ = nil
    self.hudEnabled_ = false
    return self
end

--- 构建容器 UI（页签 + 两个子视图，全部一次性创建）
---@return Widget
function BottomModeView:Build()
    self.movementRoot_ = self.movementView_:Build()
    self.menuRoot_ = self.menuView_:Build()
    -- 初始处于 MOVEMENT 模式：隐藏功能入口，避免两个模式同时可见/响应
    self.menuRoot_:SetVisible(false)

    self.movementFrame_ = self:MakeFrame(
        "movementModeFrame", "HUD_0021_左下边框(遥感）.png",
        HudLayout.BOTTOM_MOVE_FRAME, 1.0)
    self.menuFrame_ = self:MakeFrame(
        "menuModeFrame", "HUD_0020_左下边框（物品）.png",
        HudLayout.BOTTOM_ITEM_FRAME, 0.42)

    -- 两张边框同时显示；只有各自自带的彩色页签负责模式切换。
    self.movementSwitch_ = self:MakeSwitch("movementFrameSwitch",
        { x = 68, y = 1151, w = 234, h = 72 }, function()
            if self.hudEnabled_ then
                self:SetMode(BottomModeView.MODE_MOVEMENT)
            end
        end)
    self.menuSwitch_ = self:MakeSwitch("itemFrameSwitch",
        { x = 706, y = 1147, w = 234, h = 75 }, function()
            if self.hudEnabled_ then
                self:SetMode(BottomModeView.MODE_MENU)
            end
        end)

    self.root_ = UI.Panel {
        id = "bottomMode",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "box-none",
        children = {
            self.movementFrame_,
            self.menuFrame_,
            self.movementRoot_,
            self.menuRoot_,
            self.movementSwitch_,
            self.menuSwitch_,
        },
    }
    return self.root_
end

---@param id string
---@param image string
---@param rect table
---@param opacity number
---@return Widget
function BottomModeView:MakeFrame(id, image, rect, opacity)
    local style = HudLayout.RectStyle(rect)
    style.id = id
    style.position = "absolute"
    style.backgroundImage = HUD_DIR .. image
    style.backgroundFit = "fill"
    style.opacity = opacity
    style.pointerEvents = "none"
    return UI.Panel(style)
end

---@param id string
---@param rect table
---@param onClick function
---@return Widget
function BottomModeView:MakeSwitch(id, rect, onClick)
    local style = HudLayout.RectStyle(rect)
    style.id = id
    style.text = ""
    style.position = "absolute"
    style.padding = 0
    style.paddingHorizontal = 0
    style.minWidth = 0
    style.minHeight = 0
    style.backgroundColor = { 0, 0, 0, 0 }
    style.hoverBackgroundColor = { 255, 255, 255, 18 }
    style.pressedBackgroundColor = { 0, 0, 0, 18 }
    style.borderWidth = 0
    style.boxShadow = false
    style.onClick = onClick
    return UI.Button(style)
end

-- ---------------------------------------------------------------------------
-- 模式切换
-- ---------------------------------------------------------------------------

---@return string "MOVEMENT" | "MENU"
function BottomModeView:GetMode()
    return self.mode_
end

--- 切换模式。切换过程保证只有一个模式可见/可响应。
---@param mode string
function BottomModeView:SetMode(mode)
    if mode ~= BottomModeView.MODE_MOVEMENT and mode ~= BottomModeView.MODE_MENU then
        return
    end
    if mode == self.mode_ then
        return
    end
    print("[BottomMode] 切换模式: " .. self.mode_ .. " → " .. mode)
    self.mode_ = mode

    -- 先禁用并释放摇杆（无论切到哪个模式，切换瞬间都先断开输入）
    self.movementView_:SetEnabled(false)

    if mode == BottomModeView.MODE_MOVEMENT then
        self.menuRoot_:SetVisible(false)
        self.movementRoot_:SetVisible(true)
        self.movementView_:SetEnabled(self.hudEnabled_)
    else
        self.movementRoot_:SetVisible(false)
        self.menuRoot_:SetVisible(true)
    end
    self:RefreshFrames()
end

function BottomModeView:RefreshFrames()
    local isMove = self.mode_ == BottomModeView.MODE_MOVEMENT
    if self.movementFrame_ then
        self.movementFrame_:SetOpacity(isMove and 1.0 or 0.42)
    end
    if self.menuFrame_ then
        self.menuFrame_:SetOpacity(isMove and 0.42 or 1.0)
    end
end

-- ---------------------------------------------------------------------------
-- HUD 级门控（由 HudView 转发）
-- ---------------------------------------------------------------------------

--- HUD 整体启用/禁用（EXPLORATION 激活 / 覆盖层压入时调用）
---@param enabled boolean
function BottomModeView:SetHudEnabled(enabled)
    self.hudEnabled_ = enabled
    self.movementView_:SetEnabled(enabled and self.mode_ == BottomModeView.MODE_MOVEMENT)
end

---@return boolean
function BottomModeView:IsHudEnabled()
    return self.hudEnabled_ == true
end

---@return Widget|nil 容器根（HudView 控制整体显示/隐藏用）
function BottomModeView:GetRoot()
    return self.root_
end

---@return MovementModeView
function BottomModeView:GetMovementView()
    return self.movementView_
end

---@return MenuModeView
function BottomModeView:GetMenuView()
    return self.menuView_
end

return BottomModeView
