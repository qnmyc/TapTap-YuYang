-- ============================================================================
-- StatusBarsView：HP / SP 状态条（左上角）
-- 职责：只读显示 GameSession 的 hp/maxHp/sp/maxSp（数值与比例），
--       数值变化时立即刷新。不拥有 HP/SP 的真实数据。
-- ============================================================================

local UI = require("urhox-libs/UI")
local HudLayout = require("UI/HudLayout")

local StatusBarsView = {}
StatusBarsView.__index = StatusBarsView
---@class StatusBarsView

local TEXT_COLOR = { 255, 255, 255, 255 }
local HUD_DIR = "image/Assets/HUD/"

local function Image(id, file, rect)
    local style = HudLayout.RectStyle(rect)
    style.id = id
    style.position = "absolute"
    style.backgroundImage = HUD_DIR .. file
    style.backgroundFit = "fill"
    style.pointerEvents = "none"
    return UI.Panel(style)
end

---@return StatusBarsView
function StatusBarsView.New()
    local self = setmetatable({}, StatusBarsView)
    ---@type Widget|nil
    self.root_ = nil
    ---@type Widget|nil
    self.hpFill_ = nil
    ---@type Widget|nil
    self.spFill_ = nil
    ---@type Label|nil
    self.hpText_ = nil
    ---@type Label|nil
    self.spText_ = nil
    self.lastHp_ = nil
    self.lastMaxHp_ = nil
    self.lastSp_ = nil
    self.lastMaxSp_ = nil
    ---@type Widget|nil
    self.hpMask_ = nil
    ---@type Widget|nil
    self.spMask_ = nil
    return self
end

--- 构建状态条 UI（左上角，两行：HP 红色 / SP 蓝色）
---@return Widget
function StatusBarsView:Build()
    -- hpFill_/spFill_ 保留为比例跟踪节点，便于其他系统和测试读取当前百分比。
    self.hpFill_ = UI.Panel { position = "absolute", width = "0%", height = 1, pointerEvents = "none" }
    self.spFill_ = UI.Panel { position = "absolute", width = "0%", height = 1, pointerEvents = "none" }
    self.hpText_ = self:MakeBarText()
    self.spText_ = self:MakeBarText()

    self.hpMask_ = UI.Panel {
        position = "absolute", backgroundColor = { 25, 25, 31, 235 }, pointerEvents = "none",
    }
    self.spMask_ = UI.Panel {
        position = "absolute", backgroundColor = { 25, 25, 31, 235 }, pointerEvents = "none",
    }

    self.root_ = UI.Panel {
        id = "statusBars",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "none",
        children = {
            Image("hudLeftFrame", "HUD_0025_坐标大边框.png", HudLayout.LEFT_FRAME),
            Image("hudPlayerPortrait", "HUD_0012_示例.png", HudLayout.PLAYER_PORTRAIT),
            Image("hudHsFill", "HUD_0024_HS实体.png", HudLayout.HS_FILL),
            self.hpMask_, self.spMask_,
            Image("hudHsFrame", "HUD_0023_HS边框.png", HudLayout.HS_FRAME),
            Image("hudHsLabels", "HUD_0022_HP-SAN.png", HudLayout.HS_LABELS),
            self.hpFill_, self.spFill_, self.hpText_, self.spText_,
        },
    }
    return self.root_
end

---@return Label
function StatusBarsView:MakeBarText()
    return UI.Label {
        text = "",
        position = "absolute",
        fontSize = 12,
        fontWeight = "bold",
        fontColor = TEXT_COLOR,
        textAlign = "center",
        width = "10%",
        pointerEvents = "none",
    }
end

---@param mask Widget|nil
---@param pct number 0~100
---@param y number
---@param h number
local function SetMissingMask(mask, pct, y, h)
    if not mask then return end
    local filledW = HudLayout.HS_FILL.w * pct / 100
    mask:SetStyle(HudLayout.RectStyle({
        x = HudLayout.HS_FILL.x + filledW,
        y = y,
        w = HudLayout.HS_FILL.w - filledW,
        h = h,
    }))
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
            SetMissingMask(self.hpMask_, pct, 967, 62)
        end
        if self.hpText_ then
            self.hpText_:SetStyle({ left = "12.5%", top = "46.0%" })
            self.hpText_:SetText(string.format("%d/%d", hpInt, maxHp))
        end
    end

    if sp ~= self.lastSp_ or maxSp ~= self.lastMaxSp_ then
        self.lastSp_, self.lastMaxSp_ = sp, maxSp
        if self.spFill_ then
            local pct = maxSp > 0 and (sp / maxSp) * 100 or 0
            self.spFill_:SetStyle({ width = string.format("%.1f%%", pct) })
            SetMissingMask(self.spMask_, pct, 1054, 54)
        end
        if self.spText_ then
            self.spText_:SetStyle({ left = "12.5%", top = "49.5%" })
            self.spText_:SetText(string.format("%d/%d", spInt, maxSp))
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
