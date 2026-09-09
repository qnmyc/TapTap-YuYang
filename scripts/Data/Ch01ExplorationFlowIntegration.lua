-- 第一章空间探索适配层：只覆盖由 TXT 生成数据与自由移动场景之间的衔接，
-- 避免重新生成剧情文件时丢失门控；正文台词仍由生成数据承载。
local M = {}

function M.ApplyRoom(data)
    local nodes = data.nodes
    local function finish()
        return { type = "end", mode = "state", state = "EXPLORATION" }
    end

    -- 房间里的选择只提示空间目标，不再替玩家切换场景；真正离开统一走房门。
    nodes.ch01_room_choice = {
        id = "ch01_room_choice",
        cmds = { { type = "choice", options = {
            { id = "opt_leave_room", text = "去房门口看看", ["goto"] = "ch01_room_door_hint" },
            { id = "opt_stay_room", text = "先留在屋里", ["goto"] = "ch01_room_choose_stay" },
        } } },
    }
    nodes.ch01_room_door_hint = {
        id = "ch01_room_door_hint",
        cmds = {
            { type = "thought", speaker = "赵叶", text = "要下楼，就从房门出去。" },
            finish(),
        },
    }
    nodes.ch01_room_exit = {
        id = "ch01_room_exit",
        cmds = {
            { type = "set_flag", key = "ch01_room_choice_done", value = true },
            { type = "goto", node = "ch01_corr_enter" },
        },
    }
end

function M.Apply(data)
    local nodes = data.nodes
    local function node(id, cmds)
        nodes[id] = { id = id, cmds = cmds }
    end
    local function finish()
        return { type = "end", mode = "state", state = "EXPLORATION" }
    end

    -- 楼道导航不再直接传送到车棚。选项只给空间方向，实际换场统一走电梯、
    -- 邮箱区与场景边缘，避免绕过两封信、游魂和黄符事件。
    node("ch01_corr_idle", {
        { type = "choice", options = {
            { id = "opt_to_mailbox", text = "乘电梯去一楼邮箱", ["goto"] = "ch01_corr_mailbox_hint" },
            { id = "opt_stay_corr", text = "在楼道里再看看", ["goto"] = "ch01_corr_stay" },
        } },
    })
    node("ch01_corr_mailbox_hint", {
        { type = "thought", speaker = "赵叶", text = "邮箱在一楼。先乘楼道中央的电梯下去看看。" },
        finish(),
    })

    -- 周大伟的空间交互不能越过夹层主线。取得纸角前只提示先找铁盒；
    -- 取得后才进入原有五问菜单。
    node("ch01_zhou_interact", {
        { type = "condition", flag = "ch01_loft_scrap_taken", op = "is_true",
          then_goto = "ch01_zhou_menu_intro", else_goto = "ch01_zhou_wait_for_scrap" },
    })
    node("ch01_zhou_wait_for_scrap", {
        { type = "say", speaker = "周大伟", text = "先去夹层看看左边那个旧铁盒。信和钱原本都藏在那里。" },
        finish(),
    })

    -- 邮箱是一次性主线调查；完成后再次查看仍有明确反馈，不留下无响应热点。
    node("ch01_corr_mailbox_repeat", {
        { type = "thought", speaker = "赵叶", text = "两封信已经收好了。这里没有别的东西。" },
        finish(),
    })

    -- 空地右侧现在允许原路返回邮箱区，因此同步修正文案，不再宣称所有退路
    -- 都被封死；左侧通往车棚仍是当前主线方向。
    local sealed = nodes.ch01_shed_sealed
    if sealed and sealed.cmds and sealed.cmds[2] then
        sealed.cmds[2].text = "赵叶试着绕向外侧，却被无形的东西堵住。身后的楼道还能原路返回，真正通往外面的路却只剩废车棚方向。"
    end
    local sealedThought = nodes.ch01_shed_sealed_02
    if sealedThought and sealedThought.cmds and sealedThought.cmds[1] then
        sealedThought.cmds[1].text = "外面的路还是出不去……先去车棚看看。至少楼道还能原路返回。"
    end
end

return M
