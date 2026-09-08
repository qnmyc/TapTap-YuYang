-- 当前版本仅开放第一章；后续章节源文件保留，开放时关闭此开关。
local M = { enabled = true }

function M.IsHiddenChapter(id)
    local chapter = type(id) == "string" and tonumber(id:match("^ch(%d+)")) or nil
    return M.enabled and chapter ~= nil and chapter > 1
end

function M.IsEndingSession(session)
    return M.enabled and (session:GetFlag("ch01_act1_complete")
        or M.IsHiddenChapter(session.currentStoryNode)
        or M.IsHiddenChapter(session:GetFlagValue("current_scene")))
end

-- 在聚合层替换末尾节点，避免修改由 TXT 生成的剧情文件。
function M.Apply(data)
    if not M.enabled then return end
    for _, id in ipairs({
        "ch01_nextday_complete_banner", "ch01_nextday_end",
        "ch01_nextday_idle", "ch01_nextday_go_school", "ch01_nextday_look",
    }) do
        data.nodes[id] = {
            id = id,
            cmds = { { type = "end", mode = "state", state = "TO_BE_CONTINUED" } },
        }
    end
end

return M
