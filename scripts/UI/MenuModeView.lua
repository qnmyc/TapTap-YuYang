-- ============================================================================
-- MenuModeView：功能入口（MENU 模式下显示）
-- 三个功能入口：背包 / 线索推理已实现，世界观暂为占位。
-- 职责：只负责显示按钮并把点击意图交给 HudView 回调，
--       由 HudView / EXPLORATION 决定打开对应覆盖层。
-- ============================================================================

local UI = require("urhox-libs/UI")

local MenuModeView = {}
MenuModeView.__index = MenuModeView
---@class MenuModeView

---@return MenuModeView
function MenuModeView.New()
    local self = setmetatable({}, MenuModeView)
    ---@type Widget|nil
    self.root_ = nil
    ---@type function|nil
    self.onOpenInventory = nil
    ---@type function|nil
    self.onOpenReasoning = nil
    ---@type function|nil
    self.onOpenLore = nil
    return self
end

--- 构建三个功能入口按钮（横排，底部中央偏左避开摇杆区域）
---@return Widget
function MenuModeView:Build()
    self.root_ = UI.Panel {
        id = "menuModeEntries",
        position = "absolute",
        left = 320,
        bottom = 34,
        flexDirection = "row",
        gap = 14,
        pointerEvents = "box-none",
        children = {
            self:MakeEntry("背包", function()
                if self.onOpenInventory then self.onOpenInventory() end
            end),
            self:MakeEntry("线索推理", function()
                if self.onOpenReasoning then self.onOpenReasoning() end
            end),
            self:MakeEntry("世界观", function()
                if self.onOpenLore then self.onOpenLore() end
            end),
        },
    }
    return self.root_
end

---@param text string
---@param onClick function
---@return Widget
function MenuModeView:MakeEntry(text, onClick)
    return UI.Button {
        text = text,
        width = 116,
        height = 48,
        fontSize = 15,
        paddingHorizontal = 8,
        borderRadius = 8,
        onClick = onClick,
    }
end

return MenuModeView
