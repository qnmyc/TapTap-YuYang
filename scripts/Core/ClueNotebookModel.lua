local Data = require("Data/ClueNotebookData")
local Registry = require("Data/StoryRegistry")

---@class ClueNotebookModel
---@field session_ any
---@field chapter_ string|number
---@field caseIndex_ integer
---@field selected_ table<string, boolean>
---@field selectionOrder_ string[]
local ClueNotebookModel = {}
ClueNotebookModel.__index = ClueNotebookModel

---@param session GameSession
---@return ClueNotebookModel
function ClueNotebookModel.New(session)
    ---@type ClueNotebookModel
    local self = setmetatable({}, ClueNotebookModel)
    self.session_ = session
    self.chapter_ = "all"
    self.caseIndex_ = 1
    self.selected_ = {}
    self.selectionOrder_ = {}
    return self
end

function ClueNotebookModel:IsUnlocked(clueId)
    local entry = Data.byId[clueId]
    if not entry then return false end
    if self.session_:GetFlag("clue_" .. clueId) then return true end
    if entry.unlockTarget and self.session_:IsTargetInvestigated(entry.unlockTarget) then return true end
    return false
end

function ClueNotebookModel:ToViewItem(entry)
    local def = Registry.clues[entry.id]
    local unlocked = self:IsUnlocked(entry.id)
    return { id=entry.id, title=unlocked and (def and def.title or entry.id) or nil,
        chapter=entry.chapter, kind=entry.kind, source=unlocked and entry.source or nil,
        summary=unlocked and entry.summary or nil, storyOrder=entry.storyOrder,
        unlocked=unlocked, selected=self.selected_[entry.id] == true }
end

function ClueNotebookModel:GetEntries(kind)
    local result = {}
    for _, entry in ipairs(Data.entries) do
        local chapterMatches = self.chapter_ == "all" or entry.chapter == self.chapter_
        if entry.kind == kind and chapterMatches then result[#result + 1] = self:ToViewItem(entry) end
    end
    return result
end

function ClueNotebookModel:SetChapter(chapter) self.chapter_ = chapter or "all"; self:ClearSelection() end
function ClueNotebookModel:GetChapter() return self.chapter_ end
function ClueNotebookModel:GetChapters() return Data.chapters end
function ClueNotebookModel:GetCase() return Data.cases[self.caseIndex_] end
function ClueNotebookModel:GetCases() return Data.cases end
function ClueNotebookModel:SetCaseIndex(index)
    if index >= 1 and index <= #Data.cases then self.caseIndex_ = index; self:ClearSelection() end
end
function ClueNotebookModel:GetCaseIndex() return self.caseIndex_ end

function ClueNotebookModel:IsCaseAvailable(caseDef)
    caseDef = caseDef or self:GetCase()
    for _, clueId in ipairs(caseDef.required) do if not self:IsUnlocked(clueId) then return false end end
    return true
end

local function ProgressKey(caseId) return "notebook_reasoning_" .. caseId .. "_step" end
local function CompleteKey(caseId) return "notebook_reasoning_" .. caseId .. "_complete" end

function ClueNotebookModel:GetProgress(caseDef)
    caseDef = caseDef or self:GetCase()
    local raw = self.session_:GetFlagValue(ProgressKey(caseDef.id))
    local value = type(raw) == "number" and math.floor(raw) or 0
    return math.max(0, math.min(#caseDef.steps, value))
end
function ClueNotebookModel:IsComplete(caseDef)
    caseDef = caseDef or self:GetCase()
    return self.session_:GetFlag(CompleteKey(caseDef.id)) or self:GetProgress(caseDef) >= #caseDef.steps
end
function ClueNotebookModel:GetCurrentStep()
    local caseDef = self:GetCase()
    if self:IsComplete(caseDef) then return nil end
    return caseDef.steps[self:GetProgress(caseDef) + 1]
end

function ClueNotebookModel:ToggleSelection(clueId)
    if not self:IsCaseAvailable() then return false, "当前案件的必要线索尚未收齐" end
    if not self:IsUnlocked(clueId) then return false, "这条记录尚未在剧情中获得" end
    local caseDef, inPool = self:GetCase(), false
    for _, id in ipairs(caseDef.pool) do if id == clueId then inPool = true; break end end
    if not inPool then return false, "这条记录不属于当前推理案件" end
    if self.selected_[clueId] then
        self.selected_[clueId] = nil
        for i, id in ipairs(self.selectionOrder_) do if id == clueId then table.remove(self.selectionOrder_, i); break end end
        return true, "已取消端点"
    end
    local step = self:GetCurrentStep()
    if not step then return false, "本案已经完成" end
    if #self.selectionOrder_ >= #step.members then return false, "本轮需要选择 " .. tostring(#step.members) .. " 条记录" end
    self.selected_[clueId] = true
    self.selectionOrder_[#self.selectionOrder_ + 1] = clueId
    return true, "已选择 " .. tostring(#self.selectionOrder_) .. "/" .. tostring(#step.members)
end

function ClueNotebookModel:ClearSelection() self.selected_ = {}; self.selectionOrder_ = {} end
function ClueNotebookModel:GetSelectedIds()
    local result = {}; for i, id in ipairs(self.selectionOrder_) do result[i] = id end; return result
end

local function SameMembers(selected, expected)
    if #selected ~= #expected then return false end
    local set = {}; for _, id in ipairs(selected) do set[id] = true end
    for _, id in ipairs(expected) do if not set[id] then return false end end
    return true
end

function ClueNotebookModel:Submit()
    local caseDef = self:GetCase()
    if not self:IsCaseAvailable(caseDef) then return {ok=false, message="必要线索尚未收齐", completed=false} end
    local step = self:GetCurrentStep()
    if not step then return {ok=true, message=caseDef.conclusion, completed=true} end
    if #self.selectionOrder_ ~= #step.members then
        return {ok=false, message="请先选满本轮的 " .. tostring(#step.members) .. " 条记录", completed=false}
    end
    if not SameMembers(self.selectionOrder_, step.members) then
        self:ClearSelection()
        return {ok=false, message="因果无法闭合。线索仍然互相矛盾，请重新连接。", completed=false}
    end
    local progress = self:GetProgress(caseDef) + 1
    self.session_:SetFlagValue(ProgressKey(caseDef.id), progress)
    local completed = progress >= #caseDef.steps
    if completed then self.session_:SetFlag(CompleteKey(caseDef.id), true) end
    self:ClearSelection()
    return {ok=true, message=completed and (step.result .. "\n\n" .. caseDef.conclusion) or step.result, completed=completed}
end

function ClueNotebookModel:GetUnlockedCounts()
    local unlocked = 0
    for _, entry in ipairs(Data.entries) do if self:IsUnlocked(entry.id) then unlocked = unlocked + 1 end end
    return unlocked, #Data.entries
end

return ClueNotebookModel
