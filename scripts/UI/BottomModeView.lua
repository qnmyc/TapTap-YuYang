-- ============================================================================
-- BottomModeView：左下角双状态容器（MOVEMENT 移动 / MENU 功能入口）
-- 职责：构建一次两个子视图（不重复创建），通过两个页签按钮切换模式，
--       切换时保证同一时刻只有一种模式响应输入。
-- 移动输入门控：
--   MOVEMENT 模式 → 摇杆可用，功能入口隐藏
--   MENU 模式 → 摇杆强制禁用并清零向量（键盘移动由 EXPLORATION 依据
--                HudView:GetBottomMode() 一并停用）
-- ============================================================================

local UI = require("urhox-libs/UI")
local MovementModeView = require("UI/MovementModeView")
local MenuModeView = require("UI/MenuModeView")

local BottomModeView = {}
BottomModeView.__index = BottomModeView
---@class BottomModeView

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
    self.movementTab_ = nil
    ---@type Widget|nil
    self.menuTab_ = nil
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

    local tabGroup = UI.Panel {
        id = "bottomModeTabs",
        position = "absolute",
        left = 0,
        right = 0,
        bottom = 30,
        flexDirection = "row",
        justifyContent = "center",
        gap = 0,
        pointerEvents = "box-none",
    }
    self.movementTab_ = self:MakeTab("移动", true)
    self.menuTab_ = self:MakeTab("功能", false)
    tabGroup:AddChild(self.movementTab_)
    tabGroup:AddChild(self.menuTab_)

    self.root_ = UI.Panel {
        id = "bottomMode",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "box-none",
        children = {
            tabGroup,
            self.movementRoot_,
            self.menuRoot_,
        },
    }
    return self.root_
end

---@param text string
---@param active boolean
---@return Widget
function BottomModeView:MakeTab(text, active)
    local tab = UI.Button {
        text = text,
        width = 96,
        height = 40,
        fontSize = 14,
        paddingHorizontal = 4,
        borderRadius = 0,
        borderWidth = 1,
        borderColor = { 255, 255, 255, 140 },
        backgroundColor = active and { 90, 120, 180, 220 } or { 30, 34, 48, 200 },
        hoverBackgroundColor = { 110, 140, 200, 240 },
        pressedBackgroundColor = { 70, 95, 150, 240 },
        boxShadow = false,
    }
    tab.props.onClick = function()
        if tab == self.movementTab_ then
            self:SetMode(BottomModeView.MODE_MOVEMENT)
        else
            self:SetMode(BottomModeView.MODE_MENU)
        end
    end
    return tab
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
        self:RefreshTab()
    else
        self.movementRoot_:SetVisible(false)
        self.menuRoot_:SetVisible(true)
        self:RefreshTab()
    end
end

function BottomModeView:RefreshTab()
    local isMove = self.mode_ == BottomModeView.MODE_MOVEMENT
    if self.movementTab_ then
        self.movementTab_:SetStyle({
            backgroundColor = isMove and { 90, 120, 180, 220 } or { 30, 34, 48, 200 },
        })
    end
    if self.menuTab_ then
        self.menuTab_:SetStyle({
            backgroundColor = isMove and { 30, 34, 48, 200 } or { 90, 120, 180, 220 },
        })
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
