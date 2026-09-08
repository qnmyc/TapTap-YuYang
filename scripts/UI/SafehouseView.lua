-- ============================================================================
-- SafehouseView：剧情中的安全屋专用选择面板。
--
-- 本视图只承载统一内容规格中已经出现的两个节点：
--   1. 第一幕安全屋四项菜单（打坐 / 使用道具 / 存档 / 直接休息）；
--   2. 第三幕残片审讯二选一（直接审讯 / 先打坐）。
-- 不提供功能菜单入口，不扩展自由审讯、奖励或文档外规则。
-- ============================================================================

local UI = require("urhox-libs/UI")

---@class SafehouseView
---@field host table
---@field session GameSession
---@field root_ Widget|nil
---@field panel_ Widget|nil
---@field title_ any
---@field subtitle_ any
---@field description_ any
---@field hpLabel_ any
---@field spLabel_ any
---@field choiceContainer_ any
---@field buttons_ any[]
---@field choices_ table[]
---@field selectedIndex_ integer
---@field currentNodeId_ string|nil
---@field inputEnabled_ boolean
---@field onChoice fun(index: integer)|nil
local SafehouseView = {}
SafehouseView.__index = SafehouseView

local COLORS = {
    dim = { 4, 7, 11, 150 },
    panel = { 25, 30, 38, 252 },
    border = { 119, 105, 78, 255 },
    title = { 237, 218, 171, 255 },
    text = { 211, 216, 224, 255 },
    muted = { 147, 156, 168, 255 },
    sp = { 102, 177, 226, 255 },
    hp = { 202, 111, 105, 255 },
    selected = { 91, 77, 52, 255 },
}

local PANEL_W, PANEL_H = 720, 500

local NODE_COPY = {
    ch01_safehouse_choice = {
        title = "安全屋",
        subtitle = "出租屋 · 安全屋模式",
        description = "安全屋内的操作不会触发敌袭。请选择今晚的行动。",
    },
    ch03_interrogate_choice = {
        title = "审讯残片",
        subtitle = "封存的爬壁鬼残片",
        description = "直接审讯需要至少 15 点灵力；也可以先打坐恢复，随后自动审讯。",
    },
}

---@param nodeId string|nil
---@return boolean
function SafehouseView.SupportsNode(nodeId)
    return nodeId ~= nil and NODE_COPY[nodeId] ~= nil
end

---@param host table StoryState
---@param session GameSession
---@return SafehouseView
function SafehouseView.New(host, session)
    ---@type SafehouseView
    local self = setmetatable({}, SafehouseView)
    self.host = host
    self.session = session
    self.root_ = nil
    self.panel_ = nil
    self.title_ = nil
    self.subtitle_ = nil
    self.description_ = nil
    self.hpLabel_ = nil
    self.spLabel_ = nil
    self.choiceContainer_ = nil
    self.buttons_ = {}
    self.choices_ = {}
    self.selectedIndex_ = 1
    self.currentNodeId_ = nil
    self.inputEnabled_ = true
    self.onChoice = nil
    return self
end

---@return Widget
function SafehouseView:Build()
    self.title_ = UI.Label {
        text = "安全屋", height = 40, flexShrink = 0,
        fontSize = 28, fontWeight = "bold", fontColor = COLORS.title,
        textAlign = "center", pointerEvents = "none",
    }
    self.subtitle_ = UI.Label {
        text = "", height = 22, flexShrink = 0, fontSize = 14, fontColor = COLORS.muted,
        textAlign = "center", pointerEvents = "none",
    }
    self.description_ = UI.Label {
        text = "", width = "100%", height = 48, flexShrink = 0,
        fontSize = 15, lineHeight = 1.45,
        whiteSpace = "normal", wordBreak = "break-word", textAlign = "center",
        fontColor = COLORS.text, pointerEvents = "none",
    }
    self.hpLabel_ = UI.Label {
        text = "", fontSize = 14, fontColor = COLORS.hp, pointerEvents = "none",
    }
    self.spLabel_ = UI.Label {
        text = "", fontSize = 14, fontColor = COLORS.sp, pointerEvents = "none",
    }
    self.choiceContainer_ = UI.Panel {
        width = "100%", height = 192, flexShrink = 0, flexDirection = "column",
        justifyContent = "center", gap = 8, pointerEvents = "box-none", children = {},
    }

    local status = UI.Panel {
        width = "100%", height = 28, flexShrink = 0, flexDirection = "row",
        justifyContent = "center", alignItems = "center", gap = 28,
        pointerEvents = "none", children = { self.hpLabel_, self.spLabel_ },
    }
    self.panel_ = UI.Panel {
        id = "safehousePanel", width = PANEL_W, height = PANEL_H,
        padding = 20, gap = 8, flexDirection = "column",
        backgroundColor = COLORS.panel, borderRadius = 14,
        borderWidth = 2, borderColor = COLORS.border, pointerEvents = "auto",
        children = {
            self.title_, self.subtitle_,
            UI.Panel { width = "100%", height = 1, flexShrink = 0,
                backgroundColor = { 125, 111, 83, 180 }, pointerEvents = "none" },
            self.description_, status, self.choiceContainer_,
        },
    }
    self.root_ = UI.Panel {
        id = "safehouseRoot", position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        justifyContent = "center", alignItems = "center",
        backgroundColor = COLORS.dim, pointerEvents = "auto",
        children = { self.panel_ },
    }
    self.root_:SetVisible(false)
    return self.root_
end

function SafehouseView:RefreshStatus()
    if not self.session then return end
    self.hpLabel_:SetText(string.format("生命  %.0f / %.0f", self.session.hp, self.session.maxHp))
    self.spLabel_:SetText(string.format("灵力  %.0f / %.0f", self.session.sp, self.session.maxSp))
end

---@param index integer
---@param choice table
---@return boolean
function SafehouseView:IsChoiceEnabled(index, choice)
    if not self.inputEnabled_ or choice.enabled == false then return false end
    -- 统一规格：第三幕直接审讯必须至少有 15 点灵力。
    if self.currentNodeId_ == "ch03_interrogate_choice"
        and choice.id == "opt_interrogate_now" then
        return self.session ~= nil and self.session.sp >= 15
    end
    return true
end

function SafehouseView:RebuildChoices()
    for _, oldButton in ipairs(self.buttons_) do
        self.choiceContainer_:RemoveChild(oldButton)
    end
    self.buttons_ = {}
    for index, choice in ipairs(self.choices_) do
        local enabled = self:IsChoiceEnabled(index, choice)
        local button = UI.Button {
            id = "safehouseChoice" .. tostring(index),
            text = choice.text or ("选项 " .. tostring(index)),
            width = "100%", height = 42, minHeight = 0, maxHeight = 42,
            flexShrink = 1, padding = 0, fontSize = 16,
            backgroundColor = index == self.selectedIndex_ and COLORS.selected or nil,
            onClick = function()
                if self:IsChoiceEnabled(index, choice) then
                    self.selectedIndex_ = index
                    if self.onChoice then self.onChoice(index) end
                end
            end,
        }
        button:SetDisabled(not enabled)
        self.buttons_[index] = button
        self.choiceContainer_:AddChild(button)
    end
end

---@param nodeId string
---@param choices table[]
function SafehouseView:Show(nodeId, choices)
    local copy = NODE_COPY[nodeId]
    if not copy then return end
    self.currentNodeId_ = nodeId
    self.choices_ = choices or {}
    self.selectedIndex_ = 1
    for i, choice in ipairs(self.choices_) do
        if self:IsChoiceEnabled(i, choice) then
            self.selectedIndex_ = i
            break
        end
    end
    self.title_:SetText(copy.title)
    self.subtitle_:SetText(copy.subtitle)
    self.description_:SetText(copy.description)
    self:RefreshStatus()
    self:RebuildChoices()
    self.root_:SetVisible(true)
end

function SafehouseView:Hide()
    if self.root_ then self.root_:SetVisible(false) end
    self.currentNodeId_ = nil
    self.choices_ = {}
    self.buttons_ = {}
end

---@return boolean
function SafehouseView:IsVisible()
    return self.root_ ~= nil and self.root_:IsVisible()
end

---@param delta integer
function SafehouseView:MoveSelection(delta)
    if not self:IsVisible() or #self.choices_ == 0 then return end
    local start = self.selectedIndex_
    local index = start
    repeat
        index = ((index - 1 + delta) % #self.choices_) + 1
        if self:IsChoiceEnabled(index, self.choices_[index]) then
            self.selectedIndex_ = index
            self:RebuildChoices()
            return
        end
    until index == start
end

function SafehouseView:ConfirmSelection()
    local choice = self.choices_[self.selectedIndex_]
    if choice and self:IsChoiceEnabled(self.selectedIndex_, choice) and self.onChoice then
        self.onChoice(self.selectedIndex_)
    end
end

---@param enabled boolean
function SafehouseView:SetInputEnabled(enabled)
    self.inputEnabled_ = enabled
    if self:IsVisible() then self:RebuildChoices() end
end

function SafehouseView:Destroy()
    self.root_ = nil
    self.panel_ = nil
    self.title_, self.subtitle_, self.description_ = nil, nil, nil
    self.hpLabel_, self.spLabel_, self.choiceContainer_ = nil, nil, nil
    self.buttons_, self.choices_ = {}, {}
    self.onChoice = nil
end

return SafehouseView
