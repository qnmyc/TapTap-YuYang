-- ============================================================================
-- BattleView：无美术资产的文字战斗界面。
-- 只读取 BattleModel 并转发玩家意图；以后接角色、特效、镜头时可整体替换。
-- ============================================================================

local UI = require("urhox-libs/UI")

---@class BattleView
---@field host_ any
---@field model_ BattleModel
---@field root_ Widget|nil
---@field turnLabel_ Label|nil
---@field playerLabel_ Label|nil
---@field enemyLabel_ Label|nil
---@field shieldLabel_ Label|nil
---@field tutorialLabel_ Label|nil
---@field logLabel_ Label|nil
---@field actionPanel_ Widget|nil
---@field reasonPanel_ Widget|nil
---@field resolutionPanel_ Widget|nil
---@field finishedPanel_ Widget|nil
---@field skillButtons_ any[]
---@field reasonOptions_ table[]
---@field continueButton_ any
local BattleView = {}
BattleView.__index = BattleView

local COLORS = {
    backdrop = { 12, 14, 20, 255 },
    panel = { 28, 31, 41, 248 },
    panelAlt = { 35, 29, 38, 248 },
    border = { 105, 86, 111, 255 },
    text = { 235, 232, 226, 255 },
    muted = { 164, 166, 178, 255 },
    red = { 184, 63, 70, 255 },
    blue = { 74, 122, 190, 255 },
    purple = { 116, 77, 151, 255 },
    gold = { 218, 175, 89, 255 },
}

---@param host table BattleState
---@param model BattleModel
---@return BattleView
function BattleView.New(host, model)
    ---@type BattleView
    local self = setmetatable({}, BattleView)
    self:init(host, model)
    return self
end

function BattleView:init(host, model)
    self.host_ = host
    self.model_ = model
    self.root_ = nil
    self.turnLabel_ = nil
    self.playerLabel_ = nil
    self.enemyLabel_ = nil
    self.shieldLabel_ = nil
    self.tutorialLabel_ = nil
    self.logLabel_ = nil
    self.actionPanel_ = nil
    self.reasonPanel_ = nil
    self.resolutionPanel_ = nil
    self.finishedPanel_ = nil
    self.skillButtons_ = {}
    self.reasonOptions_ = {}
    self.continueButton_ = nil
end

---@return Widget
function BattleView:Build()
    local def = self.model_:GetDefinition()
    self.turnLabel_ = UI.Label { text = "", fontSize = 14, fontColor = COLORS.muted, pointerEvents = "none" }
    self.playerLabel_ = UI.Label { text = "", fontSize = 16, fontWeight = "bold", fontColor = COLORS.text, pointerEvents = "none" }
    self.enemyLabel_ = UI.Label { text = "", fontSize = 16, fontWeight = "bold", fontColor = COLORS.text, pointerEvents = "none" }
    self.shieldLabel_ = UI.Label { text = "", fontSize = 14, fontColor = COLORS.gold, pointerEvents = "none" }
    self.tutorialLabel_ = UI.Label {
        text = "", fontSize = 14, fontColor = { 231, 210, 155, 255 },
        whiteSpace = "normal", wordBreak = "break-word", pointerEvents = "none",
    }
    self.logLabel_ = UI.Label {
        text = "", fontSize = 14, lineHeight = 1.35, fontColor = COLORS.text,
        whiteSpace = "normal", wordBreak = "break-word", pointerEvents = "none",
    }

    self.actionPanel_ = self:BuildActionPanel()
    self.reasonPanel_ = self:BuildReasonPanel()
    self.resolutionPanel_ = self:BuildResolutionPanel()
    self.finishedPanel_ = self:BuildFinishedPanel()

    local statusPanel = UI.Panel {
        width = 380, flexShrink = 0, padding = 18, gap = 12, flexDirection = "column",
        backgroundColor = COLORS.panelAlt, borderRadius = 10, borderWidth = 1,
        borderColor = COLORS.border, pointerEvents = "none",
        children = {
            UI.Label { text = "战斗状态", fontSize = 20, fontWeight = "bold", fontColor = COLORS.gold, pointerEvents = "none" },
            self.turnLabel_,
            UI.Panel { height = 1, width = "100%", backgroundColor = COLORS.border, pointerEvents = "none" },
            self.playerLabel_, self.enemyLabel_, self.shieldLabel_,
            UI.Panel { height = 1, width = "100%", backgroundColor = COLORS.border, pointerEvents = "none" },
            UI.Label { text = "本场规则", fontSize = 15, fontWeight = "bold", fontColor = COLORS.text, pointerEvents = "none" },
            UI.Label {
                text = "阴阳眼每回合消耗2点灵力。爬壁鬼降至50生命时触发锁血；四次正确关联才能破除怨气盾。",
                fontSize = 13, lineHeight = 1.35, whiteSpace = "normal", wordBreak = "break-word",
                fontColor = COLORS.muted, pointerEvents = "none",
            },
        },
    }

    local logPanel = UI.Panel {
        flexGrow = 1, flexBasis = 0, padding = 18, gap = 10, flexDirection = "column",
        backgroundColor = COLORS.panel, borderRadius = 10, borderWidth = 1,
        borderColor = COLORS.border, pointerEvents = "box-none",
        children = {
            UI.Label { text = "战斗记录", fontSize = 20, fontWeight = "bold", fontColor = COLORS.text, pointerEvents = "none" },
            UI.ScrollView {
                flexGrow = 1, flexBasis = 0, scrollY = true, pointerEvents = "box-none",
                children = {
                    UI.Panel { width = "100%", paddingRight = 8, pointerEvents = "none", children = { self.logLabel_ } },
                },
            },
        },
    }

    local body = UI.Panel {
        width = "100%", flexGrow = 1, flexBasis = 0, flexDirection = "row", gap = 14,
        pointerEvents = "box-none", children = { statusPanel, logPanel },
    }

    local commandArea = UI.Panel {
        width = "100%", minHeight = 154, padding = 14, gap = 10, flexDirection = "column",
        backgroundColor = { 22, 24, 33, 255 }, borderRadius = 10, borderWidth = 1,
        borderColor = COLORS.border, pointerEvents = "box-none",
        children = { self.tutorialLabel_, self.actionPanel_, self.reasonPanel_, self.resolutionPanel_, self.finishedPanel_ },
    }

    self.root_ = UI.Panel {
        id = "battleRoot", position = "absolute", left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = COLORS.backdrop, padding = 20, gap = 14, flexDirection = "column",
        pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "100%", height = 54, flexShrink = 0, flexDirection = "row", alignItems = "center",
                pointerEvents = "box-none", children = {
                    UI.Label { text = def.display_name, fontSize = 27, fontWeight = "bold", fontColor = COLORS.text, pointerEvents = "none" },
                    UI.Label { text = "　" .. def.location .. "　·　文字战斗原型", fontSize = 14, fontColor = COLORS.muted, pointerEvents = "none" },
                },
            },
            body, commandArea,
        },
    }
    self:Refresh()
    return self.root_
end

function BattleView:BuildActionPanel()
    local children = {}
    for i, skill in ipairs(self.model_:GetDefinition().skills) do
        local skillId = skill.id
        local button = UI.Button {
            id = "battleSkill" .. tostring(i), width = 210, height = 54, fontSize = 14,
            text = skill.name, onClick = function() self.host_:OnUseSkill(skillId) end,
        }
        self.skillButtons_[i] = button
        children[#children + 1] = button
    end
    return UI.Panel {
        id = "battleActions", width = "100%", flexDirection = "row", gap = 10,
        justifyContent = "center", pointerEvents = "box-none", children = children,
    }
end

function BattleView:BuildReasonPanel()
    ---@type Widget[]
    local children = {
        UI.Label { text = "选择关联", width = 90, fontSize = 14, fontWeight = "bold", fontColor = COLORS.gold, pointerEvents = "none" },
    }
    for i = 1, 6 do
        local index = i
        local button = UI.Button {
            id = "battleReason" .. tostring(i), height = 42, flexGrow = 1, fontSize = 12,
            text = "", visible = false,
            onClick = function()
                local option = self.reasonOptions_[index]
                if option then self.host_:OnReasoning(option.id) end
            end,
        }
        children[#children + 1] = button
    end
    return UI.Panel {
        id = "battleReasoning", width = "100%", flexDirection = "row", flexWrap = "wrap",
        gap = 8, alignItems = "center", visible = false, pointerEvents = "box-none", children = children,
    }
end

function BattleView:BuildResolutionPanel()
    return UI.Panel {
        id = "battleResolution", width = "100%", flexDirection = "row", gap = 18,
        justifyContent = "center", visible = false, pointerEvents = "box-none",
        children = {
            UI.Button { id = "battleChaodu", text = "超度　·　灵力恢复15", variant = "primary", width = 300, height = 54,
                onClick = function() self.host_:OnResolution("chaodu") end },
            UI.Button { id = "battleMiesha", text = "灭杀　·　胜利后灵力恢复25", width = 300, height = 54,
                onClick = function() self.host_:OnResolution("miesha") end },
        },
    }
end

function BattleView:BuildFinishedPanel()
    self.continueButton_ = UI.Button {
        id = "battleContinue", text = "继续第二幕剧情", variant = "primary", width = 260, height = 52,
        onClick = function() self.host_:OnContinue() end,
    }
    return UI.Panel {
        id = "battleFinished", width = "100%", flexDirection = "row", justifyContent = "center",
        visible = false, pointerEvents = "box-none", children = { self.continueButton_ },
    }
end

function BattleView:Refresh()
    local s = self.model_:GetState()
    self.turnLabel_:SetText("第 " .. tostring(s.turn) .. " 回合　·　阶段：" .. tostring(s.phase))
    self.playerLabel_:SetText(string.format("赵叶　HP %d/%d　灵力 %d/%d",
        s.player.hp, s.player.max_hp, s.player.mp, s.player.max_mp))
    self.enemyLabel_:SetText(string.format("爬壁鬼　HP %d/%d　攻击削弱 %d%%",
        s.enemy.hp, s.enemy.max_hp, math.floor((s.enemy.attack_reduction or 0) * 100)))
    self.shieldLabel_:SetText(s.shield_active
        and ("怨气盾：锁血中　推理进度 " .. tostring(s.shield_progress) .. "%")
        or (s.post_shield and "怨气盾：已破除" or "怨气盾：尚未触发"))
    self.tutorialLabel_:SetText(self.model_:GetTutorialText())
    self.logLabel_:SetText(table.concat(s.logs, "\n\n"))

    local inActions = s.phase == "player" and not s.result
    self.actionPanel_:SetVisible(inActions)
    for i, skill in ipairs(self.model_:GetDefinition().skills) do
        local button = self.skillButtons_[i]
        local cost = self.model_:GetSkillCost(skill.id)
        local suffix = cost > 0 and ("　MP-" .. tostring(cost)) or "　无消耗"
        if skill.id == "skill_suhun" and cost == 0 then suffix = "　整理已有线索" end
        button:SetText(skill.name .. suffix)
        local enabled = self.model_:CanUseSkill(skill.id)
        button:SetDisabled(not enabled)
    end

    self.reasonOptions_ = self.model_:GetReasoningOptions()
    local inReasoning = s.phase == "reasoning" and not s.result
    self.reasonPanel_:SetVisible(inReasoning)
    for i = 1, 6 do
        local button = self.reasonPanel_:FindById("battleReason" .. tostring(i)) --[[@as Button?]]
        local option = self.reasonOptions_[i]
        if button then
            button:SetVisible(inReasoning and option ~= nil)
            if option then button:SetText(option.label) end
        end
    end

    self.resolutionPanel_:SetVisible(s.phase == "resolution" and not s.result)
    self.finishedPanel_:SetVisible(s.result ~= nil)
    self.continueButton_:SetVisible(s.result == "win")
end

function BattleView:Destroy()
    self.root_ = nil
    self.host_ = nil
    self.model_ = nil
    self.skillButtons_ = {}
    self.reasonOptions_ = {}
end

return BattleView
