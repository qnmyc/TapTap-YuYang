local Data = require("Data/LoreBookData")

---@class LoreBookModel
---@field session_ any
---@field spreadIndex_ integer
local LoreBookModel = {}
LoreBookModel.__index = LoreBookModel

---@param session any
---@return LoreBookModel
function LoreBookModel.New(session)
    ---@type LoreBookModel
    local self = setmetatable({}, LoreBookModel)
    self.session_ = session
    self.spreadIndex_ = 1
    return self
end

---@param values string[]|nil
---@param predicate fun(value:string):boolean
---@return boolean
local function Any(values, predicate)
    for _, value in ipairs(values or {}) do
        if predicate(value) then return true end
    end
    return false
end

---@param entry table
---@return boolean
function LoreBookModel:IsUnlocked(entry)
    if entry.defaultUnlocked then return true end
    if self.session_:GetFlagValue("lore_" .. entry.id) == true then return true end
    if Any(entry.unlockAnyFlags, function(flag)
        local value = self.session_:GetFlagValue(flag)
        return value ~= nil and value ~= false and value ~= 0
    end) then return true end
    if Any(entry.unlockAnyTargets, function(target)
        return self.session_:IsTargetInvestigated(target)
    end) then return true end
    local currentScene = self.session_:GetFlagValue("current_scene")
    if Any(entry.unlockAnyScenes, function(scene)
        return currentScene == scene
    end) then return true end
    return false
end

---@param entry table|nil
---@return table|nil
function LoreBookModel:ToViewItem(entry)
    if not entry then return nil end
    local unlocked = self:IsUnlocked(entry)
    return {
        id = entry.id,
        chapter = entry.chapter,
        storyOrder = entry.storyOrder,
        unlocked = unlocked,
        title = unlocked and entry.title or nil,
        content = unlocked and entry.content or nil,
    }
end

---@return integer
function LoreBookModel:GetSpreadCount()
    return math.ceil(#Data.entries / 2)
end

---@return integer
function LoreBookModel:GetSpreadIndex()
    return self.spreadIndex_
end

---@return table|nil, table|nil
function LoreBookModel:GetCurrentPages()
    local leftIndex = (self.spreadIndex_ - 1) * 2 + 1
    return self:ToViewItem(Data.entries[leftIndex]), self:ToViewItem(Data.entries[leftIndex + 1])
end

---@return boolean
function LoreBookModel:CanGoPrevious()
    return self.spreadIndex_ > 1
end

---@return boolean
function LoreBookModel:CanGoNext()
    return self.spreadIndex_ < self:GetSpreadCount()
end

---@return boolean
function LoreBookModel:Previous()
    if not self:CanGoPrevious() then return false end
    self.spreadIndex_ = self.spreadIndex_ - 1
    return true
end

---@return boolean
function LoreBookModel:Next()
    if not self:CanGoNext() then return false end
    self.spreadIndex_ = self.spreadIndex_ + 1
    return true
end

---@return integer, integer
function LoreBookModel:GetUnlockedCounts()
    local unlocked = 0
    for _, entry in ipairs(Data.entries) do
        if self:IsUnlocked(entry) then unlocked = unlocked + 1 end
    end
    return unlocked, #Data.entries
end

return LoreBookModel
