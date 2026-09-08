-- ============================================================================
-- InventoryView：正式背包界面（IN_GAME 上方的覆盖界面）
-- 视觉：使用 Inventory 美术分层；逻辑仍由 InventoryModel 驱动。
-- 规格：32 格、4×4 可视、纵向滚动、点选物品显示右侧详情。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Art = require("UI/ArchiveBookArt")
local ScrollListView = require("UI/ScrollListView")
local InventoryModel = require("Core/InventoryModel")

---@class InventoryView
local InventoryView = {}
InventoryView.__index = InventoryView

-- assets/ 是资源根，运行时从 image/ 开始引用。
local ASSET_DIR = "image/Assets/Inventory/"
local ASSET = {
    close = ASSET_DIR .. "背包_0001_退出.png",
    detailFrame = ASSET_DIR .. "背包_0002_展示栏.png",
    detailBack = ASSET_DIR .. "背包_0003_展示栏背景.png",
    slot = ASSET_DIR .. "背包_0004_背包栏实例.png",
    board = ASSET_DIR .. "背包_0006_背景.png",
    red = ASSET_DIR .. "背包_0007_背景.png",
    white = ASSET_DIR .. "背包_0008_背景.png",
}

local COLORS = {
    ink = { 28, 31, 43, 255 },
    pale = { 228, 230, 236, 255 },
    empty = { 41, 91, 91, 120 },
    selected = { 239, 202, 116, 255 },
    detailText = { 239, 237, 229, 255 },
    detailSub = { 215, 215, 222, 255 },
}

local ICON_TEXT = {
    talisman = "符",
    note = "札",
    medicine = "药",
    stone = "石",
    fragment = "碎",
    card = "卡",
}

-- 参考图比例：4 行可视，每格 118 高，横向间距 28、纵向间距 34。
local COLS = 4
local CELL_HEIGHT = 118
local ROW_GAP = 34
local COL_GAP = 28
local VISIBLE_ROWS = 4
local LIST_HEIGHT = VISIBLE_ROWS * CELL_HEIGHT + (VISIBLE_ROWS - 1) * ROW_GAP
local LIST_WIDTH = 632

---@param host table InventoryState
---@param model InventoryModel
---@return InventoryView
function InventoryView.New(host, model)
    local self = setmetatable({}, InventoryView)
    self:init(host, model)
    return self
end

function InventoryView:init(host, model)
    self.host = host
    self.app = host.app
    self.model_ = model
    ---@type Widget|nil
    self.root_ = nil
    ---@type any
    self.list_ = nil
    ---@type Label|nil
    self.capacityLabel_ = nil
    ---@type Widget|nil
    self.detailLayer_ = nil
    ---@type Label|nil
    self.detailName_ = nil
    ---@type Label|nil
    self.detailDesc_ = nil
    ---@type Label|nil
    self.detailCount_ = nil
    ---@type Label|nil
    self.detailIcon_ = nil
    ---@type any[]
    self.items_ = {}
    self.selectedIndex_ = nil
    self.frame_ = 0
    self.lastCloseFrame_ = -100
    self.modelListener_ = nil
    return self
end

---@param imagePath string
---@return Widget
local function FullscreenArt(imagePath)
    return UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundImage = imagePath,
        backgroundFit = "fill",
        pointerEvents = "none",
    }
end

---@return Widget
function InventoryView:Build()
    self.modelListener_ = function()
        self:RefreshList()
    end
    self.model_:AddChangeListener(self.modelListener_)

    self.capacityLabel_ = UI.Label {
        id = "invCapacity",
        text = "",
        fontSize = 15,
        fontWeight = "bold",
        fontColor = COLORS.pale,
        textStroke = { width = 3, color = COLORS.ink },
        pointerEvents = "none",
    }

    local listWrap = UI.Panel {
        id = "invListWrap",
        width = "100%",
        height = "100%",
        flexShrink = 0,
        position = "relative",
        overflow = "hidden",
        pointerEvents = "box-none",
    }

    self.list_ = ScrollListView.New({
        cols = COLS,
        colGap = COL_GAP,
        itemHeight = CELL_HEIGHT,
        itemGap = ROW_GAP,
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        parent = listWrap,
        emptyText = "背包是空的",
        buildCell = function()
            return self:BuildCell()
        end,
        bindCell = function(cell, index, data)
            self:BindCell(cell, index, data)
        end,
        onItemTap = function(index)
            self:OnItemTap(index)
        end,
    })
    listWrap:AddChild(self.list_:Build())

    local detailPanel = self:BuildDetailPanel()
    Art.Place(listWrap,383,242,1872,1727)
    self.listWrap_ = listWrap
    Art.Place(detailPanel,2408,203,1041,1821)

    local closeLayer = UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "box-none",
        children = {
            UI.Button {
                id = "invBack",
                text = "",
                position = "absolute",
                right = "1.2%",
                top = "2.0%",
                width = "7.1%",
                height = "12.4%",
                aspectRatio = 273 / 268,
                minWidth = 0,
                minHeight = 0,
                padding = 0,
                paddingHorizontal = 0,
                backgroundImage = ASSET.close,
                backgroundFit = "contain",
                backgroundColor = { 0, 0, 0, 0 },
                hoverBackgroundColor = { 255, 255, 255, 24 },
                pressedBackgroundColor = { 0, 0, 0, 28 },
                borderWidth = 0,
                borderRadius = 0,
                boxShadow = false,
                onClick = function()
                    self:RequestClose()
                end,
            },
        },
    }

    self.root_ = UI.Panel {
        id = "inventoryRoot",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        overflow = "hidden",
        pointerEvents = "auto",
        children = {
            FullscreenArt(ASSET.red),
            Art.Art("inventoryBoard",ASSET.board,103,65,3658,2045),
            listWrap,
            detailPanel,
            closeLayer,
        },
    }

    self:RefreshList()
    print("[InventoryView] 正式美术界面构建完成（占用 " .. self.model_:GetUsedSlots()
        .. "/" .. self.model_:GetCapacity() .. "）")
    return self.root_
end

---@return table cell
function InventoryView:BuildCell()
    local icon = UI.Label {
        text = "",
        fontSize = 30,
        fontWeight = "bold",
        fontColor = COLORS.pale,
        textStroke = { width = 3, color = COLORS.ink },
        textAlign = "center",
        pointerEvents = "none",
    }
    local nameLabel = UI.Label {
        text = "",
        fontSize = 13,
        fontWeight = "bold",
        fontColor = COLORS.pale,
        textAlign = "center",
        maxLines = 1,
        pointerEvents = "none",
    }
    local countLabel = UI.Label {
        text = "",
        position = "absolute",
        right = 9,
        bottom = 7,
        fontSize = 12,
        fontWeight = "bold",
        fontColor = COLORS.pale,
        textStroke = { width = 2, color = COLORS.ink },
        pointerEvents = "none",
    }
    local root = UI.Panel {
        position = "relative",
        justifyContent = "center",
        alignItems = "center",
        padding = 8,
        backgroundImage = ASSET.slot,
        backgroundFit = "fill",
        borderWidth = 0,
        borderRadius = 5,
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                flexDirection = "column",
                justifyContent = "center",
                alignItems = "center",
                gap = 2,
                pointerEvents = "none",
                children = { icon, nameLabel },
            },
            countLabel,
        },
    }
    return { root = root, icon = icon, name = nameLabel, count = countLabel }
end

---@param cell table
---@param index number
---@param data table|nil
function InventoryView:BindCell(cell, index, data)
    if not data or data.empty then
        cell.root:SetStyle({ opacity = 1, borderWidth = 0, borderColor = { 0, 0, 0, 0 } })
        cell.icon:SetText("")
        cell.icon:SetBackgroundImage("")
        cell.name:SetText("")
        cell.name:SetStyle({ fontColor = COLORS.empty })
        cell.count:SetText("")
        return
    end

    local def = InventoryModel.GetDefinition(data.item_id)
    local selected = self.selectedIndex_ == index
    cell.root:SetStyle({
        opacity = 1,
        borderWidth = selected and 3 or 0,
        borderColor = selected and COLORS.selected or { 0, 0, 0, 0 },
    })
    cell.icon:SetText(def and def.image and "" or ((def and ICON_TEXT[def.icon]) or "物"))
    cell.icon:SetBackgroundImage(def and def.image or "")
    cell.icon:SetStyle({ width = 64, height = 44, backgroundFit = "contain" })
    cell.name:SetText(def and def.name or tostring(data.item_id))
    cell.name:SetStyle({ fontColor = COLORS.pale })
    cell.count:SetText("×" .. tostring(data.quantity))
end

---@return Widget
function InventoryView:BuildDetailPanel()
    self.detailIcon_ = UI.Label {
        text = "",
        fontSize = 76,
        fontWeight = "bold",
        fontColor = COLORS.ink,
        textAlign = "center",
        pointerEvents = "none",
    }
    self.detailName_ = UI.Label {
        id = "invDetailName",
        text = "",
        fontSize = 23,
        fontWeight = "bold",
        fontColor = COLORS.detailText,
        textAlign = "center",
        maxLines = 2,
        pointerEvents = "none",
    }
    self.detailDesc_ = UI.Label {
        id = "invDetailDesc",
        text = "",
        fontSize = 14,
        lineHeight = 1.45,
        fontColor = COLORS.detailSub,
        textAlign = "left",
        whiteSpace = "normal",
        wordBreak = "break-word",
        maxLines = 10,
        pointerEvents = "none",
    }
    self.detailCount_ = UI.Label {
        id = "invDetailCount",
        text = "",
        fontSize = 14,
        fontWeight = "bold",
        fontColor = COLORS.detailText,
        pointerEvents = "none",
    }

    self.detailLayer_ = UI.Panel {
        id = "invDetail",
        position = "absolute",
        left = "8.5%", right = "8.5%", top = "7%", bottom = "7%",
        flexDirection = "column",
        alignItems = "center",
        visible = false,
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%",
                height = "40%",
                justifyContent = "center",
                alignItems = "center",
                pointerEvents = "none",
                children = { self.detailIcon_ },
            },
            UI.Panel {
                width = "100%",
                flexGrow = 1,
                padding = 14,
                flexDirection = "column",
                alignItems = "stretch",
                gap = 10,
                pointerEvents = "box-none",
                children = {
                    self.detailName_,
                    self.detailDesc_,
                    UI.Panel { flexGrow = 1, pointerEvents = "none" },
                    UI.Panel {
                        width = "100%",
                        flexDirection = "row",
                        alignItems = "center",
                        pointerEvents = "box-none",
                        children = {
                            self.detailCount_,
                            UI.Panel { flexGrow = 1, pointerEvents = "none" },
                            UI.Button {
                                id = "invDetailClose",
                                text = "收起",
                                width = 74,
                                height = 32,
                                fontSize = 13,
                                backgroundColor = { 46, 49, 63, 230 },
                                hoverBackgroundColor = { 66, 70, 86, 245 },
                                pressedBackgroundColor = { 31, 34, 46, 255 },
                                borderWidth = 1,
                                borderColor = { 105, 109, 125, 255 },
                                onClick = function()
                                    self:CloseDetail()
                                end,
                            },
                        },
                    },
                },
            },
        },
    }

    return UI.Panel {
        id = "inventoryDetailPanel",
        width = 350,
        height = 610,
        position = "relative",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.detailBack,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Panel {
                position = "absolute",
                left = "4.0%", top = "2.4%", width = "91.8%", height = "95.8%",
                backgroundImage = ASSET.detailFrame,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            self.detailLayer_,
        },
    }
end

function InventoryView:RefreshList()
    local stacks = self.model_:GetStacks()
    local items = {}
    for i = 1, InventoryModel.CAPACITY do
        items[i] = stacks[i] or { empty = true }
    end
    self.items_ = items
    if self.selectedIndex_ and self.selectedIndex_ > self.model_:GetUsedSlots() then
        self:CloseDetail()
    end
    if self.capacityLabel_ then
        self.capacityLabel_:SetText(string.format("占用 %d/%d",
            self.model_:GetUsedSlots(), self.model_:GetCapacity()))
    end
    if self.list_ then
        self.list_:SetItems(items)
    end
end

---@param index number
function InventoryView:OnItemTap(index)
    local data = self.items_[index]
    if not data or data.empty then
        return
    end
    self:OpenDetail(index)
end

---@param index number
function InventoryView:OpenDetail(index)
    local data = self.items_[index]
    if not data or data.empty then
        return
    end
    self.selectedIndex_ = index
    local def = InventoryModel.GetDefinition(data.item_id)
    if self.detailIcon_ then
        self.detailIcon_:SetText(def and def.image and "" or ((def and ICON_TEXT[def.icon]) or "物"))
        self.detailIcon_:SetBackgroundImage(def and def.image or "")
        self.detailIcon_:SetStyle({ width = "100%", height = "100%", backgroundFit = "contain" })
    end
    if self.detailName_ then
        self.detailName_:SetText(def and def.name or tostring(data.item_id))
    end
    if self.detailDesc_ then
        local desc = def and def.description or ""
        self.detailDesc_:SetText(desc ~= "" and desc or "这件物品暂时没有更多说明。")
    end
    if self.detailCount_ then
        local maxStack = def and def.max_stack or 1
        self.detailCount_:SetText(string.format("数量 %d / %d", data.quantity, maxStack))
    end
    if self.detailLayer_ then
        self.detailLayer_:SetVisible(true)
    end
    if self.list_ then
        self.list_:Refresh()
    end
    print("[InventoryView] 打开详情: " .. tostring(data.item_id) .. " ×" .. tostring(data.quantity))
end

function InventoryView:CloseDetail()
    self.selectedIndex_ = nil
    if self.detailLayer_ then
        self.detailLayer_:SetVisible(false)
    end
    if self.list_ then
        self.list_:Refresh()
    end
end

---@return boolean
function InventoryView:IsDetailOpen()
    return self.detailLayer_ ~= nil and self.detailLayer_:IsVisible()
end

function InventoryView:RequestClose()
    if self.frame_ - self.lastCloseFrame_ < 15 then
        return
    end
    self.lastCloseFrame_ = self.frame_
    print("[InventoryView] 关闭背包")
    self.app:GetStates():PopState()
end

function InventoryView:SetInputEnabled(enabled)
    if self.list_ then
        self.list_:SetEnabled(enabled)
    end
end

---@param dt number
function InventoryView:Update(dt)
    self.frame_ = self.frame_ + 1
    if self.list_ and self.listWrap_ then
        local rect = self.listWrap_:GetAbsoluteLayout()
        if rect.w > 0 and rect.h > 0 and (rect.w ~= self.listWidth_ or rect.h ~= self.listHeight_) then
            self.listWidth_,self.listHeight_=rect.w,rect.h
            self.list_:SetGridMetrics(rect.h*353/1727,rect.h*105/1727,rect.w*80/1872)
        end
        self.list_:UpdateLayout()
    end
end

function InventoryView:Destroy()
    if self.list_ then
        self.list_:Destroy()
        self.list_ = nil
    end
    if self.modelListener_ and self.model_ then
        self.model_:RemoveChangeListener(self.modelListener_)
        self.modelListener_ = nil
    end
    self.root_ = nil
    self.detailLayer_ = nil
    self.detailIcon_ = nil
    self.capacityLabel_ = nil
    self.items_ = {}
    self.selectedIndex_ = nil
end

return InventoryView
