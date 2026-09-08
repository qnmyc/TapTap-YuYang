-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/对话(1).txt
-- 章节: ch01
-- 生成时间: 2026-09-06 00:52:15
-- ============================================================================

local M = {}

M.chapter = "ch01"
M.source_file = "docs/对话(1).txt"
M.ENTRY_NODE = "ch01_room_idle"

M.nodes = {}

M.nodes["ch01_room_idle"] = {
    id = "ch01_room_idle",
    cmds = {
        { type = "condition", flag = "ch01_room_choice_done", op = "is_true", then_goto = "ch01_room_quiet" },
        { type = "goto", node = "ch01_room_choice" },
    },
}

M.nodes["ch01_room_choose_leave"] = {
    id = "ch01_room_choose_leave",
    cmds = {
        { type = "set_flag", key = "ch01_room_choice_done", value = true },
        { type = "goto", node = "ch01_corr_enter" },
    },
}

M.nodes["ch01_room_choose_stay"] = {
    id = "ch01_room_choose_stay",
    cmds = {
        { type = "set_flag", key = "ch01_room_choice_done", value = true },
        { type = "goto", node = "ch01_room_stay" },
    },
}

M.nodes["ch01_room_quiet"] = {
    id = "ch01_room_quiet",
    cmds = { { type = "end", mode = "state", state = "EXPLORATION" } },
}

M.nodes["ch01_room_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_room_choose_leave",
                            id = "opt_leave_room",
                            text = "推门下楼看看",
                        },
                        {
                            ["goto"] = "ch01_room_choose_stay",
                            id = "opt_stay_room",
                            text = "先留在屋里",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_room_choice",
}

M.nodes["ch01_room_stay"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "屋里就这三样东西，再看看也无妨。",
                type = "thought",
            },
            {
                node = "ch01_room_idle",
                type = "goto",
            },
        },
    id = "ch01_room_stay",
}

M.nodes["ch01_room_sofa_first"] = {
    cmds = {
            {
                text = "沙发：迷迷糊糊就睡过去了，可能是最近太累了。这沙发……睡得腰疼。",
                type = "narration",
            },
            {
                node = "ch01_room_sofa_repeat",
                type = "goto",
            },
        },
    id = "ch01_room_sofa_first",
}

M.nodes["ch01_room_sofa_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_room_sofa_repeat",
}

M.nodes["ch01_room_notebook_first"] = {
    cmds = {
            {
                text = "笔记本：最近几页几乎全是空白，只有零散几行字——「11月3日：超度一只游魂。灵力消耗正常。11月7日：无事。11月12日：隔壁大爷又在讲鬼故事。他说的那个『爬墙的东西』，听着不像编的。11月15日：今天什么都没有。」",
                type = "narration",
            },
            {
                node = "ch01_room_notebook_02",
                type = "goto",
            },
        },
    id = "ch01_room_notebook_first",
}

M.nodes["ch01_room_notebook_02"] = {
    cmds = {
            {
                text = "翻到最后一页，有一行被划掉的字，用力到纸都破了。勉强能辨认出几个字：「行疆旅社……黄静淑……解封术……」",
                type = "narration",
            },
            {
                node = "ch01_room_notebook_03",
                type = "goto",
            },
        },
    id = "ch01_room_notebook_02",
}

M.nodes["ch01_room_notebook_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "举报黄老师之后我就退队了。笔记本上没什么重要的东西。最近的事……不值得记。",
                type = "thought",
            },
            {
                node = "ch01_room_notebook_clue",
                type = "goto",
            },
        },
    id = "ch01_room_notebook_03",
}

M.nodes["ch01_room_notebook_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "notebook_words",
                title = "笔记本划掉的字",
                type = "give_clue",
            },
            {
                node = "ch01_room_notebook_repeat",
                type = "goto",
            },
        },
    id = "ch01_room_notebook_clue",
}

M.nodes["ch01_room_notebook_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_room_notebook_repeat",
}

M.nodes["ch01_room_candle_first"] = {
    cmds = {
            {
                text = "蜡烛：一截烧了一半的白蜡烛，烛泪凝在桌面上一小滩。",
                type = "narration",
            },
            {
                node = "ch01_room_candle_02",
                type = "goto",
            },
        },
    id = "ch01_room_candle_first",
}

M.nodes["ch01_room_candle_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "为了省电，准备把之前剩的蜡烛先用光。房东王大妈催租的时候，至少不能让她看见我连电费都交不起。",
                type = "thought",
            },
            {
                node = "ch01_room_candle_repeat",
                type = "goto",
            },
        },
    id = "ch01_room_candle_02",
}

M.nodes["ch01_room_candle_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_room_candle_repeat",
}

return M

