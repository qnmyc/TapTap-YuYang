-- ============================================================================
-- SaveLoadView：存读档正式界面（SAVE / LOAD 共用同一套视觉与槽位）
-- 职责：只负责显示、输入，并把保存/读取交给现有 SaveSystem / GameApp。
-- 不管理存档数据，不替代 SaveSystem。
--
-- v0.18：人工槽位 16 → 32。原 4×4 白格公告板布局改为通用纵向滚动列表
-- （ScrollListView，与背包共用）：单列卡片、上下滑动、内容裁切、
-- 一个槽位模板 + 一份绑定逻辑，不复制 32 份图片和逻辑。
--
-- 纯美术层：0001 的 16 个夹子以图集帧放入槽位；0008 / 0009 / 0010 保留。
-- 已接线：0006 槽位实例（滚动列表格子背景）；0005 全屏返回；
--         0002 取消 / 0003 确定；0003 是否确认（槽位操作确认条）。
-- 待指示：0004。
-- ============================================================================

local UI = require("urhox-libs/UI")
local ScrollListView = require("UI/ScrollListView")
local Display = require("Core/Display")

local SaveLoadView = {}
SaveLoadView.__index = SaveLoadView

SaveLoadView.MODE_SAVE = "SAVE"
SaveLoadView.MODE_LOAD = "LOAD"

-- 资源路径：assets/ 是资源根，从下一级开始引用
local ASSET = {
    clipAtlas = "image/Assets/SavenLaod/存读档夹子图集.json",
    cancelBack = "image/Assets/SavenLaod/存读档(2)_0002_取消返回.png",
    confirmBack = "image/Assets/SavenLaod/存读档(2)_0003_确定返回.png",
    confirmPrompt = "image/Assets/SavenLaod/存读档(2)_0003_是否确认存档.png",
    back = "image/Assets/SavenLaod/存读档(2)_0005_返回.png",
    slotCard = "image/Assets/SavenLaod/存读档_0006_存读档实例.png",
    board = "image/Assets/SavenLaod/存读档_0008_存读档背景.png",
    paper = "image/Assets/SavenLaod/存读档_0009_背景.png",
    white = "image/Assets/SavenLaod/存读档_0010_背景.png",
}

-- 全屏图不透明区域（alpha>16 bbox，相对 3840x2160）
local BACK_HOTSPOT = {
    left = 83.02,
    top = 69.91,
    width = 8.96,
    height = 12.41,
}
local CANCEL_BACK_HOTSPOT = {
    left = 67.66,
    top = 87.08,
    width = 10.94,
    height = 7.73,
}
local CONFIRM_BACK_HOTSPOT = {
    left = 80.13,
    top = 87.08,
    width = 10.94,
    height = 7.73,
}
local CONFIRM_PROMPT_BOX = {
    left = 7.40,
    top = 87.22,
    width = 54.90,
    height = 7.78,
}

-- 0008 白板格相对整图比例（4 行 × 4 列，不含左右装饰区；由白像素实测）
local SLOT_GRID = {
    left = 0.1819,
    top = 0.1124,
    colW = 0.1417,
    rowH = 0.1352,
    gapX = 0.0232,
    gapY = 0.0567,
    cols = 4,
    rows = 4,
}

-- 滚动列表可视区域：覆盖原 4×4 白格区（相对 0008 的比例）
local LIST_RECT = {
    left = SLOT_GRID.left,
    -- 从第一排夹子顶部开始裁切，让夹子、白框、灰色内容区都处于同一个
    -- 滚动视口。原先从白框顶部开始，夹子只能留在固定背景层。
    top = 0.055,
    width = SLOT_GRID.cols * SLOT_GRID.colW + (SLOT_GRID.cols - 1) * SLOT_GRID.gapX,
    height = SLOT_GRID.rows * (SLOT_GRID.rowH + SLOT_GRID.gapY),
}

-- 槽位网格布局（v0.19.2：与背包同一处理方式）：32 槽总量不变，框内一次
-- 可视 4×4=16 槽。行容器与 0008 白板格逐行对齐：行高/行间距按 0008 原图
-- 比例 × 板在屏幕上的实际高度（板高度撑满安全画面）换算为基准像素，
-- 0006 卡片（占满行高、背景 contain 保持原比例）垂直居中落入白格不溢出。
--- 网格几何：行高/行间距/列间隙/内容宽 按 0008 原图比例 × 板在屏幕上的
--- 实际尺寸（板高=安全画面高，板宽=板高×3584/2102）换算为基准像素。
local function GridMetrics()
    local safe = Display.GetSafeRect()
    local h = safe.h
    local boardW = h * 3584 / 2102
    return {
        rowH = math.floor(h * (SLOT_GRID.rowH + SLOT_GRID.gapY)), -- 夹子留白 + 白格
        rowGap = 0,
        paperTop = math.floor(h * SLOT_GRID.gapY),        -- 单元内白格起点
        paperH = math.floor(h * SLOT_GRID.rowH),          -- 白格高
        colGap = math.floor(boardW * SLOT_GRID.gapX),    -- 白格水平间隙
        contentW = math.floor(boardW * LIST_RECT.width), -- 列表内容宽
    }
end

-- 0006 原图像素；相对 0008 的比例（保留供外部参考）
local SLOT_CARD = {
    nativeW = 459,
    nativeH = 241,
    boardW = 3584,
    boardH = 2102,
}
SLOT_CARD.fracW = SLOT_CARD.nativeW / SLOT_CARD.boardW
SLOT_CARD.fracH = SLOT_CARD.nativeH / SLOT_CARD.boardH

local INK = { 88, 46, 45, 255 }
local INK_SOFT = { 117, 79, 62, 220 }
local EMPTY_INK = { 117, 79, 62, 150 }
local CREAM = { 245, 228, 200, 255 }
local TITLE_STROKE = { 68, 45, 25, 255 }
local BTN_BROWN = { 113, 74, 58, 255 }
local BTN_HOVER = { 140, 94, 72, 255 }
local BTN_PRESS = { 88, 46, 45, 255 }
local SELECT_BORDER = { 200, 150, 60, 255 }

local SaveSystem = require("Core/SaveSystem")

---@param host table SaveLoadState
---@param params table|nil
---@return table
function SaveLoadView.New(host, params)
    local self = setmetatable({}, SaveLoadView)
    self.host = host
    self.app = host.app
    local mode = params and params.mode
    if mode ~= SaveLoadView.MODE_SAVE and mode ~= SaveLoadView.MODE_LOAD then
        mode = SaveLoadView.MODE_LOAD
    end
    if mode == SaveLoadView.MODE_SAVE and not self.app:GetSession() then
        print("[SaveLoadView] 当前没有可保存进度，切换为 LOAD")
        mode = SaveLoadView.MODE_LOAD
    end
    self.mode = mode
    ---@type Widget|nil
    self.root_ = nil
    ---@type ScrollListView|nil
    self.list_ = nil
    ---@type any[] 列表数据（32 条：{ slot = n, info = GetSlotInfo } ）
    self.items_ = {}
    ---@type Widget|nil
    self.dialogLayer_ = nil
    ---@type Widget|nil
    self.exitConfirmLayer_ = nil
    ---@type Widget|nil
    self.slotConfirmLayer_ = nil
    ---@type Widget|nil
    self.slotConfirmLabel_ = nil
    self.pendingSlotId_ = nil
    self.pendingAction_ = nil
    self.autoClose_ = nil
    return self
end

function SaveLoadView:Build()
    local titleText = self.mode == SaveLoadView.MODE_SAVE and "保存游戏" or "读取游戏"

    -- 0008 比例 3584x2102，比 16:9 略高：按高度撑满并水平居中，槽位坐标才能对齐白格
    local boardWrap = UI.Panel {
        id = "saveLoadBoard",
        height = "100%",
        aspectRatio = 3584 / 2102,
        children = {
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.board,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Label {
                id = "saveLoadTitle",
                text = titleText,
                fontSize = 26,
                fontWeight = "bold",
                fontColor = CREAM,
                textStroke = { width = 4, color = TITLE_STROKE },
                textAlign = "center",
                position = "absolute",
                left = "22%",
                right = "22%",
                top = "3.8%",
                height = "7%",
            },
        },
    }

    -- 滚动列表（一个槽位模板 + 一份绑定逻辑；轻触/拖动判定在组件内）。
    -- parent=boardWrap：百分比矩形经父控件绝对布局解析（真实端输入命中依赖，
    -- 修复「真实端拖不动」）。
    local grid = GridMetrics()
    self.list_ = ScrollListView.New({
        cols = 4,
        colGap = grid.colGap,
        contentWidth = grid.contentW,
        itemHeight = grid.rowH,
        itemGap = grid.rowGap,
        left = string.format("%.2f%%", LIST_RECT.left * 100),
        top = string.format("%.2f%%", LIST_RECT.top * 100),
        width = string.format("%.2f%%", LIST_RECT.width * 100),
        height = string.format("%.2f%%", LIST_RECT.height * 100),
        -- 遮住 0008 中旧的固定白框/夹子投影；新的完整槽位在其上滚动。
        backgroundColor = { 136, 110, 92, 255 },
        parent = boardWrap,
        emptyText = "没有存档",
        buildCell = function(index)
            return self:BuildSlotCell(index, grid)
        end,
        bindCell = function(cell, index, data)
            self:BindSlotCell(cell, index, data)
        end,
        onItemTap = function(index)
            local data = self.items_[index]
            if data then
                self:OnSlotClick(data.slot)
            end
        end,
    })
    boardWrap:AddChild(self.list_:Build())

    self.dialogLayer_ = UI.Panel {
        id = "saveLoadDialog",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        backgroundColor = { 0, 0, 0, 160 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        pointerEvents = "auto",
    }

    self.root_ = UI.Panel {
        id = "saveLoadRoot",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        justifyContent = "center",
        alignItems = "center",
        children = {
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.white,
                backgroundFit = "cover",
                pointerEvents = "none",
            },
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.paper,
                backgroundFit = "cover",
                pointerEvents = "none",
            },
            boardWrap,
            -- 夹子已拆进各槽位单元；不再绘制固定的全屏夹子层。
            -- 0005 全屏返回：图铺满安全画面，不缩放不改位；热区贴合不透明覆盖区
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.back,
                backgroundFit = "fill",
                pointerEvents = "box-none",
                children = {
                    UI.Button {
                        id = "saveLoadBack",
                        text = "",
                        position = "absolute",
                        left = string.format("%.2f%%", BACK_HOTSPOT.left),
                        top = string.format("%.2f%%", BACK_HOTSPOT.top),
                        width = string.format("%.2f%%", BACK_HOTSPOT.width),
                        height = string.format("%.2f%%", BACK_HOTSPOT.height),
                        padding = 0,
                        paddingHorizontal = 0,
                        minWidth = 0,
                        minHeight = 0,
                        backgroundColor = { 0, 0, 0, 0 },
                        hoverBackgroundColor = { 255, 255, 255, 36 },
                        pressedBackgroundColor = { 0, 0, 0, 24 },
                        borderWidth = 0,
                        borderRadius = 0,
                        boxShadow = false,
                        onClick = function()
                            self:ShowExitConfirm()
                        end,
                    },
                },
            },
            -- 返回通道（v0.21.1 用户指示删除右上角显式返回按钮）：
            --   0005 全屏返回热区 saveLoadBack + ESC（SaveLoadState:OnKeyDown）。
            self:BuildExitConfirmLayer(),
            self:BuildSlotConfirmLayer(),
            self.dialogLayer_,
        },
    }

    self:RefreshSlots()
    self:ApplyInitialScrollPosition()
    print("[SaveLoadView] 构建完成 mode=" .. self.mode
        .. "（32 槽 4×4 网格，行高 " .. grid.rowH .. "）")
    return self.root_
end

--- 打开界面时的默认定位：
---   暂停菜单进入存档（SAVE）→ 最近使用的槽位（没有则顶部）；
---   主菜单进入读档（LOAD）→ 列表顶部。
--- 定位通过 ScrollToIndex 实现；布局未就绪时按内容高度设置，
--- 首帧后由 UpdateLayout 钳制，不会破坏现有行为。
function SaveLoadView:ApplyInitialScrollPosition()
    if not self.list_ then
        return
    end
    if self.mode == SaveLoadView.MODE_SAVE then
        local lastSlot = self.app:GetSaveSystem():GetLastUsedManualSlot()
        if lastSlot and lastSlot >= 1 and lastSlot <= SaveSystem.SLOT_COUNT then
            self.list_:ScrollToIndex(lastSlot)
            print("[SaveLoadView] 定位到最近使用槽位 " .. string.format("%02d", lastSlot))
            return
        end
    end
    self.list_:SetScrollPosition(0)
end

function SaveLoadView:OnBack()
    print("[SaveLoadView] 返回来源状态")
    self.app:GetStates():PopState()
end

---@param id string
---@param rect table
---@param label string
---@param onClick function
---@return Widget
function SaveLoadView:MakeLabeledHotspot(id, rect, label, onClick)
    -- 文字封装在热区内：横排、居中；字号按按钮高度留白，不超出 UI
    return UI.Button {
        id = id,
        text = "",
        position = "absolute",
        left = string.format("%.2f%%", rect.left),
        top = string.format("%.2f%%", rect.top),
        width = string.format("%.2f%%", rect.width),
        height = string.format("%.2f%%", rect.height),
        padding = 0,
        paddingHorizontal = 0,
        minWidth = 0,
        minHeight = 0,
        backgroundColor = { 0, 0, 0, 0 },
        hoverBackgroundColor = { 255, 255, 255, 36 },
        pressedBackgroundColor = { 0, 0, 0, 24 },
        borderWidth = 0,
        borderRadius = 0,
        boxShadow = false,
        justifyContent = "center",
        alignItems = "center",
        onClick = onClick,
        children = {
            UI.Label {
                text = label,
                fontSize = 16,
                fontWeight = "bold",
                fontColor = CREAM,
                textStroke = { width = 2, color = TITLE_STROKE },
                textAlign = "center",
                pointerEvents = "none",
            },
        },
    }
end

---@return Widget
function SaveLoadView:BuildExitConfirmLayer()

    self.exitConfirmLayer_ = UI.Panel {
        id = "saveLoadExitConfirm",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        visible = false,
        pointerEvents = "none",
        children = {
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.cancelBack,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.confirmBack,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            self:MakeLabeledHotspot("saveLoadCancelBack", CANCEL_BACK_HOTSPOT, "取消", function()
                self:HideExitConfirm()
            end),
            self:MakeLabeledHotspot("saveLoadConfirmBack", CONFIRM_BACK_HOTSPOT, "确定", function()
                self:ConfirmExit()
            end),
        },
    }
    return self.exitConfirmLayer_
end

function SaveLoadView:ShowExitConfirm()
    print("[SaveLoadView] 弹出返回确认")
    self:SetListInputEnabled(false)
    if self.exitConfirmLayer_ then
        self.exitConfirmLayer_:SetVisible(true)
        self.exitConfirmLayer_:SetProp("pointerEvents", "auto")
    end
end

function SaveLoadView:HideExitConfirm()
    print("[SaveLoadView] 取消返回")
    self:SetListInputEnabled(true)
    if self.exitConfirmLayer_ then
        self.exitConfirmLayer_:SetVisible(false)
        self.exitConfirmLayer_:SetProp("pointerEvents", "none")
    end
end

function SaveLoadView:IsExitConfirmVisible()
    return self.exitConfirmLayer_ ~= nil and self.exitConfirmLayer_:IsVisible()
end

function SaveLoadView:ConfirmExit()
    print("[SaveLoadView] 确定返回")
    self:HideExitConfirm()
    self:OnBack()
end

---@return Widget
function SaveLoadView:BuildSlotConfirmLayer()
    self.slotConfirmLabel_ = UI.Label {
        id = "saveLoadSlotConfirmText",
        text = "",
        fontSize = 16,
        fontWeight = "bold",
        fontColor = CREAM,
        textStroke = { width = 2, color = TITLE_STROKE },
        textAlign = "center",
        width = "100%",
        pointerEvents = "none",
    }

    self.slotConfirmLayer_ = UI.Panel {
        id = "saveLoadSlotConfirm",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        visible = false,
        pointerEvents = "none",
        children = {
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.confirmPrompt,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.cancelBack,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Panel {
                position = "absolute",
                left = 0, top = 0, right = 0, bottom = 0,
                backgroundImage = ASSET.confirmBack,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Panel {
                position = "absolute",
                left = string.format("%.2f%%", CONFIRM_PROMPT_BOX.left),
                top = string.format("%.2f%%", CONFIRM_PROMPT_BOX.top),
                width = string.format("%.2f%%", CONFIRM_PROMPT_BOX.width),
                height = string.format("%.2f%%", CONFIRM_PROMPT_BOX.height),
                justifyContent = "center",
                alignItems = "center",
                paddingHorizontal = 12,
                pointerEvents = "none",
                children = { self.slotConfirmLabel_ },
            },
            self:MakeLabeledHotspot("saveLoadSlotCancel", CANCEL_BACK_HOTSPOT, "取消", function()
                self:HideSlotConfirm()
            end),
            self:MakeLabeledHotspot("saveLoadSlotConfirmOk", CONFIRM_BACK_HOTSPOT, "确定", function()
                self:ConfirmSlotAction()
            end),
        },
    }
    return self.slotConfirmLayer_
end

---@param text string
function SaveLoadView:ShowSlotConfirm(text)
    print("[SaveLoadView] 弹出槽位确认: " .. tostring(text))
    self:SetListInputEnabled(false)
    if self.slotConfirmLabel_ then
        self.slotConfirmLabel_:SetText(text)
    end
    if self.slotConfirmLayer_ then
        self.slotConfirmLayer_:SetVisible(true)
        self.slotConfirmLayer_:SetProp("pointerEvents", "auto")
    end
    -- 选中态高亮（绑定回调读取 pendingSlotId_）
    if self.list_ then
        self.list_:Refresh()
    end
end

function SaveLoadView:HideSlotConfirm()
    print("[SaveLoadView] 取消槽位操作")
    self.pendingSlotId_ = nil
    self.pendingAction_ = nil
    self:SetListInputEnabled(true)
    if self.slotConfirmLayer_ then
        self.slotConfirmLayer_:SetVisible(false)
        self.slotConfirmLayer_:SetProp("pointerEvents", "none")
    end
    if self.list_ then
        self.list_:Refresh()
    end
end

function SaveLoadView:IsSlotConfirmVisible()
    return self.slotConfirmLayer_ ~= nil and self.slotConfirmLayer_:IsVisible()
end

function SaveLoadView:ConfirmSlotAction()
    local slotId = self.pendingSlotId_
    local action = self.pendingAction_
    self:HideSlotConfirm()
    if not slotId or not action then
        return
    end
    if action == "load" then
        self:DoLoad(slotId)
    else
        self:DoSave(slotId)
    end
end

--- 确认层/对话框打开时禁止滚动列表输入（模态），关闭后恢复
---@param enabled boolean
function SaveLoadView:SetListInputEnabled(enabled)
    if self.list_ then
        self.list_:SetEnabled(enabled)
    end
end

-- ---------------------------------------------------------------------------
-- 槽位列表（32 个人工槽，纵向滚动）
-- ---------------------------------------------------------------------------

--- 槽位格子模板（白纸底框 + 灰色内容区 + 夹子作为一个滚动单元）
---@param index number
---@param grid table
---@return table cell
function SaveLoadView:BuildSlotCell(index, grid)
    local title = UI.Label {
        text = "",
        fontSize = 13,
        fontWeight = "bold",
        fontColor = INK,
        textAlign = "center",
        width = "100%",
        pointerEvents = "none",
    }
    local detail = UI.Label {
        text = "",
        fontSize = 11,
        fontColor = INK_SOFT,
        textAlign = "center",
        width = "100%",
        marginTop = 2,
        pointerEvents = "none",
    }
    local timeLabel = UI.Label {
        text = "",
        fontSize = 10,
        fontColor = INK_SOFT,
        textAlign = "center",
        width = "100%",
        marginTop = 1,
        pointerEvents = "none",
    }
    -- 16 个夹子帧来自同一张原始装饰图；17～32 按槽位取模复用 1～16，
    -- 不复制第二套资源。
    local clipIndex = ((index - 1) % 16) + 1
    local clip = UI.Sprite {
        src = ASSET.clipAtlas,
        frame = string.format("clip_%02d", clipIndex),
        position = "absolute",
        left = "34%",
        top = 0,
        width = "32%",
        height = "41%",
        objectFit = "contain",
        objectPosition = "top",
        pointerEvents = "none",
        zIndex = 3,
    }

    -- 白纸底框由单元自己绘制，灰色 0006 放在白纸内部；三层共同跟随
    -- content_ 的 top 偏移，因此拖动时不会再只移动灰色区域。
    local card = UI.Panel {
        position = "absolute",
        left = 0,
        right = 0,
        top = grid.paperTop,
        height = grid.paperH,
        backgroundColor = { 252, 250, 246, 255 },
        boxShadow = {
            { x = 7, y = 9, blur = 2, spread = 0, color = { 61, 42, 33, 75 } },
        },
        borderWidth = 0,
        borderColor = { 0, 0, 0, 0 },
        borderRadius = 3,
        pointerEvents = "none",
        children = {
            UI.Panel {
                position = "absolute",
                left = "5%", right = "5%", top = "8%", bottom = "8%",
                backgroundImage = ASSET.slotCard,
                backgroundFit = "fill",
                borderRadius = 6,
                padding = 6,
                paddingHorizontal = 12,
                flexDirection = "column",
                justifyContent = "center",
                alignItems = "center",
                pointerEvents = "none",
                children = { title, detail, timeLabel },
            },
        },
    }
    local root = UI.Panel {
        width = "100%",
        height = "100%",
        pointerEvents = "none",
        children = { card, clip },
    }
    return { root = root, card = card, clip = clip, title = title, detail = detail, time = timeLabel }
end

---@param cell table
---@param index number
---@param data table { slot: number, info: table }
function SaveLoadView:BindSlotCell(cell, index, data)
    local slotId = data.slot
    local info = data.info
    local empty = not info.exists
    local selected = self.pendingSlotId_ == slotId
    local title, detail, timeText = self:DescribeSlot(slotId, info)
    cell.title:SetText(title)
    cell.title:SetStyle({ fontColor = empty and EMPTY_INK or INK })
    cell.detail:SetText(detail)
    cell.detail:SetStyle({ fontColor = empty and EMPTY_INK or INK_SOFT })
    cell.time:SetText(timeText)
    -- 当前选中状态（确认弹窗打开时高亮对应槽位）
    cell.card:SetStyle({
        borderWidth = selected and 3 or 0,
        borderColor = selected and SELECT_BORDER or { 0, 0, 0, 0 },
    })
end

--- 刷新槽位列表（保存/读取/删除后调用；保持当前滚动位置不跳动）
function SaveLoadView:RefreshSlots()
    local save = self.app:GetSaveSystem()
    local items = {}
    for i = 1, SaveSystem.SLOT_COUNT do
        items[i] = { slot = i, info = save:GetSlotInfo(i) }
    end
    self.items_ = items
    if self.list_ then
        self.list_:SetItems(items)
    end
end

---@param slotId number
---@param info table
---@return string, string, string
function SaveLoadView:DescribeSlot(slotId, info)
    -- 槽位编号统一两位格式（01～32），避免 slot1 / slot01 混用
    local name = "档案 " .. string.format("%02d", slotId)
    if not info.exists then
        return name, "空槽", self.mode == SaveLoadView.MODE_SAVE and "点击保存" or "不可读取"
    end
    if info.corrupt then
        return name, "存档损坏", "—"
    end
    local stateName = self:StateLabel(info.currentState)
    local node = info.currentStoryNode or "-"
    local timeStr = info.savedAt and os.date("%m-%d %H:%M", info.savedAt) or "—"
    local play = ""
    if type(info.playTime) == "number" and info.playTime > 0 then
        play = string.format("  %d分", math.floor(info.playTime / 60))
    end
    return name, stateName .. " / " .. tostring(node), timeStr .. play
end

---@param stateId string|nil
---@return string
function SaveLoadView:StateLabel(stateId)
    local map = {
        STORY = "剧情",
        INVESTIGATION = "调查",
        EXPLORATION = "探索",
        BATTLE = "战斗",
        REASONING = "推理",
        IN_GAME = "进行中",
        MAIN_MENU = "主菜单",
    }
    return map[stateId] or tostring(stateId or "?")
end

function SaveLoadView:OnSlotClick(slotId)
    local info = self.app:GetSaveSystem():GetSlotInfo(slotId)
    print("[SaveLoadView] 点击槽位 " .. string.format("%02d", slotId)
        .. " mode=" .. self.mode .. " exists=" .. tostring(info.exists))

    if self.mode == SaveLoadView.MODE_LOAD then
        if not info.exists then
            UI.Toast.Show("这个槽位是空的", { type = "info", duration = 1.4 })
            return
        end
        if info.corrupt then
            UI.Toast.Show("这个存档已损坏，无法读取", { type = "error", duration = 2 })
            return
        end
        self.pendingSlotId_ = slotId
        self.pendingAction_ = "load"
        self:ShowSlotConfirm("是否确认读档？")
        return
    end

    if not self.app:GetSession() then
        UI.Toast.Show("当前没有可保存的游戏进度", { type = "warning", duration = 1.8 })
        return
    end
    self.pendingSlotId_ = slotId
    self.pendingAction_ = "save"
    if info.exists and not info.corrupt then
        self:ShowSlotConfirm("是否覆盖当前存档？")
    else
        self:ShowSlotConfirm("是否确认存档？")
    end
end

function SaveLoadView:DoSave(slotId)
    local ok, err = self.app:GetSaveSystem():Save(slotId)
    if ok then
        print("[SaveLoadView] 保存成功 slot=" .. string.format("%02d", slotId))
        -- 刷新列表但保持当前滚动位置（不跳到错误位置）
        self:RefreshSlots()
        self:ShowSuccessDialog()
    else
        print("[SaveLoadView] 保存失败: " .. tostring(err))
        UI.Toast.Show(tostring(err), { type = "error", duration = 2 })
    end
end

function SaveLoadView:DoLoad(slotId)
    local ok, err = self.app:LoadGame(slotId)
    if not ok then
        print("[SaveLoadView] 读取失败: " .. tostring(err))
        UI.Toast.Show(tostring(err), { type = "error", duration = 2 })
        return
    end
    print("[SaveLoadView] 读取成功 slot=" .. string.format("%02d", slotId))
end

function SaveLoadView:ShowSuccessDialog()
    self:OpenDialog({
        title = "存档成功",
        detail = "进度已写入该槽位",
        showActions = false,
        autoClose = 1.2,
    })
end

---@param opts table
function SaveLoadView:OpenDialog(opts)
    if not self.dialogLayer_ then
        return
    end
    self:SetListInputEnabled(false)
    self.dialogLayer_:ClearChildren()
    self.dialogLayer_:SetVisible(true)

    ---@type Widget[]
    local children = {
        UI.Label {
            text = opts.title or "",
            fontSize = 26,
            fontWeight = "bold",
            fontColor = INK,
            textAlign = "center",
        },
    }
    if opts.detail then
        table.insert(children, UI.Label {
            text = opts.detail,
            fontSize = 15,
            fontColor = INK_SOFT,
            textAlign = "center",
            marginTop = 6,
        })
    end
    if opts.showActions then
        table.insert(children, UI.Panel {
            flexDirection = "row",
            gap = 16,
            marginTop = 18,
            children = {
                UI.Button {
                    text = "确定",
                    width = 132,
                    height = 44,
                    fontSize = 16,
                    fontColor = CREAM,
                    backgroundColor = BTN_BROWN,
                    hoverBackgroundColor = BTN_HOVER,
                    pressedBackgroundColor = BTN_PRESS,
                    borderWidth = 0,
                    boxShadow = false,
                    onClick = opts.onConfirm,
                },
                UI.Button {
                    text = "取消",
                    width = 132,
                    height = 44,
                    fontSize = 16,
                    fontColor = INK,
                    backgroundColor = { 207, 166, 119, 255 },
                    hoverBackgroundColor = { 222, 186, 140, 255 },
                    pressedBackgroundColor = { 180, 140, 96, 255 },
                    borderWidth = 0,
                    boxShadow = false,
                    onClick = opts.onCancel,
                },
            },
        })
    end

    self.dialogLayer_:AddChild(UI.Panel {
        width = "46%",
        maxWidth = 520,
        padding = 24,
        backgroundColor = CREAM,
        borderRadius = 14,
        borderWidth = 3,
        borderColor = TITLE_STROKE,
        flexDirection = "column",
        alignItems = "center",
        children = children,
    })

    self.autoClose_ = opts.autoClose
end

function SaveLoadView:CloseDialog()
    self.pendingSlotId_ = nil
    self.autoClose_ = nil
    self:SetListInputEnabled(true)
    if self.dialogLayer_ then
        self.dialogLayer_:ClearChildren()
        self.dialogLayer_:SetVisible(false)
    end
end

---@param dt number
function SaveLoadView:Update(dt)
    if self.list_ then
        self.list_:UpdateLayout()
    end
    if self.autoClose_ then
        self.autoClose_ = self.autoClose_ - dt
        if self.autoClose_ <= 0 then
            self:CloseDialog()
        end
    end
end

---@return ScrollListView|nil
function SaveLoadView:GetList()
    return self.list_
end

function SaveLoadView:Destroy()
    self:CloseDialog()
    self.pendingSlotId_ = nil
    self.pendingAction_ = nil
    if self.list_ then
        self.list_:Destroy()
        self.list_ = nil
    end
    self.items_ = {}
    self.root_ = nil
    self.dialogLayer_ = nil
    self.exitConfirmLayer_ = nil
    self.slotConfirmLayer_ = nil
    self.slotConfirmLabel_ = nil
end

return SaveLoadView
