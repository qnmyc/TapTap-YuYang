-- 邮箱区原画与第一章剧情节点同步；在生成数据注册前应用。
local M = {}
function M.Apply(data)
    local function stage(nodeId, value)
        local cmds = data.nodes[nodeId].cmds
        for i = 3, 1, -1 do
            table.insert(cmds, 1, { type = "set_flag", key = "ch01_mailbox_ghost_" .. i, value = i == value })
        end
    end
    stage("ch01_corr_surround_01", 1)
    stage("ch01_corr_surround_04", 2)
    stage("ch01_talisman_win", 3)
    -- 从检查点重试时恢复第二阶段；杀敌后的残骸留在邮箱区，不带到其他场景。
    stage("ch01_talisman_choice", 2)
    table.insert(data.nodes.ch01_corr_surround_01.cmds, 1,
        { type = "set_scene", scene = "ch01_mailbox_landing" })
    table.insert(data.nodes.ch01_corr_letter_01_item.cmds, 1,
        { type = "give_item", item_id = "mailbox_envelopes" })
end
return M
