-- ============================================================================
-- StatusBarsView：HP / SP 状态条（左上角）
-- 职责：只读显示 GameSession 的 hp/maxHp/sp/maxSp（数值与比例），
--       数值变化时立即刷新。不拥有 HP/SP 的真实数据。
-- ============================================================================

local UI = require("urhox-libs/UI")

local StatusBarsView = {}
StatusBarsView.__index = StatusBarsView
---@class StatusBarsView

local BAR_WIDTH = 240
local BAR_HEIGHT = 18
-- 名称(30) + 间距(8) + 进度条(240) + 间距(8) + 数值文本(76)
local BAR_ROW_WIDTH = 30 + 8 + BAR_WIDTH + 8 + 76

local HP_COLOR = { 210, 64, 64, 255 }
local SP_COLOR = { 70, 140, 230, 255 }
local BAR_BG = { 15, 15, 20, 200 }
local TEXT_COLOR = { 255, 255, 255, 255 }

---@return StatusBarsView
function StatusBarsView.New()
    local self = setmetatable({}, StatusBarsView)
    ---@type Widget|nil
    self.root_ = nil
    ---@type Widget|nil
    self.hpFill_ = nil
    ---@type Widget|nil
    self.spFill_ = nil
    ---@type Widget|nil
    self.hpText_ = nil
    ---@type Widget|nil
    self.spText_ = nil
    self.lastHp_ = nil
    self.lastMaxHp_ = nil
    self.lastSp_ = nil
    self.lastMaxSp_ = nil
    return self
end

--- 构建状态条 UI（左上角，两行：HP 红色 / SP 蓝色）
---@return Widget
function StatusBarsView:Build()
    self.hpFill_ = self:MakeBarFill(HP_COLOR)
    self.spFill_ = self:MakeBarFill(SP_COLOR)
    self.hpText_ = self:MakeBarText()
    self.spText_ = self:MakeBarText()

    self.root_ = UI.Panel {
        id = "statusBars",
        position = "absolute",
        left = 16,
        top = 14,
        width = BAR_ROW_WIDTH,
        flexDirection = "column",
        gap = 6,
        pointerEvents = "none",
        children = {
            self:MakeBarRow("HP", HP_COLOR, self.hpFill_, self.hpText_),
            self:MakeBarRow("SP", SP_COLOR, self.spFill_, self.spText_),
        },
    }
    return self.root_
end

---@param color table
---@return Widget
function StatusBarsView:MakeBarFill(color)
    return UI.Panel {
        position = "absolute",
        left = 0, top = 0,
        width = 0,
        height = BAR_HEIGHT,
        backgroundColor = color,
        pointerEvents = "none",
    }
end

---@return Widget
function StatusBarsView:MakeBarText()
    return UI.Label {
        text = "",
        fontSize = 13,
        fontWeight = "bold",
        fontColor = TEXT_COLOR,
        textAlign = "right",
        width = 76,
        pointerEvents = "none",
    }
end

---@param name string
---@param color table
---@param fill Widget
---@param text Widget
---@return Widget
function StatusBarsView:MakeBarRow(name, color, fill, text)
    return UI.Panel {
        flexDirection = "row",
        alignItems = "center",
        gap = 8,
        pointerEvents = "none",
        children = {
            UI.Label {
                text = name,
                fontSize = 14,
                fontWeight = "bold",
                fontColor = color,
                width = 30,
                pointerEvents = "none",
            },
            UI.Panel {
                width = BAR_WIDTH,
                height = BAR_HEIGHT,
                backgroundColor = BAR_BG,
                borderRadius = 4,
                overflow = "hidden",
                pointerEvents = "none",
                children = { fill },
            },
            text,
        },
    }
end

--- 从 GameSession 刷新显示（数值/比例变化时才更新）
--- 注意：HP/SP 可能为非整数（阴阳眼等持续消耗按 dt 扣），
---       文本用向下取整显示，进度条宽度仍用真实比例。
---@param session table|nil
function StatusBarsView:Refresh(session)
    local maxHp = (session and session.maxHp) or 100
    local hp = (session and session.hp) or 0
    local maxSp = (session and session.maxSp) or 100
    local sp = (session and session.sp) or 0
    -- 显示值钳制在 0 ~ max（防御）
    hp = math.max(0, math.min(maxHp, hp))
    sp = math.max(0, math.min(maxSp, sp))
    -- 文本整数显示（string.format("%d") 不接受非整数）
    local hpInt = math.floor(hp + 1e-6)
    local spInt = math.floor(sp + 1e-6)

    if hp ~= self.lastHp_ or maxHp ~= self.lastMaxHp_ then
        self.lastHp_, self.lastMaxHp_ = hp, maxHp
        if self.hpFill_ then
            local pct = maxHp > 0 and (hp / maxHp) * 100 or 0
            self.hpFill_:SetStyle({ width = string.format("%.1f%%", pct) })
        end
        if self.hpText_ then
            self.hpText_:SetText(string.format("HP %d/%d", hpInt, maxHp))
        end
    end

    if sp ~= self.lastSp_ or maxSp ~= self.lastMaxSp_ then
        self.lastSp_, self.lastMaxSp_ = sp, maxSp
        if self.spFill_ then
            local pct = maxSp > 0 and (sp / maxSp) * 100 or 0
            self.spFill_:SetStyle({ width = string.format("%.1f%%", pct) })
        end
        if self.spText_ then
            self.spText_:SetText(string.format("SP %d/%d", spInt, maxSp))
        end
    end
end

--- 强制下次刷新（读档恢复后调用，确保与 GameSession 一致）
function StatusBarsView:Invalidate()
    self.lastHp_ = nil
    self.lastMaxHp_ = nil
    self.lastSp_ = nil
    self.lastMaxSp_ = nil
end

return StatusBarsView
