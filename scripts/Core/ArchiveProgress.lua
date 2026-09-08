-- 将剧情/调查条件固化为存档内的收录标记；不保存 UI 对象，也不重复添加条目。
local Lore = require("Data/LoreBookData")
local Clues = require("Data/ClueNotebookData")
local M = {}
local function any(values, predicate)
    for _,value in ipairs(values or {}) do if predicate(value) then return true end end
    return false
end
---@param session any
function M.Sync(session)
    local flags=session.flags
    local changed=false
    local function record(key)
        if flags[key]~=true then flags[key]=true; changed=true end
    end
    for _,entry in ipairs(Clues.entries) do
        if entry.unlockTarget and session:IsTargetInvestigated(entry.unlockTarget) then
            record("clue_"..entry.id)
        end
    end
    for _,rawEntry in ipairs(Lore.entries) do
        local entry=rawEntry --[[@as any]]
        if entry.defaultUnlocked or any(entry.unlockAnyFlags,function(key)
            local v=flags[key]; return v~=nil and v~=false and v~=0
        end) or any(entry.unlockAnyTargets,function(id) return session:IsTargetInvestigated(id) end)
        or any(entry.unlockAnyScenes,function(id) return flags.current_scene==id end) then
            record("lore_"..entry.id)
        end
    end
    if changed then session.archiveRevision=(session.archiveRevision or 0)+1 end
end
return M
