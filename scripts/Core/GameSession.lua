-- ============================================================================
-- GameSession：当前游戏进度的统一数据来源
-- 只存放稳定数据（存档可序列化）。UI 节点、场景节点、函数、监听器等
-- 运行时对象一律不写入本类。
-- ============================================================================

local InventoryModel = require("Core/InventoryModel")
local ArchiveProgress = require("Core/ArchiveProgress")

local GameSession = {}
GameSession.__index = GameSession

---@class GameSession
---@field archiveRevision integer 运行时收录刷新版本（不写入存档）
---@field saveVersion number
---@field currentState string 玩法子状态（STORY/INVESTIGATION/...），不是 IN_GAME
---@field currentStoryNode string|nil
---@field currentCommandIndex number|nil 剧情节点内下一条待执行指令下标（1-based）
---@field storyCallStack table[]|nil call 调用栈 { { node, index }, ... }
---@field storySourceState string|nil 剧情开始前的来源状态（end source 返回用）
---@field storyPausedAfterEnter boolean enter_state 已消费（恢复时跳过该指令）
---@field storyPausedInState string|nil enter_state 指定的状态（剧情暂停于该状态内）
---@field storyOuterReturnPending boolean 外层剧情等待恢复（调查完成后继续）
---@field storyOuterNode string|nil 外层剧情节点（enter_state 暂停处）
---@field storyOuterIndex number|nil 外层剧情恢复时的下一条指令下标
---@field storyOuterSource string|nil 外层剧情自己的来源状态（子剧情不污染）
---@field storyOuterFrames table[]|nil 外层剧情暂停时的 call 调用栈快照
---@field pendingStoryUI string|nil 存档时等待中的剧情界面类型（dialogue/choice/document/system_modal/none）
---@field currentBackgroundId string|nil
---@field hp number 当前 HP（钳制在 0 ~ maxHp）
---@field maxHp number
---@field sp number 当前 SP（钳制在 0 ~ maxSp）
---@field maxSp number
---@field flags table
---@field investigatedTargets string[]
---@field readDialogues string[]
---@field dialogueHistory table[] 本次会话对话历史 { type, speaker, text }（已随存档持久化）
---@field playTime number
---@field inventory table[] 背包堆叠列表 { item_id, quantity }（v3 新增；旧存档无此字段 = 空背包）
---@field inventoryVersion number 背包数据版本号
---@field currentBattle table|nil 正在进行的战斗纯数据快照（v4；UI/函数不入存档）

-- 存档结构版本：
--   v3 = 增加背包字段（inventory / inventoryVersion）。
--   v4 = 增加 currentBattle，允许从战斗回合中恢复；v1-v3 缺失时按 nil。
GameSession.SAVE_VERSION = 4
GameSession.MAX_HISTORY = 100

function GameSession.New()
    local self = setmetatable({}, GameSession)
    self:Reset()
    return self
end

--- 初始化默认值（测试用，不代表正式游戏数值）
function GameSession:Reset()
    self.saveVersion = GameSession.SAVE_VERSION
    self.currentState = "MAIN_MENU"
    self.currentStoryNode = nil
    self.currentCommandIndex = nil
    self.storyCallStack = nil
    self.storySourceState = nil
    self.storyPausedAfterEnter = false
    self.storyPausedInState = nil
    self.storyOuterReturnPending = false
    self.storyOuterNode = nil
    self.storyOuterIndex = nil
    self.storyOuterSource = nil
    self.storyOuterFrames = nil
    self.pendingStoryUI = nil
    self.currentBackgroundId = nil
    self.maxHp = 100
    self.hp = 100
    self.maxSp = 100
    self.sp = 100
    self.flags = {}
    self.archiveRevision = 0
    self.investigatedTargets = {}
    self.readDialogues = {}
    self.dialogueHistory = {}
    self.playTime = 0.0
    self.inventory = {}
    self.inventoryVersion = InventoryModel.INVENTORY_SAVE_VERSION
    self.currentBattle = nil
end

--- 开始新游戏（测试默认值）
function GameSession:NewGame()
    self:Reset()
    self.currentState = "STORY" -- 玩法子状态；上位进行中判定由 StateStack.IN_GAME 负责
    self.currentStoryNode = "intro"
end

---@param key string
---@return boolean
function GameSession:GetFlag(key)
    return self.flags[key] == true
end

---@param key string
---@param value boolean
function GameSession:SetFlag(key, value)
    self:SetFlagValue(key, value ~= false)
end

--- 设置 flag 原始值（支持 boolean / number / string，剧情 condition 数值比较用）
---@param key string
---@param value any
function GameSession:SetFlagValue(key, value)
    if self.flags[key] ~= value then self.archiveRevision = (self.archiveRevision or 0) + 1 end
    self.flags[key] = value
    ArchiveProgress.Sync(self)
end

--- 读取 flag 原始值（未设置返回 nil）
---@param key string
---@return any
function GameSession:GetFlagValue(key)
    return self.flags[key]
end

---@param targetId string
---@return boolean
function GameSession:IsTargetInvestigated(targetId)
    for _, id in ipairs(self.investigatedTargets) do
        if id == targetId then
            return true
        end
    end
    return false
end

---@param targetId string
function GameSession:MarkTargetInvestigated(targetId)
    if not self:IsTargetInvestigated(targetId) then
        table.insert(self.investigatedTargets, targetId)
        ArchiveProgress.Sync(self)
    end
end

---@param dialogueId string
---@return boolean
function GameSession:IsDialogueRead(dialogueId)
    for _, id in ipairs(self.readDialogues) do
        if id == dialogueId then
            return true
        end
    end
    return false
end

---@param dialogueId string
function GameSession:MarkDialogueRead(dialogueId)
    if not self:IsDialogueRead(dialogueId) then
        table.insert(self.readDialogues, dialogueId)
    end
end

--- 追加一条对话历史（旁白/对白/内心独白；内部指令不记录）。
--- 只保留最近 MAX_HISTORY 条；复用本结构随存档持久化，不另建历史存档。
---@param lineType string narration/say/thought（旧类型 dialogue/monologue 同样记录）
---@param speaker string|nil
---@param text string
function GameSession:PushDialogueHistory(lineType, speaker, text)
    table.insert(self.dialogueHistory, { type = lineType, speaker = speaker, text = text })
    while #self.dialogueHistory > GameSession.MAX_HISTORY do
        table.remove(self.dialogueHistory, 1)
    end
end

---@return table[]
function GameSession:GetDialogueHistory()
    return self.dialogueHistory
end

--- 设置当前 HP（自动钳制在 0 ~ maxHp）
---@param value number
function GameSession:SetHp(value)
    self.hp = math.max(0, math.min(self.maxHp, value))
end

--- 设置当前 SP（自动钳制在 0 ~ maxSp）
---@param value number
function GameSession:SetSp(value)
    self.sp = math.max(0, math.min(self.maxSp, value))
end

--- 应用可被完整休息解除的临时上限惩罚。实际扣减值写入 flags，因而无需新增
--- 存档对象或 UI 依赖；同 id 重复调用不会叠加。
---@param penaltyId string
---@param maxHpLossPercent number
---@param maxSpLossPercent number
---@return boolean applied
function GameSession:ApplyTemporaryMaxPenalty(penaltyId, maxHpLossPercent, maxSpLossPercent)
    local prefix = "temporary_max_penalty_" .. tostring(penaltyId)
    if self:GetFlag(prefix .. "_active") then return false end
    local hpLoss = math.max(0, math.floor(self.maxHp * (maxHpLossPercent or 0) + 0.5))
    local spLoss = math.max(0, math.floor(self.maxSp * (maxSpLossPercent or 0) + 0.5))
    self:SetFlag(prefix .. "_active", true)
    self:SetFlagValue(prefix .. "_hp_loss", hpLoss)
    self:SetFlagValue(prefix .. "_sp_loss", spLoss)
    self.maxHp = math.max(1, self.maxHp - hpLoss)
    self.maxSp = math.max(1, self.maxSp - spLoss)
    self:SetHp(self.hp)
    self:SetSp(self.sp)
    return true
end

--- 清除全部临时上限惩罚。调用方决定恢复当前值还是只恢复上限。
---@return integer clearedCount
function GameSession:ClearTemporaryMaxPenalties()
    local prefix = "temporary_max_penalty_"
    local suffix = "_active"
    local ids = {}
    for key, value in pairs(self.flags) do
        if value == true and key:sub(1, #prefix) == prefix and key:sub(-#suffix) == suffix then
            ids[#ids + 1] = key:sub(#prefix + 1, #key - #suffix)
        end
    end
    for _, penaltyId in ipairs(ids) do
        local base = prefix .. penaltyId
        local hpLoss = tonumber(self:GetFlagValue(base .. "_hp_loss")) or 0
        local spLoss = tonumber(self:GetFlagValue(base .. "_sp_loss")) or 0
        self.maxHp = self.maxHp + hpLoss
        self.maxSp = self.maxSp + spLoss
        self.flags[base .. "_active"] = nil
        self.flags[base .. "_hp_loss"] = nil
        self.flags[base .. "_sp_loss"] = nil
    end
    self:SetHp(self.hp)
    self:SetSp(self.sp)
    return #ids
end

--- 序列化为纯数据表（可安全写入存档）。
--- 只保存稳定数据：剧情进度保存为「下一条待执行指令」位置（安全完成点），
--- 不保存逐字动画进度 / UI 节点 / 回调对象。
---@return table
function GameSession:ToSaveData()
    return {
        saveVersion = self.saveVersion,
        currentState = self.currentState,
        currentStoryNode = self.currentStoryNode,
        currentCommandIndex = self.currentCommandIndex,
        storyCallStack = self.storyCallStack,
        storySourceState = self.storySourceState,
        storyPausedAfterEnter = self.storyPausedAfterEnter,
        storyPausedInState = self.storyPausedInState,
        storyOuterReturnPending = self.storyOuterReturnPending,
        storyOuterNode = self.storyOuterNode,
        storyOuterIndex = self.storyOuterIndex,
        storyOuterSource = self.storyOuterSource,
        storyOuterFrames = self.storyOuterFrames,
        pendingStoryUI = self.pendingStoryUI,
        currentBackgroundId = self.currentBackgroundId,
        maxHp = self.maxHp,
        hp = self.hp,
        maxSp = self.maxSp,
        sp = self.sp,
        flags = self.flags,
        investigatedTargets = self.investigatedTargets,
        readDialogues = self.readDialogues,
        dialogueHistory = self.dialogueHistory,
        playTime = self.playTime,
        inventory = self.inventory,
        inventoryVersion = self.inventoryVersion,
        currentBattle = self.currentBattle,
    }
end

--- 从存档数据恢复进度（兼容 v1/v2：缺少新增字段的旧存档按默认值恢复；
--- v3 新增背包字段，旧存档无 inventory 时自动使用空背包）
---@param data table
---@return boolean ok, string|nil err
function GameSession:RestoreFromSaveData(data)
    if type(data) ~= "table" then
        return false, "存档数据格式错误"
    end
    self:Reset()
    self.saveVersion = type(data.saveVersion) == "number" and data.saveVersion or GameSession.SAVE_VERSION
    self.currentState = type(data.currentState) == "string" and data.currentState or "MAIN_MENU"
    self.currentStoryNode = type(data.currentStoryNode) == "string" and data.currentStoryNode or nil
    self.currentCommandIndex = type(data.currentCommandIndex) == "number" and data.currentCommandIndex or nil
    self.storyCallStack = type(data.storyCallStack) == "table" and data.storyCallStack or nil
    self.storySourceState = type(data.storySourceState) == "string" and data.storySourceState or nil
    self.storyPausedAfterEnter = data.storyPausedAfterEnter == true
    self.storyPausedInState = type(data.storyPausedInState) == "string" and data.storyPausedInState or nil
    self.storyOuterReturnPending = data.storyOuterReturnPending == true
    self.storyOuterNode = type(data.storyOuterNode) == "string" and data.storyOuterNode or nil
    self.storyOuterIndex = type(data.storyOuterIndex) == "number" and data.storyOuterIndex or nil
    self.storyOuterSource = type(data.storyOuterSource) == "string" and data.storyOuterSource or nil
    self.storyOuterFrames = type(data.storyOuterFrames) == "table" and data.storyOuterFrames or nil
    self.pendingStoryUI = type(data.pendingStoryUI) == "string" and data.pendingStoryUI or nil
    self.currentBackgroundId = type(data.currentBackgroundId) == "string" and data.currentBackgroundId or nil
    self.maxHp = type(data.maxHp) == "number" and data.maxHp > 0 and data.maxHp or 100
    self.hp = type(data.hp) == "number" and data.hp or 100
    self.maxSp = type(data.maxSp) == "number" and data.maxSp > 0 and data.maxSp or 100
    self.sp = type(data.sp) == "number" and data.sp or 100
    self:SetHp(self.hp)
    self:SetSp(self.sp)
    self.flags = type(data.flags) == "table" and data.flags or {}
    self.investigatedTargets = type(data.investigatedTargets) == "table" and data.investigatedTargets or {}
    self.readDialogues = type(data.readDialogues) == "table" and data.readDialogues or {}
    self.dialogueHistory = type(data.dialogueHistory) == "table" and data.dialogueHistory or {}
    self.playTime = type(data.playTime) == "number" and data.playTime or 0.0
    -- 背包（v3 新增）：旧存档无此字段 → 空背包；非法条目由校验器过滤
    -- （未知物品 / 负数 / 零 / 超堆叠上限 / 重复 / 超容量一律安全丢弃）
    self.inventory = InventoryModel.ValidateSavedSlots(data.inventory)
    self.inventoryVersion = type(data.inventoryVersion) == "number"
        and data.inventoryVersion or InventoryModel.INVENTORY_SAVE_VERSION
    self.currentBattle = type(data.currentBattle) == "table" and data.currentBattle or nil
    ArchiveProgress.Sync(self) -- 兼容旧存档中仅有调查记录或剧情旗标的收录进度。
    return true, nil
end

return GameSession
