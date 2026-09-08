-- ============================================================================
-- 第一章开场噩梦 CG：始终挂在 overlay 层，覆盖场景、HUD 与普通对话。
-- 三句剧情按阶段自动播放：黑场渐亮 → 第一张 CG 两段竖排文字 → 第二张 CG
-- 最后一段旁白 → 黑场收尾。文字列的阅读顺序为从右到左、列内从上到下。
-- ============================================================================

local UI = require("urhox-libs/UI")

---@class NightmareCinematicView
---@field onStageComplete fun(stage:integer)|nil
local NightmareCinematicView = {}
NightmareCinematicView.__index = NightmareCinematicView

local IMAGE_HANDS = "image/Assets/Story/ch01_nightmare_hands.png"
local IMAGE_LOTUS = "image/Assets/Story/ch01_nightmare_lotus.png"

local COLUMN_COUNT = 4
local CHARS_PER_COLUMN = 15
local BLACK_HOLD = 0.28
local IMAGE_FADE = 0.85
local CG_CROSSFADE = 0.72
local TEXT_HOLD = 0.72
local TEXT_FADE = 0.78
local FINAL_BLACK_FADE = 0.92

---@param text string
---@return string[]
local function SplitChars(text)
    local chars = {}
    for _, code in utf8.codes(text or "") do
        chars[#chars + 1] = utf8.char(code)
    end
    return chars
end

---@param chars string[]
---@param first integer
---@param last integer
---@return string
local function VerticalSlice(chars, first, last)
    local out = {}
    for i = first, math.min(last, #chars) do
        out[#out + 1] = chars[i]
    end
    return table.concat(out, "\n")
end

---@param family string
---@param fontSize number
---@param color table
---@return Label[]
local function CreateColumns(family, fontSize, color)
    local columns = {}
    for i = 1, COLUMN_COUNT do
        columns[i] = UI.Label {
            id = "nightmareColumn" .. family .. i,
            text = "",
            position = "absolute",
            -- 第一列最靠右，后续列依次向左，符合中文竖排阅读顺序。
            right = string.format("%.2f%%", 7.0 + (i - 1) * 6.4),
            top = "9%",
            width = "5.9%",
            height = "82%",
            fontFamily = family,
            fontSize = fontSize,
            minFontSize = math.max(14, fontSize - 6),
            fontWeight = "bold",
            fontColor = color,
            textAlign = "center",
            verticalAlign = "top",
            lineHeight = 1.08,
            whiteSpace = "normal",
            overflow = "visible",
            textShadow = { offsetX = 2, offsetY = 3, blur = 4, color = { 0, 0, 0, 230 } },
            pointerEvents = "none",
            visible = false,
        }
    end
    return columns
end

---@param opts table|nil { onStageComplete?: fun(stage:integer) }
---@return NightmareCinematicView
function NightmareCinematicView.New(opts)
    opts = opts or {}
    local self = setmetatable({}, NightmareCinematicView)
    self.onStageComplete = opts.onStageComplete
    self.root_ = nil
    self.handsImage_ = nil
    self.lotusImage_ = nil
    self.narrationColumns_ = {}
    self.sealColumns_ = {}
    self.activeColumns_ = {}
    self.chars_ = {}
    self.stage_ = 0
    self.phase_ = "idle"
    self.elapsed_ = 0
    self.shownCount_ = 0
    self.finishedStage_ = false
    return self
end

---@return Widget
function NightmareCinematicView:Build()
    self.handsImage_ = UI.Panel {
        id = "nightmareHandsCG",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundImage = IMAGE_HANDS,
        backgroundFit = "fill",
        opacity = 0,
        pointerEvents = "none",
    }
    self.lotusImage_ = UI.Panel {
        id = "nightmareLotusCG",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundImage = IMAGE_LOTUS,
        backgroundFit = "fill",
        opacity = 0,
        visible = false,
        pointerEvents = "none",
    }
    self.narrationColumns_ = CreateColumns("sans", 24, { 238, 232, 219, 255 })
    self.sealColumns_ = CreateColumns("seal", 28, { 231, 201, 139, 255 })

    ---@type Widget[]
    local children = { self.handsImage_, self.lotusImage_ }
    for _, label in ipairs(self.narrationColumns_) do children[#children + 1] = label end
    for _, label in ipairs(self.sealColumns_) do children[#children + 1] = label end
    self.root_ = UI.Panel {
        id = "ch01NightmareCinematic",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 0, 0, 0, 255 },
        pointerEvents = "auto",
        children = children,
    }
    return self.root_
end

---@param columns Label[]
---@param visible boolean
local function SetColumnsVisible(columns, visible)
    for _, label in ipairs(columns) do
        label:SetVisible(visible)
    end
end

---@param columns Label[]
---@param opacity number
local function SetColumnsOpacity(columns, opacity)
    for _, label in ipairs(columns) do
        label:SetOpacity(opacity)
    end
end

function NightmareCinematicView:RefreshText()
    for column = 1, COLUMN_COUNT do
        local first = (column - 1) * CHARS_PER_COLUMN + 1
        local visibleLast = math.min(column * CHARS_PER_COLUMN, self.shownCount_)
        local text = visibleLast >= first
            and VerticalSlice(self.chars_, first, visibleLast) or ""
        self.activeColumns_[column]:SetText(text)
    end
end

---@param stage integer 1=扣脸旁白，2=空灵谶语，3=血莲旁白
---@param text string
function NightmareCinematicView:PlayStage(stage, text)
    self.stage_ = stage
    self.elapsed_ = 0
    self.shownCount_ = 0
    self.finishedStage_ = false
    self.chars_ = SplitChars(text)
    SetColumnsVisible(self.narrationColumns_, false)
    SetColumnsVisible(self.sealColumns_, false)
    self.activeColumns_ = stage == 2 and self.sealColumns_ or self.narrationColumns_
    SetColumnsVisible(self.activeColumns_, true)
    SetColumnsOpacity(self.activeColumns_, 1)
    self:RefreshText()

    if stage == 1 then
        self.handsImage_:SetVisible(true)
        self.handsImage_:SetOpacity(0)
        self.lotusImage_:SetVisible(false)
        self.phase_ = "black_hold"
    elseif stage == 2 then
        self.handsImage_:SetVisible(true)
        self.handsImage_:SetOpacity(1)
        self.lotusImage_:SetVisible(false)
        self.phase_ = "typing"
    else
        self.handsImage_:SetVisible(true)
        self.handsImage_:SetOpacity(1)
        self.lotusImage_:SetVisible(true)
        self.lotusImage_:SetOpacity(0)
        self.phase_ = "crossfade"
    end
end

function NightmareCinematicView:BeginTyping()
    self.phase_ = "typing"
    self.elapsed_ = 0
end

function NightmareCinematicView:FinishStage()
    if self.finishedStage_ then return end
    self.finishedStage_ = true
    self.phase_ = "idle"
    local callback = self.onStageComplete
    if callback then callback(self.stage_) end
end

---@param dt number
function NightmareCinematicView:Update(dt)
    if self.phase_ == "idle" then return end
    dt = math.max(0, dt or 0)
    self.elapsed_ = self.elapsed_ + dt

    if self.phase_ == "black_hold" then
        if self.elapsed_ >= BLACK_HOLD then
            self.phase_ = "image_fade_in"
            self.elapsed_ = 0
        end
    elseif self.phase_ == "image_fade_in" then
        local p = math.min(1, self.elapsed_ / IMAGE_FADE)
        self.handsImage_:SetOpacity(p)
        if p >= 1 then self:BeginTyping() end
    elseif self.phase_ == "crossfade" then
        local p = math.min(1, self.elapsed_ / CG_CROSSFADE)
        self.handsImage_:SetOpacity(1 - p)
        self.lotusImage_:SetOpacity(p)
        if p >= 1 then
            self.handsImage_:SetVisible(false)
            self:BeginTyping()
        end
    elseif self.phase_ == "typing" then
        local cps = self.stage_ == 2 and 10 or 17
        local target = math.min(#self.chars_, math.floor(self.elapsed_ * cps))
        if target ~= self.shownCount_ then
            self.shownCount_ = target
            self:RefreshText()
        end
        if self.shownCount_ >= #self.chars_ then
            self.phase_ = "text_hold"
            self.elapsed_ = 0
        end
    elseif self.phase_ == "text_hold" then
        if self.elapsed_ >= TEXT_HOLD then
            self.phase_ = "text_fade"
            self.elapsed_ = 0
        end
    elseif self.phase_ == "text_fade" then
        local p = math.min(1, self.elapsed_ / TEXT_FADE)
        SetColumnsOpacity(self.activeColumns_, 1 - p)
        if p >= 1 then
            if self.stage_ == 3 then
                self.phase_ = "final_black"
                self.elapsed_ = 0
            else
                self:FinishStage()
            end
        end
    elseif self.phase_ == "final_black" then
        local p = math.min(1, self.elapsed_ / FINAL_BLACK_FADE)
        self.lotusImage_:SetOpacity(1 - p)
        if p >= 1 then self:FinishStage() end
    end
end

--- 点击/空格只加速当前小阶段，不会一次跳过整段 CG。
function NightmareCinematicView:SkipCurrentPhase()
    if self.phase_ == "typing" then
        self.shownCount_ = #self.chars_
        self:RefreshText()
        self.phase_ = "text_hold"
        self.elapsed_ = 0
    elseif self.phase_ == "black_hold" then
        self.elapsed_ = BLACK_HOLD
        self:Update(0)
    elseif self.phase_ == "image_fade_in" then
        self.handsImage_:SetOpacity(1)
        self:BeginTyping()
    elseif self.phase_ == "crossfade" then
        self.handsImage_:SetVisible(false)
        self.lotusImage_:SetOpacity(1)
        self:BeginTyping()
    elseif self.phase_ == "text_hold" then
        self.phase_ = "text_fade"
        self.elapsed_ = 0
    elseif self.phase_ == "text_fade" then
        SetColumnsOpacity(self.activeColumns_, 0)
        if self.stage_ == 3 then
            self.phase_ = "final_black"
            self.elapsed_ = 0
        else
            self:FinishStage()
        end
    elseif self.phase_ == "final_black" then
        self.lotusImage_:SetOpacity(0)
        self:FinishStage()
    end
end

return NightmareCinematicView
