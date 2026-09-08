-- ============================================================================
-- BattleModel：与画面无关的回合制战斗规则。
-- UI、剧情和存档只通过公开方法/快照交互；以后替换战斗画面不改本层。
-- ============================================================================

---@class BattleModel
---@field def_ table
---@field hooks_ table
---@field random_ function
---@field skillById_ table<string, table>
---@field state_ table
---@field resumed_ boolean
local BattleModel = {}
BattleModel.__index = BattleModel

local MAX_LOG_LINES = 18

local function contains(list, value)
    for _, item in ipairs(list or {}) do
        if item == value then return true end
    end
    return false
end

---@param def table
---@param snapshot table|nil
---@param hooks table|nil { onClue=function(id,title), onChanged=function(state) }
---@param randomFn function|nil 返回 0~1；测试可注入确定序列
---@return BattleModel
function BattleModel.New(def, snapshot, hooks, randomFn)
    ---@type BattleModel
    local self = setmetatable({}, BattleModel)
    self:init(def, snapshot, hooks, randomFn)
    return self
end

function BattleModel:init(def, snapshot, hooks, randomFn)
    self.def_ = def
    self.hooks_ = hooks or {}
    self.random_ = randomFn or math.random
    self.skillById_ = {}
    for _, skill in ipairs(def.skills or {}) do
        self.skillById_[skill.id] = skill
    end
    if snapshot and snapshot.battle_id == def.battle_id then
        self.state_ = snapshot
        self.resumed_ = snapshot.active == true
    else
        self.state_ = self:CreateInitialState()
        self.resumed_ = false
    end
end

function BattleModel:CreateInitialState()
    local p, e = self.def_.player, self.def_.enemy
    return {
        active = true,
        battle_id = self.def_.battle_id,
        phase = "player",
        turn = 1,
        player = {
            hp = p.hp_init, max_hp = p.hp_max,
            mp = p.mp_init, max_mp = p.mp_max,
            shield = 0, shield_turns = 0, shield_regen = 0,
            bleeding_turns = 0, bleeding_damage = 0, fear_turns = 0,
        },
        enemy = {
            hp = e.hp_init, max_hp = e.hp_max,
            attack_reduction = 0, attack_reduction_turns = 0,
            action_count = 0, post_shield_action_count = 0,
        },
        shield_active = false,
        shield_progress = 0,
        shield_just_triggered = false,
        post_shield = false,
        clues = {},
        resolved_links = {},
        next_trace_index = 1,
        reasoning_failures = 0,
        suhun_enhanced = false,
        reasoning_fail_safe = false,
        tutorial_stage = 1,
        resolution = nil,
        result = nil,
        reward_mp = 0,
        logs = {},
    }
end

---@return table
function BattleModel:GetState()
    return self.state_
end

---@return table
function BattleModel:GetDefinition()
    return self.def_
end

---@return boolean
function BattleModel:WasResumed()
    return self.resumed_
end

---@param text string
function BattleModel:AddLog(text)
    local logs = self.state_.logs
    logs[#logs + 1] = text
    while #logs > MAX_LOG_LINES do table.remove(logs, 1) end
end

function BattleModel:NotifyChanged()
    local fn = self.hooks_.onChanged
    if fn then fn(self.state_) end
end

---@param clueId string
---@param title string
function BattleModel:GrantClue(clueId, title)
    if self.state_.clues[clueId] then return end
    self.state_.clues[clueId] = true
    self:AddLog("【获得线索】" .. title)
    local fn = self.hooks_.onClue
    if fn then fn(clueId, title) end
end

function BattleModel:Start()
    if self.state_.result then
        -- 胜负结算后、玩家按“继续”前也允许存档；读档只恢复结算页，不重开战斗。
        self:NotifyChanged()
        return
    end
    if self.resumed_ then
        self:AddLog("【战斗恢复】从存档继续当前回合。")
        self:NotifyChanged()
        return
    end
    self:AddLog("【回合制 PvE · 战斗开始】爬壁鬼从墙面俯冲而下。")
    self:AddLog("教程：先使用「引魂阵」建立防御。阴阳眼已自动开启。")
    local clue = self.def_.observation_clues[1]
    self:GrantClue(clue.id, clue.title)
    self:NotifyChanged()
end

---@param skillId string
---@return table|nil
function BattleModel:GetSkill(skillId)
    return self.skillById_[skillId]
end

---@param skillId string
---@return number
function BattleModel:GetSkillCost(skillId)
    if skillId == "skill_suhun" and self.state_.next_trace_index > #self.def_.soul_trace_clues then
        return 0 -- 已读完记忆后可免费重新整理已有线索，避免推理失败造成软锁。
    end
    local skill = self:GetSkill(skillId)
    return skill and skill.mp_cost or 0
end

---@param skillId string
---@return boolean, string|nil
function BattleModel:CanUseSkill(skillId)
    local s = self.state_
    if not s.active or s.result then return false, "战斗已经结束" end
    if s.phase ~= "player" then return false, "当前不是行动阶段" end
    local skill = self:GetSkill(skillId)
    if not skill then return false, "未知技能" end
    if skillId == "skill_suhun" and not s.shield_active then
        return false, "怨气盾出现后才能溯魂"
    end
    if skillId == "skill_zhenhun" and not s.shield_active then
        return false, "怨气盾出现后才能镇魂"
    end
    local cost = self:GetSkillCost(skillId)
    if s.player.mp < cost then return false, "灵力不足" end
    return true, nil
end

function BattleModel:Roll(chance)
    return self.random_() < chance
end

---@param amount number
function BattleModel:SpendMp(amount)
    local p = self.state_.player
    p.mp = math.max(0, p.mp - amount)
end

---@param amount number
function BattleModel:RestoreMp(amount)
    local p = self.state_.player
    p.mp = math.min(p.max_mp, p.mp + amount)
end

---@param baseDamage number
---@param sourceName string
function BattleModel:DamageEnemy(baseDamage, sourceName)
    local s = self.state_
    if s.shield_active then
        self:AddLog(sourceName .. "命中怨气盾，伤害被强制为 0。")
        return
    end
    local damage = baseDamage
    local critical = self:Roll(self.def_.player.critical_rate)
    if critical then
        damage = math.floor(baseDamage * self.def_.player.critical_multiplier + 0.5)
    end
    local oldHp = s.enemy.hp
    local newHp = math.max(0, oldHp - damage)
    if not s.post_shield and newHp <= self.def_.resentment_shield.trigger_hp then
        newHp = self.def_.resentment_shield.trigger_hp
        s.shield_active = true
        s.shield_just_triggered = true
        s.tutorial_stage = 3
    end
    s.enemy.hp = newHp
    self:AddLog(string.format("%s造成 %d 点伤害%s，爬壁鬼 HP %d/%d。",
        sourceName, damage, critical and "（暴击）" or "", s.enemy.hp, s.enemy.max_hp))
    if s.shield_just_triggered then
        self:AddLog("【怨气盾】HP 锁定在50，攻击伤害归零。使用「溯魂」读取残忆并关联线索。")
    elseif s.enemy.hp <= 0 then
        self:FinishVictory("miesha")
    end
end

---@param amount number
---@param sourceName string
function BattleModel:DamagePlayer(amount, sourceName)
    local p = self.state_.player
    local absorbed = math.min(p.shield, amount)
    p.shield = p.shield - absorbed
    local actual = amount - absorbed
    p.hp = math.max(0, p.hp - actual)
    if absorbed > 0 then
        self:AddLog(string.format("%s造成 %d 点伤害，引魂阵吸收 %d；赵叶 HP %d/%d。",
            sourceName, amount, absorbed, p.hp, p.max_hp))
    else
        self:AddLog(string.format("%s造成 %d 点伤害；赵叶 HP %d/%d。",
            sourceName, amount, p.hp, p.max_hp))
    end
    if amount > 0 and not self.state_.clues.obs_not_aiming_vitals then
        local clue = self.def_.observation_clues[3]
        self:GrantClue(clue.id, clue.title)
    end
    if p.hp <= 0 then self:FinishDefeat() end
end

function BattleModel:EnemyAction()
    local s = self.state_
    if s.result then return end
    local enemy = s.enemy
    enemy.action_count = enemy.action_count + 1
    local skill
    if s.post_shield then
        enemy.post_shield_action_count = enemy.post_shield_action_count + 1
        if enemy.post_shield_action_count % self.def_.enemy.skills.ultimate.cooldown == 1 then
            skill = self.def_.enemy.skills.ultimate
        else
            skill = self.def_.enemy.skills.normal
        end
    elseif enemy.action_count % self.def_.enemy.skills.special.cooldown == 0 then
        skill = self.def_.enemy.skills.special
    else
        skill = self.def_.enemy.skills.normal
    end

    local reduction = enemy.attack_reduction or 0
    local damage = math.max(0, math.floor(skill.damage * (1 - reduction) + 0.5))
    self:DamagePlayer(damage, skill.name)
    if s.result then return end

    if enemy.action_count == 1 and not s.clues.obs_always_climbing then
        local clue = self.def_.observation_clues[2]
        self:GrantClue(clue.id, clue.title)
    end
    if skill.status == "bleeding" and self:Roll(skill.status_chance) then
        s.player.bleeding_turns = skill.status_duration
        s.player.bleeding_damage = skill.status_damage
        self:AddLog("赵叶陷入「流血」：接下来每回合损失4点生命。")
    elseif skill.status == "fear" and self:Roll(skill.status_chance) then
        s.player.fear_turns = skill.status_duration
        self:AddLog("赵叶陷入「恐惧」：下一回合无法行动。")
    end
end

function BattleModel:TickEndOfTurn()
    local s, p, e = self.state_, self.state_.player, self.state_.enemy
    if p.shield_turns > 0 then
        self:RestoreMp(p.shield_regen)
        p.shield_turns = p.shield_turns - 1
        if p.shield_turns <= 0 then
            p.shield = 0
            p.shield_regen = 0
            self:AddLog("引魂阵的持续时间结束。")
        end
    end
    if e.attack_reduction_turns > 0 then
        e.attack_reduction_turns = e.attack_reduction_turns - 1
        if e.attack_reduction_turns <= 0 then e.attack_reduction = 0 end
    end
end

function BattleModel:BeginPlayerTurn()
    local s, p = self.state_, self.state_.player
    if s.result then return end
    s.turn = s.turn + 1
    s.phase = "player"
    if p.bleeding_turns > 0 then
        p.hp = math.max(0, p.hp - p.bleeding_damage)
        p.bleeding_turns = p.bleeding_turns - 1
        self:AddLog(string.format("流血造成 %d 点伤害；赵叶 HP %d/%d。",
            p.bleeding_damage, p.hp, p.max_hp))
        if p.hp <= 0 then self:FinishDefeat(); return end
    end
    if p.fear_turns > 0 then
        p.fear_turns = p.fear_turns - 1
        self:AddLog("恐惧使赵叶失去本回合行动。")
        self:SpendMp(self.def_.player.passive_mp_cost)
        self:EnemyAction()
        self:TickEndOfTurn()
        if not s.result then self:BeginPlayerTurn() end
    end
end

---@param enemyActs boolean
function BattleModel:FinishPlayerTurn(enemyActs)
    local s = self.state_
    if not s.result then
        self:SpendMp(self.def_.player.passive_mp_cost)
        if enemyActs then self:EnemyAction() end
        self:TickEndOfTurn()
    end
    s.shield_just_triggered = false
    if not s.result then self:BeginPlayerTurn() end
    self:NotifyChanged()
end

---@param skillId string
---@return boolean, string|nil
function BattleModel:UseSkill(skillId)
    local ok, reason = self:CanUseSkill(skillId)
    if not ok then return false, reason end
    local s = self.state_
    local skill = self:GetSkill(skillId)
    local cost = self:GetSkillCost(skillId)
    self:SpendMp(cost)

    if skill.type == "shield" then
        s.player.shield = skill.shield_value
        s.player.shield_turns = skill.shield_duration
        s.player.shield_regen = skill.mp_regen_per_turn
        s.tutorial_stage = math.max(s.tutorial_stage, 2)
        self:AddLog("赵叶布下引魂阵：获得40点护盾，并开始回灵。")
        self:FinishPlayerTurn(true)
    elseif skill.type == "damage_debuff" then
        s.enemy.attack_reduction = skill.attack_reduction
        s.enemy.attack_reduction_turns = skill.debuff_duration
        self:DamageEnemy(skill.damage, skill.name)
        local clue = self.def_.observation_clues[4]
        self:GrantClue(clue.id, clue.title)
        self:FinishPlayerTurn(not s.shield_just_triggered and not s.result)
    elseif skill.type == "damage" then
        self:DamageEnemy(skill.damage, skill.name)
        self:FinishPlayerTurn(not s.shield_just_triggered and not s.result)
    elseif skill.type == "control" then
        s.enemy.attack_reduction = skill.attack_reduction
        s.enemy.attack_reduction_turns = skill.debuff_duration
        s.suhun_enhanced = true
        s.reasoning_fail_safe = skill.next_reasoning_fail_safe == true
        self:AddLog("镇魂生效：爬壁鬼攻击力降低；下一次溯魂强化。")
        self:FinishPlayerTurn(true)
    elseif skill.type == "soul_trace" then
        local count = s.suhun_enhanced and skill.clue_count + 1 or skill.clue_count
        local obtained = 0
        for _ = 1, count do
            local clue = self.def_.soul_trace_clues[s.next_trace_index]
            if clue then
                self:GrantClue(clue.id, clue.title)
                s.next_trace_index = s.next_trace_index + 1
                obtained = obtained + 1
            end
        end
        s.suhun_enhanced = false
        s.phase = "reasoning"
        if obtained > 0 then
            self:AddLog("溯魂显现 " .. tostring(obtained) .. " 段记忆。请选择能够闭合因果的关联。")
        else
            self:AddLog("四段残忆已经齐全。继续整理已有线索。")
        end
        self:NotifyChanged()
    end
    return true, nil
end

function BattleModel:HasAllMembers(members)
    for _, id in ipairs(members or {}) do
        if not self.state_.clues[id] then return false end
    end
    return true
end

function BattleModel:HasRequiredLinks(required)
    for _, id in ipairs(required or {}) do
        if not self.state_.resolved_links[id] then return false end
    end
    return true
end

---@return table[]
function BattleModel:GetReasoningOptions()
    local result = {}
    for _, link in ipairs(self.def_.reasoning_connections or {}) do
        if not self.state_.resolved_links[link.id]
            and self:HasAllMembers(link.members)
            and self:HasRequiredLinks(link.requires) then
            result[#result + 1] = { id = link.id, label = link.label, correct = true }
        end
    end
    for _, decoy in ipairs(self.def_.reasoning_decoys or {}) do
        if self:HasAllMembers(decoy.members) then
            result[#result + 1] = { id = decoy.id, label = decoy.label, correct = false }
        end
    end
    return result
end

---@param optionId string
---@return boolean, string|nil
function BattleModel:SubmitReasoning(optionId)
    local s = self.state_
    if s.phase ~= "reasoning" then return false, "当前不在推理阶段" end
    local target
    for _, link in ipairs(self.def_.reasoning_connections or {}) do
        if link.id == optionId and not s.resolved_links[link.id]
            and self:HasAllMembers(link.members) and self:HasRequiredLinks(link.requires) then
            target = link
            break
        end
    end
    if target then
        s.resolved_links[target.id] = true
        s.shield_progress = math.min(100,
            s.shield_progress + self.def_.resentment_shield.progress_per_success)
        self:AddLog("【关联成立】" .. target.result)
        self:AddLog("怨气盾推理进度：" .. tostring(s.shield_progress) .. "%")
        if s.shield_progress >= 100 then
            s.shield_active = false
            s.phase = "resolution"
            s.post_shield = true
            self:AddLog("【怨气盾破除】生前记忆完整显现。选择超度或灭杀。")
            self:NotifyChanged()
        else
            self:FinishPlayerTurn(false)
        end
        return true, nil
    end

    s.reasoning_failures = s.reasoning_failures + 1
    if s.reasoning_fail_safe then
        s.reasoning_fail_safe = false
        self:AddLog("关联失败；镇魂保护生效，本次没有损失生命。")
    else
        s.player.hp = math.max(0, s.player.hp - self.def_.resentment_shield.fail_hp_loss)
        self:AddLog("关联失败，精神反噬造成15点伤害。")
        if s.player.hp <= 0 then self:FinishDefeat(); self:NotifyChanged(); return false, "推理失败" end
    end
    s.phase = "player"
    self:FinishPlayerTurn(true)
    return false, "因果无法闭合"
end

---@param resolutionId string
---@return boolean, string|nil
function BattleModel:SelectResolution(resolutionId)
    local s = self.state_
    if s.phase ~= "resolution" then return false, "当前不能结算" end
    local resolution = self.def_.resolutions[resolutionId]
    if not resolution then return false, "未知结算选择" end
    s.resolution = resolutionId
    self:AddLog("【" .. resolution.label .. "】" .. resolution.text)
    if resolutionId == "chaodu" then
        self:FinishVictory("chaodu")
    else
        s.phase = "player"
        self:AddLog("爬壁鬼 HP 保持50，怨气盾已消失；击败它才能结束战斗。")
        self:NotifyChanged()
    end
    return true, nil
end

---@param resolutionId string
function BattleModel:FinishVictory(resolutionId)
    local s = self.state_
    if s.result then return end
    s.resolution = resolutionId or s.resolution or "miesha"
    local resolution = self.def_.resolutions[s.resolution]
    s.reward_mp = resolution and resolution.mp_reward or 0
    self:RestoreMp(s.reward_mp)
    s.result = "win"
    s.phase = "finished"
    s.active = false
    self:AddLog("【战斗胜利】灵力恢复 " .. tostring(s.reward_mp) .. " 点。")
    self:NotifyChanged()
end

function BattleModel:FinishDefeat()
    local s = self.state_
    if s.result then return end
    s.result = "lose"
    s.phase = "finished"
    s.active = false
    self:AddLog("【战斗失败】" .. self.def_.death_message .. "。即将返回检查点。")
end

---@return string
function BattleModel:GetTutorialText()
    local s = self.state_
    if s.phase == "reasoning" then return "选择一组线索进行关联；失败会受到15点反噬并触发敌人行动。" end
    if s.phase == "resolution" then return "真相已经显现：超度立即结束；灭杀会继续战斗。" end
    if s.result == "win" then return "战斗已结束。继续后返回第二幕剧情。" end
    if s.result == "lose" then return "正在读取仓库后窗入口的自动存档。" end
    if s.tutorial_stage == 1 then return "教程一：使用引魂阵建立防御。" end
    if s.tutorial_stage == 2 then return "教程二：使用封灵符压低血线，并观察敌人。" end
    if s.shield_active then return "教程三：使用溯魂取得记忆，再完成四次线索关联。" end
    return "选择技能执行本回合行动。"
end

return BattleModel
