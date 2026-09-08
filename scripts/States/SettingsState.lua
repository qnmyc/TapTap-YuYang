-- ============================================================================
-- SETTINGS：旅行手册风格设置页
-- 左页：亮度 / 音乐 / 音效，六格纵向充能条；点击或上下拖动实时调节。
-- 右页：《行疆旅社》关于我们。0002 仅作构图参考，不作为运行时资源使用。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")
local Display = require("Core/Display")

---@type any
local SettingsState = BaseState.New()
SettingsState.stateId = "SETTINGS"
-- 设置页可能从局内暂停菜单打开，必须挂到 overlayContainer。
-- 否则它会进入 gameplayContainer，被后挂载的 HUD 头像、状态条和摇杆盖住。
SettingsState.isOverlay = true

local DESIGN_W = 3840
local DESIGN_H = 2160
local SEGMENT_COUNT = 6

local ASSET_DIR = "image/Assets/Settings/"
local ASSET = {
    background = ASSET_DIR .. "设置_0005_背景.png",
    notebook = ASSET_DIR .. "设置_0004_笔记本背景.png",
    icons = ASSET_DIR .. "设置_0001_图层32.png",
    exit = ASSET_DIR .. "设置_0003_图层31.png",
}

local INK = { 87, 55, 43, 255 }
local INK_SOFT = { 118, 82, 64, 255 }
local GRID = { 198, 190, 157, 255 }
local SLOT_EMPTY = { 244, 239, 211, 118 }
local SLOT_FILLED = { 172, 159, 108, 255 }
local SLOT_HIGHLIGHT = { 206, 194, 139, 255 }

local NOTEBOOK = { x = 363, y = 28, w = 3113, h = 2104 }
local ICONS = { x = 540, y = 150, w = 1247, h = 341 }
local EXIT = { x = 3480, y = 45, w = 284, h = 237 }

local GRID_X = 460
local GRID_Y = 142
local COLUMN_W = 460
local HEADER_H = 470
local GRID_LINE = 7
local SEGMENT_X_INSET = 50
local SEGMENT_Y = 708
local SEGMENT_W = 320
local SEGMENT_H = 104
local SEGMENT_STEP = 170

local SETTING_ITEMS = {
    { key = "brightness", label = "亮度" },
    { key = "musicVolume", label = "音乐" },
    { key = "soundEffectsVolume", label = "音效" },
}

local function Pct(value, total)
    return string.format("%.4f%%", value / total * 100)
end

local function CreateArtLayer(path, rect)
    return UI.Panel {
        position = "absolute",
        left = Pct(rect.x, DESIGN_W),
        top = Pct(rect.y, DESIGN_H),
        width = Pct(rect.w, DESIGN_W),
        height = Pct(rect.h, DESIGN_H),
        backgroundImage = path,
        backgroundFit = "fill",
        pointerEvents = "none",
    }
end

local function CreateDesignRect(x, y, w, h, color)
    return UI.Panel {
        position = "absolute",
        left = Pct(x, DESIGN_W),
        top = Pct(y, DESIGN_H),
        width = Pct(w, DESIGN_W),
        height = Pct(h, DESIGN_H),
        backgroundColor = color,
        pointerEvents = "none",
    }
end

function SettingsState:ToDesign(safeX, safeY)
    local safe = self.app:GetUI():GetSafeRect()
    if not safe or safe.w <= 0 or safe.h <= 0 then
        return safeX, safeY
    end
    return safeX / safe.w * DESIGN_W, safeY / safe.h * DESIGN_H
end

function SettingsState:RefreshColumn(index)
    local item = SETTING_ITEMS[index]
    local refs = self.columnRefs_ and self.columnRefs_[index]
    if not item or not refs then
        return
    end
    local value = self.app:GetSettings():Get(item.key)
    local charged = math.floor(value / 100 * SEGMENT_COUNT + 0.5)
    charged = math.max(0, math.min(SEGMENT_COUNT, charged))
    for row = 1, SEGMENT_COUNT do
        local isCharged = row > SEGMENT_COUNT - charged
        refs.segments[row]:SetStyle({
            backgroundColor = isCharged and SLOT_FILLED or SLOT_EMPTY,
            borderColor = isCharged and SLOT_HIGHLIGHT or GRID,
        })
    end
    refs.value:SetText(string.format("%d%%", math.floor(value + 0.5)))
end

function SettingsState:SetColumnFromY(index, designY)
    local item = SETTING_ITEMS[index]
    if not item then
        return
    end
    local top = SEGMENT_Y
    local bottom = SEGMENT_Y + (SEGMENT_COUNT - 1) * SEGMENT_STEP + SEGMENT_H
    local ratio = 1 - (designY - top) / (bottom - top)
    ratio = math.max(0, math.min(1, ratio))
    local charged = math.floor(ratio * SEGMENT_COUNT + 0.5)
    self.app:GetSettings():Set(item.key, charged / SEGMENT_COUNT * 100)
    self:RefreshColumn(index)
end

function SettingsState:ColumnAt(safeX, safeY)
    local x, y = self:ToDesign(safeX, safeY)
    local top = SEGMENT_Y - 45
    local bottom = SEGMENT_Y + (SEGMENT_COUNT - 1) * SEGMENT_STEP + SEGMENT_H + 45
    if y < top or y > bottom then
        return nil
    end
    for index = 1, #SETTING_ITEMS do
        local left = GRID_X + (index - 1) * COLUMN_W + 18
        if x >= left and x <= left + COLUMN_W - 36 then
            return index
        end
    end
    return nil
end

function SettingsState:HandleDragPointer(event)
    if not self.draggingColumn_ then
        return
    end
    local scale = UI.GetScale()
    local x, y = event.x, event.y
    if scale and scale > 0 and scale ~= 1 then
        x, y = x / scale, y / scale
    end
    if not Display.IsPointInSafeArea(x, y) then
        return
    end
    local safeX, safeY = Display.ToSafeLocal(x, y)
    local _, designY = self:ToDesign(safeX, safeY)
    self:SetColumnFromY(self.draggingColumn_, designY)
end

function SettingsState:BuildDrawnControls(layer)
    self.columnRefs_ = {}

    -- 直接重画 0002 的构图，不加载 0002 图片。
    layer:AddChild(CreateDesignRect(GRID_X, GRID_Y, COLUMN_W * 3, GRID_LINE, GRID))
    layer:AddChild(CreateDesignRect(GRID_X, GRID_Y + HEADER_H, COLUMN_W * 3, GRID_LINE, GRID))
    for line = 0, 3 do
        layer:AddChild(CreateDesignRect(GRID_X + line * COLUMN_W, GRID_Y, GRID_LINE, 1840, GRID))
    end

    for index, item in ipairs(SETTING_ITEMS) do
        local refs = { segments = {} }
        self.columnRefs_[index] = refs
        local columnX = GRID_X + (index - 1) * COLUMN_W

        for row = 1, SEGMENT_COUNT do
            local segment = UI.Panel {
                position = "absolute",
                left = Pct(columnX + SEGMENT_X_INSET, DESIGN_W),
                top = Pct(SEGMENT_Y + (row - 1) * SEGMENT_STEP, DESIGN_H),
                width = Pct(SEGMENT_W, DESIGN_W),
                height = Pct(SEGMENT_H, DESIGN_H),
                backgroundColor = SLOT_EMPTY,
                borderWidth = 4,
                borderColor = GRID,
                borderRadius = 2,
                pointerEvents = "none",
            }
            refs.segments[row] = segment
            layer:AddChild(segment)
        end

        refs.value = UI.Label {
            text = "",
            position = "absolute",
            left = Pct(columnX + 110, DESIGN_W),
            top = Pct(1762, DESIGN_H),
            width = Pct(210, DESIGN_W),
            height = Pct(70, DESIGN_H),
            fontSize = 14,
            fontWeight = "bold",
            fontColor = INK_SOFT,
            textAlign = "center",
            verticalAlign = "middle",
            pointerEvents = "none",
        }
        layer:AddChild(refs.value)

        layer:AddChild(UI.Label {
            text = item.label,
            position = "absolute",
            left = Pct(columnX + 100, DESIGN_W),
            top = Pct(520, DESIGN_H),
            width = Pct(230, DESIGN_W),
            height = Pct(70, DESIGN_H),
            fontSize = 14,
            fontWeight = "bold",
            fontColor = INK_SOFT,
            textAlign = "center",
            verticalAlign = "middle",
            pointerEvents = "none",
        })
    end
end

function SettingsState:BuildAboutPage(layer)
    layer:AddChild(UI.Panel {
        position = "absolute",
        left = Pct(2130, DESIGN_W),
        top = Pct(290, DESIGN_H),
        width = Pct(1190, DESIGN_W),
        height = Pct(1390, DESIGN_H),
        alignItems = "center",
        pointerEvents = "none",
        children = {
            UI.Label {
                text = "关于我们",
                width = "100%",
                fontSize = 30,
                fontWeight = "bold",
                fontColor = INK,
                textAlign = "center",
            },
            UI.Panel {
                width = "62%",
                height = 3,
                marginTop = 14,
                backgroundColor = { 133, 91, 69, 180 },
                pointerEvents = "none",
            },
            UI.Label {
                text = "《行疆旅社》",
                width = "100%",
                marginTop = 74,
                fontSize = 25,
                fontWeight = "bold",
                fontColor = INK,
                textAlign = "center",
            },
            UI.Label {
                text = "一段穿行于边疆与旅途的故事。",
                width = "88%",
                marginTop = 52,
                fontSize = 17,
                fontColor = INK_SOFT,
                textAlign = "center",
            },
            UI.Label {
                text = "在旅社短暂停驻，",
                width = "88%",
                marginTop = 24,
                fontSize = 17,
                fontColor = INK_SOFT,
                textAlign = "center",
            },
            UI.Label {
                text = "在风沙、人情与秘密之间继续前行。",
                width = "88%",
                marginTop = 10,
                fontSize = 17,
                fontColor = INK_SOFT,
                textAlign = "center",
            },
            UI.Label {
                text = "感谢每一位踏入旅社的旅人。",
                width = "88%",
                marginTop = 78,
                fontSize = 16,
                fontColor = INK,
                textAlign = "center",
            },
            UI.Label {
                text = "愿你此去山高路远，仍有灯火可归。",
                width = "88%",
                marginTop = 18,
                fontSize = 15,
                fontColor = INK_SOFT,
                textAlign = "center",
            },
        },
    })
end

function SettingsState:OnEnter(params)
    self.draggingColumn_ = nil

    local layer = UI.Panel {
        id = "settingsRoot",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        overflow = "hidden",
    }

    layer:AddChild(UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundImage = ASSET.background,
        backgroundFit = "fill",
        pointerEvents = "none",
    })
    layer:AddChild(CreateArtLayer(ASSET.notebook, NOTEBOOK))
    self:BuildDrawnControls(layer)
    layer:AddChild(CreateArtLayer(ASSET.icons, ICONS))
    self:BuildAboutPage(layer)

    layer:AddChild(UI.Button {
        id = "settingsExit",
        text = "",
        position = "absolute",
        left = Pct(EXIT.x, DESIGN_W),
        top = Pct(EXIT.y, DESIGN_H),
        width = Pct(EXIT.w, DESIGN_W),
        height = Pct(EXIT.h, DESIGN_H),
        padding = 0,
        paddingHorizontal = 0,
        minWidth = 0,
        minHeight = 0,
        backgroundImage = ASSET.exit,
        backgroundFit = "fill",
        backgroundColor = { 0, 0, 0, 0 },
        hoverBackgroundColor = { 255, 248, 218, 30 },
        pressedBackgroundColor = { 66, 30, 24, 45 },
        borderWidth = 0,
        borderRadius = 0,
        boxShadow = false,
        onClick = function()
            self.app:GetStates():PopState()
        end,
    })

    self:MountLayer(layer)
    for index = 1, #SETTING_ITEMS do
        self:RefreshColumn(index)
    end

    self.dragMoveId_ = UI.Input.On("PointerMove", function(event)
        self:HandleDragPointer(event)
    end, 90)
    self.dragUpId_ = UI.Input.On("PointerUp", function()
        if self.draggingColumn_ then
            self.draggingColumn_ = nil
            self.app:GetSettings():Save()
        end
    end, 90)
    self.dragCancelId_ = UI.Input.On("PointerCancel", function()
        if self.draggingColumn_ then
            self.draggingColumn_ = nil
            self.app:GetSettings():Save()
        end
    end, 90)

    print("[State] SETTINGS 进入（旅行手册设置页）")
end

function SettingsState:OnExit()
    if self.dragMoveId_ then
        UI.Input.Off("PointerMove", self.dragMoveId_)
        self.dragMoveId_ = nil
    end
    if self.dragUpId_ then
        UI.Input.Off("PointerUp", self.dragUpId_)
        self.dragUpId_ = nil
    end
    if self.dragCancelId_ then
        UI.Input.Off("PointerCancel", self.dragCancelId_)
        self.dragCancelId_ = nil
    end
    self.draggingColumn_ = nil
    self.columnRefs_ = nil
    self.app:GetSettings():Save()
    self:ClearClickZones()
    self:UnmountLayer()
end

function SettingsState:OnPointerDown(x, y, safeX, safeY)
    local column = self:ColumnAt(safeX, safeY)
    if column then
        self.draggingColumn_ = column
        local _, designY = self:ToDesign(safeX, safeY)
        self:SetColumnFromY(column, designY)
        return true
    end
    return BaseState.OnPointerDown(self, x, y, safeX, safeY)
end

function SettingsState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self.app:GetStates():PopState()
        return true
    end
    return false
end

return SettingsState
