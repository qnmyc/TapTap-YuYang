-- ============================================================================
-- MenuModeView：功能入口（MENU 模式下显示）
-- 三个功能入口：背包 / 线索推理 / 世界观均打开真实覆盖层。
-- 职责：只负责显示按钮并把点击意图交给 HudView 回调，
--       由 HudView / EXPLORATION 决定打开对应覆盖层。
-- ============================================================================

local UI = require("urhox-libs/UI")
local HudLayout = require("UI/HudLayout")

---@class MenuModeView
---@field onOpenInventory fun()|nil
---@field onOpenReasoning fun()|nil
---@field onOpenLore fun()|nil
local MenuModeView = {}
MenuModeView.__index = MenuModeView

local HUD_DIR = "image/Assets/HUD/"

---@param id string
---@param image string
---@param rect table
---@param onClick function
---@return Widget
local function AssetButton(id, image, rect, onClick)
    local style = HudLayout.RectStyle(rect)
    style.id = id
    style.text = ""
    style.position = "absolute"
    style.padding = 0
    style.paddingHorizontal = 0
    style.minWidth = 0
    style.minHeight = 0
    if image ~= "" then
        style.backgroundImage = HUD_DIR .. image
        style.backgroundFit = "fill"
    end
    style.backgroundColor = { 0, 0, 0, 0 }
    style.hoverBackgroundColor = { 255, 255, 255, 22 }
    style.pressedBackgroundColor = { 0, 0, 0, 24 }
    style.borderWidth = 0
    style.borderRadius = 0
    style.boxShadow = false
    style.onClick = onClick
    return UI.Button(style)
end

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
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "box-none",
        children = {
            AssetButton("menuInventory", "HUD_0019_背包.png", HudLayout.INVENTORY_ENTRY, function()
                if self.onOpenInventory then self.onOpenInventory() end
            end),
            AssetButton("menuReasoning", "HUD_0017_线索推理.png", HudLayout.REASONING_ENTRY, function()
                if self.onOpenReasoning then self.onOpenReasoning() end
            end),
            AssetButton("menuLore", "HUD_0016_世界知识（档案）.png", HudLayout.LORE_ENTRY, function()
                if self.onOpenLore then self.onOpenLore() end
            end),
        },
    }
    return self.root_
end

return MenuModeView
