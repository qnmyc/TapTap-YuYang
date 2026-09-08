-- ============================================================================
-- BATTLE：第一、二幕正式文字战斗状态。
-- 战斗规则在 BattleModel，数值在 BattleData，本状态只负责剧情/存档/线索桥接。
-- ============================================================================

local UI = require("urhox-libs/UI")
local BaseState = require("States/BaseState")
local BattleData = require("Data/BattleData")
local BattleModel = require("Core/BattleModel")
local BattleView = require("UI/BattleView")

---@type any
local BattleState = BaseState.New()
BattleState.stateId = "BATTLE"

function BattleState:OnEnter(params)
    local session = self.app:GetSession()
    local snapshot = session and session.currentBattle or nil
    local battleId = (params and params.battle_id) or (snapshot and snapshot.battle_id)
    local def = BattleData.Get(battleId)
    if not (session and def) then
        print("[BattleState][ERROR] 无法进入战斗，battle_id=" .. tostring(battleId))
        self.app:GetStates():ReplaceState("MAIN_MENU")
        return
    end

    self.def_ = def
    self.defeatTimer_ = nil
    self.model_ = BattleModel.New(def, snapshot, {
        onClue = function(clueId, title)
            self.app:GrantClue(clueId, { title = title, silent = true, source = "battle" })
        end,
        onChanged = function(state)
            self:PersistState(state)
        end,
    })
    self.view_ = BattleView.New(self, self.model_)
    self:MountLayer(self.view_:Build())
    self.model_:Start()
    self:PersistState(self.model_:GetState())
    self.view_:Refresh()
    self:CheckTerminal()
    print("[State] BATTLE 进入 battle_id=" .. tostring(battleId))
end

function BattleState:OnExit()
    if self.view_ then self.view_:Destroy(); self.view_ = nil end
    self.model_ = nil
    self.def_ = nil
    self.defeatTimer_ = nil
    self:UnmountLayer()
end

function BattleState:OnPause()
    self:SetLayerVisible(false)
end

function BattleState:OnResume()
    self:SetLayerVisible(true)
    if self.view_ then self.view_:Refresh() end
end

---@param state table
function BattleState:PersistState(state)
    local session = self.app:GetSession()
    if not session then return end
    session.currentBattle = state
    session:SetHp(state.player.hp)
    session:SetSp(state.player.mp)
end

---@param message string
function BattleState:ShowError(message)
    UI.Toast.Show(message or "当前无法行动", { duration = 1.8, variant = "warning" })
end

---@param skillId string
function BattleState:OnUseSkill(skillId)
    if not self.model_ then return end
    local ok, err = self.model_:UseSkill(skillId)
    if not ok then self:ShowError(err) end
    self:PersistState(self.model_:GetState())
    self.view_:Refresh()
    self:CheckTerminal()
end

---@param optionId string
function BattleState:OnReasoning(optionId)
    if not self.model_ then return end
    local ok, err = self.model_:SubmitReasoning(optionId)
    if not ok and err then self:ShowError(err) end
    self:PersistState(self.model_:GetState())
    self.view_:Refresh()
    self:CheckTerminal()
end

---@param resolutionId string
function BattleState:OnResolution(resolutionId)
    if not self.model_ then return end
    local ok, err = self.model_:SelectResolution(resolutionId)
    if not ok then self:ShowError(err) end
    self:PersistState(self.model_:GetState())
    self.view_:Refresh()
    self:CheckTerminal()
end

function BattleState:CheckTerminal()
    if not self.model_ then return end
    local state = self.model_:GetState()
    if state.result == "lose" and not self.defeatTimer_ then
        self.defeatTimer_ = 1.5
    end
end

---@return any
function BattleState:GetModel()
    return self.model_
end

---@param dt number
function BattleState:OnUpdate(dt)
    if self.defeatTimer_ then
        self.defeatTimer_ = self.defeatTimer_ - dt
        if self.defeatTimer_ <= 0 then
            self.defeatTimer_ = nil
            local ok, err = self.app:LoadGame(self.def_.checkpoint_id or "auto")
            if not ok then
                print("[BattleState][ERROR] 战败回档失败: " .. tostring(err))
                self.app:GetStates():ReplaceState("MAIN_MENU")
            end
        end
    end
end

function BattleState:OnContinue()
    if not self.model_ then return end
    local state = self.model_:GetState()
    if state.result ~= "win" then return end
    local session = self.app:GetSession()
    session:SetFlagValue("battle_" .. self.def_.battle_id, "win")
    session:SetFlagValue("battle_resolution_" .. self.def_.battle_id, state.resolution)
    local resolution = self.def_.resolutions[state.resolution]
    local penalty = resolution and resolution.persistent_penalty
    if penalty then
        session:ApplyTemporaryMaxPenalty(
            penalty.id,
            penalty.max_hp_loss_percent,
            penalty.max_mp_loss_percent
        )
        session:SetFlagValue("battle_penalty_clear_on_" .. penalty.id, penalty.clear_on)
    end
    session:SetFlagValue("notebook_reasoning_ch02_reasoning_shield_step", 4)
    session:SetFlag("notebook_reasoning_ch02_reasoning_shield_complete", true)
    session.currentBattle = nil

    -- battle 指令通过 enter_state 停放了外层剧情。胜利后把恢复点直接指向
    -- 战后公共奖励节点，跳过旧的战斗/推理/结算占位段。
    local story = self.app:GetStory()
    if story:HasPendingOuterStory() then
        session.storyOuterNode = self.def_.next_node
        session.storyOuterIndex = 1
        self.app:GetStates():ReplaceState("STORY", { resumeOuter = true })
    else
        self.app:GetStates():ReplaceState("STORY", { node = self.def_.next_node })
    end
end

function BattleState:OnKeyDown(key)
    if key == KEY_ESCAPE and not self.defeatTimer_ then
        self.app:GetStates():PushState("PAUSE")
        return true
    end
    return false
end

---@param x number
---@param y number
---@param safeX number
---@param safeY number
---@return boolean
function BattleState:OnPointerDown(x, y, safeX, safeY)
    return BaseState.OnPointerDown(self, x, y, safeX, safeY)
end

return BattleState
