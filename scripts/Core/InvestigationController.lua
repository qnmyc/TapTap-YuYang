-- ============================================================================
-- InvestigationController：静态调查流程（纯数据/逻辑，无 UI）
-- 职责：读取调查目标数据、记录调查状态、返回首次/重复调查剧情节点、
--       判断必要调查是否完成。
-- 未来 EXPLORATION 状态可复用本模块：由角色靠近物体后触发调查，
-- 调查数据本身无需重写。
-- ============================================================================

local InvData = require("Data/TestInvestigationData")

local InvestigationController = {}
InvestigationController.__index = InvestigationController
---@class InvestigationController
---@param app table
---@return table
function InvestigationController.New(app)
    local self = setmetatable({}, InvestigationController)
    self.app = app
    self.data_ = InvData
    return self
end

--- 获取全部调查目标（通用结构，见 Data/TestInvestigationData.lua）
---@return table[]
function InvestigationController:GetTargets()
    return self.data_.targets
end

---@param targetId string
---@return table|nil target
function InvestigationController:GetTarget(targetId)
    for _, target in ipairs(self.data_.targets) do
        if target.id == targetId then
            return target
        end
    end
    return nil
end

--- 执行一次调查。返回应播放的剧情节点 id。
--- 首次调查：记录目标 + 设置 setFlag + 记录台词 → 返回 firstDialogueId
--- 重复调查：记录台词 → 返回 repeatDialogueId
---@param targetId string
---@return string|nil nodeId
function InvestigationController:Investigate(targetId)
    local session = self.app:GetSession()
    local target = self:GetTarget(targetId)
    if not target or not session then
        return nil
    end
    if session:IsTargetInvestigated(targetId) then
        session:MarkDialogueRead(target.repeatDialogueId)
        print("[Investigation] " .. targetId .. " 重复调查 → " .. target.repeatDialogueId)
        return target.repeatDialogueId
    end
    session:MarkTargetInvestigated(targetId)
    if target.setFlag then
        session:SetFlag(target.setFlag, true)
    end
    session:MarkDialogueRead(target.firstDialogueId)
    print("[Investigation] " .. targetId .. " 首次调查 → " .. target.firstDialogueId)
    return target.firstDialogueId
end

--- 判断所有必要目标是否已（首次）调查。
--- 与 IsFlowComplete 不同：不要求重复调查文本已读，只要求首次调查完成。
--- 用于数据驱动剧情系统判定外层剧情恢复条件。
---@return boolean
function InvestigationController:AreRequiredInvestigated()
    local session = self.app:GetSession()
    if not session then
        return false
    end
    for _, target in ipairs(self.data_.targets) do
        if target.isRequired and not session:IsTargetInvestigated(target.id) then
            return false
        end
    end
    return true
end

--- 判断必要调查是否完成（按数据文件中的 completionRule 计算）
---@return boolean
function InvestigationController:IsFlowComplete()
    local session = self.app:GetSession()
    if not session then
        return false
    end
    local rule = self.data_.completionRule or {}
    for _, target in ipairs(self.data_.targets) do
        if target.isRequired then
            if not session:IsTargetInvestigated(target.id) then
                return false
            end
            if rule.requireRepeatRead and not session:IsDialogueRead(target.repeatDialogueId) then
                return false
            end
        end
    end
    return true
end

return InvestigationController
