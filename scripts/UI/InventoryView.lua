-- ============================================================================
-- InventoryView：背包界面（IN_GAME 上方的覆盖界面）
-- 职责：显示 32 格背包（通用纵向滚动列表）、点选物品显示详情。
-- 数据边界：只读 InventoryModel + 经模型修改；界面不直接改存档数据。
--           选中项 / 详情开关 / 滚动位置都是 UI 临时状态，不进存档。
-- 纯功能框架：占位图标（纯色块）+ 测试文本，不接任何 UI 素材（用户指示）。
-- 规格（用户明确，v0.19.2）：背包总量 32 格不变；框内一次可视 16 格，按
-- 4×4 网格排列，超出部分纵向滑动（触屏/鼠标拖拽）；头部含返回按钮
-- （返回上一级，等同关闭覆盖层）。
-- ============================================================================

local UI = require("urhox-libs/UI")
local ScrollListView = require("UI/ScrollListView")
local InventoryModel = require("Core/InventoryModel")

local InventoryView = {}
InventoryView.__index = InventoryView
---@class InventoryView

-- 占位配色（正式美术接入时替换）
local COLORS = {
    dim = { 0, 0, 0, 150 },
    card = { 30, 33, 44, 245 },
    cardBorder = { 90, 96, 116, 255 },
    title = { 235, 238, 245, 255 },
    sub = { 185, 190, 205, 220 },
    cellBg = { 44, 48, 62, 255 },
    cellEmpty = { 36, 39, 50, 180 },
    cellSelected = { 214, 178, 94, 255 },
    detailBg = { 24, 26, 36, 245 },
}

-- 占位图标色（按物品 icon 标识映射）
local ICON_COLORS = {
    talisman = { 214, 178, 94, 255 },
    note = { 120, 160, 220, 255 },
    medicine = { 120, 200, 140, 255 },
    stone = { 150, 150, 165, 255 },
    fragment = { 170, 120, 190, 255 },
    card = { 220, 200, 150, 255 },
}
local ICON_DEFAULT = { 150, 150, 160, 255 }

-- 网格布局：总量 32 格（模型 CAPACITY）不变；框内一次可视 4×4=16 格
-- （用户规格 v0.19.2），超出部分纵向滑动。行高/行距/列距固定，列表区
-- 高度 = 4 行，改可视行数只改 VISIBLE_ROWS。
local COLS = 4
local CELL_HEIGHT = 118
local ROW_GAP = 8
local COL_GAP = 8
local VISIBLE_ROWS = 4
local LIST_HEIGHT = VISIBLE_ROWS * CELL_HEIGHT + (VISIBLE_ROWS - 1) * ROW_GAP
local CARD_WIDTH = 760
local CARD_PADDING = 18
local LIST_WIDTH = CARD_WIDTH - CARD_PADDING * 2

---@param host table InventoryState
---@param model InventoryModel
---@return InventoryView
function InventoryView.New(host, model)
    local self = setmetatable({}, InventoryView)
    self.host = host
    self.app = host.app
    self.model_ = model
    ---@type Widget|nil
    self.root_ = nil
    ---@type ScrollListView|nil
    self.list_ = nil
    ---@type Widget|nil
    self.capacityLabel_ = nil
    ---@type Widget|nil
    self.detailLayer_ = nil
    ---@type Widget|nil
    self.detailName_ = nil
    ---@type Widget|nil
    self.detailDesc_ = nil
    ---@type Widget|nil
    self.detailCount_ = nil
    ---@type any[] 列表数据（长度 = CAPACITY，空格为 nil）
    self.items_ = {}
    self.selectedIndex_ = nil
    self.frame_ = 0
    self.lastCloseFrame_ = -100
    self.modelListener_ = nil
    return self
end

-- ---------------------------------------------------------------------------
-- 构建
-- ---------------------------------------------------------------------------

---@return Widget
function InventoryView:Build()
    -- 模型变化 → 刷新列表（模型是唯一数据修改入口）
    self.modelListener_ = function()
        self:RefreshList()
    end
    self.model_:AddChangeListener(self.modelListener_)

    self.capacityLabel_ = UI.Label {
        id = "invCapacity",
        text = "",
        fontSize = 14,
        fontColor = COLORS.sub,
        pointerEvents = "none",
    }

    local header = UI.Panel {
        flexDirection = "row",
        alignItems = "center",
        width = "100%",
        height = 44,
        gap = 12,
        pointerEvents = "box-none",
        children = {
            UI.Label {
                text = "背包",
                fontSize = 22,
                fontWeight = "bold",
                fontColor = COLORS.title,
                pointerEvents = "none",
            },
            UI.Panel { flexGrow = 1, pointerEvents = "none" },
            self.capacityLabel_,
            -- 返回按钮：返回上一级（关闭覆盖层，PopState 回来源状态）
            UI.Button {
                id = "invBack",
                text = "返回",
                width = 96,
                height = 40,
                fontSize = 15,
                onClick = function()
                    self:RequestClose()
                end,
            },
        },
    }

    -- 滚动列表容器：固定 16 行可视高度（不随卡片高度伸缩）
    local listWrap = UI.Panel {
        id = "invListWrap",
        width = "100%",
        height = LIST_HEIGHT,
        flexShrink = 0,
        position = "relative",
        pointerEvents = "box-none",
    }

    -- 4×4 网格：cols=4，行高 CELL_HEIGHT，可视区固定 LIST_HEIGHT（4 行）。
    -- parent=listWrap：真实端输入命中用父控件绝对布局回退（修复拖不动）。
    self.list_ = ScrollListView.New({
        cols = COLS,
        colGap = COL_GAP,
        itemHeight = CELL_HEIGHT,
        itemGap = ROW_GAP,
        left = 0,
        top = 0,
        width = LIST_WIDTH,
        height = LIST_HEIGHT,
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

    self.detailLayer_ = self:BuildDetailLayer()

    -- 卡片高度随内容（头 44 + 列表 16 行 + 内边距），不再按屏幕 84% 拉伸；
    -- 详情层 absolute 叠在卡片底部
    local card = UI.Panel {
        id = "inventoryCard",
        width = CARD_WIDTH,
        padding = CARD_PADDING,
        gap = 10,
        flexDirection = "column",
        backgroundColor = COLORS.card,
        borderRadius = 12,
        borderWidth = 2,
        borderColor = COLORS.cardBorder,
        pointerEvents = "auto",
        children = {
            header,
            listWrap,
            self.detailLayer_,
        },
    }

    self.root_ = UI.Panel {
        id = "inventoryRoot",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        backgroundColor = COLORS.dim,
        justifyContent = "center",
        alignItems = "center",
        pointerEvents = "auto",
        children = { card },
    }

    self:RefreshList()
    print("[InventoryView] 构建完成（占用 " .. self.model_:GetUsedSlots()
        .. "/" .. self.model_:GetCapacity() .. "）")
    return self.root_
end

--- 格子模板（一个模板 + 一份绑定逻辑；滚动列表按需复用）。
--- 4×4 网格式卡片：占位色块图标 + 名称 + 数量纵排（宽由行容器等分）。
---@return table cell
function InventoryView:BuildCell()
    local icon = UI.Panel {
        width = 44,
        height = 44,
        backgroundColor = ICON_DEFAULT,
        borderRadius = 6,
        pointerEvents = "none",
    }
    local nameLabel = UI.Label {
        text = "",
        fontSize = 13,
        fontWeight = "bold",
        fontColor = COLORS.title,
        textAlign = "center",
        pointerEvents = "none",
    }
    local countLabel = UI.Label {
        text = "",
        fontSize = 12,
        fontWeight = "bold",
        fontColor = COLORS.sub,
        pointerEvents = "none",
    }
    local root = UI.Panel {
        position = "relative",
        flexDirection = "column",
        justifyContent = "center",
        alignItems = "center",
        gap = 4,
        padding = 6,
        backgroundColor = COLORS.cellBg,
        borderRadius = 8,
        borderWidth = 2,
        borderColor = { 0, 0, 0, 0 },
        pointerEvents = "box-none",
        children = { icon, nameLabel, countLabel },
    }
    return { root = root, icon = icon, name = nameLabel, count = countLabel }
end

---@param cell table
---@param index number
---@param data table|nil nil 或 data.empty = 空格
function InventoryView:BindCell(cell, index, data)
    if not data or data.empty then
        cell.root:SetStyle({ backgroundColor = COLORS.cellEmpty, borderColor = { 0, 0, 0, 0 } })
        cell.icon:SetStyle({ backgroundColor = { 60, 64, 78, 120 } })
        cell.name:SetText(string.format("空格 %02d", index))
        cell.name:SetStyle({ fontColor = { 120, 124, 138, 160 } })
        cell.count:SetText("")
        return
    end
    local def = InventoryModel.GetDefinition(data.item_id)
    local selected = self.selectedIndex_ == index
    cell.root:SetStyle({
        backgroundColor = COLORS.cellBg,
        borderColor = selected and COLORS.cellSelected or { 0, 0, 0, 0 },
    })
    local iconColor = ICON_DEFAULT
    if def and ICON_COLORS[def.icon] then
        iconColor = ICON_COLORS[def.icon]
    end
    cell.icon:SetStyle({ backgroundColor = iconColor })
    cell.name:SetText(def and def.name or tostring(data.item_id))
    cell.name:SetStyle({ fontColor = COLORS.title })
    cell.count:SetText("×" .. tostring(data.quantity))
end

---@return Widget
function InventoryView:BuildDetailLayer()
    self.detailName_ = UI.Label {
        id = "invDetailName",
        text = "",
        fontSize = 18,
        fontWeight = "bold",
        fontColor = COLORS.title,
        pointerEvents = "none",
    }
    self.detailDesc_ = UI.Label {
        id = "invDetailDesc",
        text = "",
        fontSize = 13,
        fontColor = COLORS.sub,
        pointerEvents = "none",
        marginTop = 4,
    }
    self.detailCount_ = UI.Label {
        id = "invDetailCount",
        text = "",
        fontSize = 14,
        fontColor = COLORS.title,
        pointerEvents = "none",
        marginTop = 4,
    }
    return UI.Panel {
        id = "invDetail",
        position = "absolute",
        left = 18,
        right = 18,
        bottom = 18,
        padding = 14,
        flexDirection = "column",
        alignItems = "flex-start",
        backgroundColor = COLORS.detailBg,
        borderRadius = 10,
        borderWidth = 2,
        borderColor = COLORS.cellSelected,
        visible = false,
        pointerEvents = "auto",
        children = {
            self.detailName_,
            self.detailDesc_,
            self.detailCount_,
            UI.Button {
                id = "invDetailClose",
                text = "关闭详情",
                width = 120,
                height = 36,
                fontSize = 13,
                marginTop = 8,
                onClick = function()
                    self:CloseDetail()
                end,
            },
        },
    }
end

-- ---------------------------------------------------------------------------
-- 数据刷新
-- ---------------------------------------------------------------------------

--- 从模型重建列表数据（32 格：占用堆叠 + 空格占位）并刷新容量标签。
--- 空格用显式 { empty = true } 占位（不能用 nil：Lua 数组遇 nil 洞会截断 #）。
function InventoryView:RefreshList()
    local stacks = self.model_:GetStacks()
    local items = {}
    for i = 1, InventoryModel.CAPACITY do
        items[i] = stacks[i] or { empty = true }
    end
    self.items_ = items
    -- 选中项被模型变更移除时清空选择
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

-- ---------------------------------------------------------------------------
-- 交互
-- ---------------------------------------------------------------------------

---@param index number 1-based 格子下标
function InventoryView:OnItemTap(index)
    local data = self.items_[index]
    if not data or data.empty then
        return -- 点击空格不执行操作
    end
    self:OpenDetail(index)
end

--- 打开物品详情（选中格子 + 显示名称/说明/数量）
---@param index number
function InventoryView:OpenDetail(index)
    local data = self.items_[index]
    if not data or data.empty then
        return
    end
    self.selectedIndex_ = index
    local def = InventoryModel.GetDefinition(data.item_id)
    if self.detailName_ then
        self.detailName_:SetText(def and def.name or tostring(data.item_id))
    end
    if self.detailDesc_ then
        self.detailDesc_:SetText(def and def.description or "")
    end
    if self.detailCount_ then
        local maxStack = def and def.max_stack or 1
        self.detailCount_:SetText(string.format("数量：%d / 单格上限 %d",
            data.quantity, maxStack))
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

--- 关闭背包（带同帧/短间隔防抖：引擎 widget hit-test 与状态手动命中
--- 两条路径可能对同一按钮先后触发）
function InventoryView:RequestClose()
    if self.frame_ - self.lastCloseFrame_ < 15 then
        return
    end
    self.lastCloseFrame_ = self.frame_
    print("[InventoryView] 关闭背包")
    self.app:GetStates():PopState()
end

-- ---------------------------------------------------------------------------
-- 生命周期
-- ---------------------------------------------------------------------------

--- 覆盖层被压住（其他覆盖层压入）：取消触摸捕获
function InventoryView:SetInputEnabled(enabled)
    if self.list_ then
        self.list_:SetEnabled(enabled)
    end
end

---@param dt number
function InventoryView:Update(dt)
    self.frame_ = self.frame_ + 1
    if self.list_ then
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
    self.capacityLabel_ = nil
    self.items_ = {}
    self.selectedIndex_ = nil
end

return InventoryView
