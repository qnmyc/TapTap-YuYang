-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/对话(1).txt
-- 章节: ch01
-- 生成时间: 2026-09-06 00:52:14
-- ============================================================================

local M = {}

M.chapter = "ch01"
M.source_file = "docs/对话(1).txt"
M.ENTRY_NODE = "ch01_nightmare_01"

M.nodes = {}

M.nodes["ch01_nightmare_01"] = {
    cmds = {
            {
                text = "黑暗中，赵叶被两双手死死扣住脸，黄符缠住嘴巴，四周画满扭曲诡异的符号。",
                type = "narration",
            },
            {
                node = "ch01_nightmare_02",
                type = "goto",
            },
        },
    id = "ch01_nightmare_01",
}

M.nodes["ch01_nightmare_02"] = {
    cmds = {
            {
                speaker = "空灵之声",
                text = "积善之家，必有余庆；积不善之家，必有余殃……",
                type = "say",
            },
            {
                node = "ch01_nightmare_03",
                type = "goto",
            },
        },
    id = "ch01_nightmare_02",
}

M.nodes["ch01_nightmare_03"] = {
    cmds = {
            {
                text = "一只手掌缓缓握成拳头，向两侧猛然拉开。赵叶的肩膀随之扭曲，绽开的血肉如同莲花般翻卷，花瓣上沾满暗红血污。",
                type = "narration",
            },
            {
                node = "ch01_wake_01",
                type = "goto",
            },
        },
    id = "ch01_nightmare_03",
}

M.nodes["ch01_wake_01"] = {
    cmds = {
            {
                text = "赵叶猛然从梦中惊醒。窗外月光惨淡，苍白地铺在出租屋的地板上。沙发旁的矮桌上，搁着一本合拢的笔记本。",
                type = "narration",
            },
            {
                node = "ch01_wake_02",
                type = "goto",
            },
        },
    id = "ch01_wake_01",
}

M.nodes["ch01_wake_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "又来了……已经记不清第几次了。",
                type = "thought",
            },
            {
                node = "ch01_message_01",
                type = "goto",
            },
        },
    id = "ch01_wake_02",
}

M.nodes["ch01_message_01"] = {
    cmds = {
            {
                text = "心脏剧烈跳动，呼吸急促而沉重。手机突然震动，屏幕亮起——一条消息跃入眼帘。",
                type = "narration",
            },
            {
                node = "ch01_message_02",
                type = "goto",
            },
        },
    id = "ch01_message_01",
}

M.nodes["ch01_message_02"] = {
    cmds = {
            {
                anonymous = true,
                requireConfirm = true,
                text = "我们一直在看着你。",
                type = "show_phone",
            },
            {
                node = "ch01_tutorial_sp",
                type = "goto",
            },
        },
    id = "ch01_message_02",
}

M.nodes["ch01_tutorial_sp"] = {
    cmds = {
            {
                mode = "modal",
                text = "【系统教程·灵力】灵力是你的精神力量与生命能量的混合体。它用于：开启阴阳眼、绘制符纸、布置符阵、抵抗精神侵蚀。\n遭遇恐怖场景或使用禁术时，灵力会被额外消耗。灵力越低，对精神侵蚀的抵抗能力越弱。\n在安全屋打坐可完全恢复灵力。",
                type = "system_message",
            },
            {
                node = "ch01_calm_01",
                type = "goto",
            },
        },
    id = "ch01_tutorial_sp",
}

M.nodes["ch01_calm_01"] = {
    cmds = {
            {
                text = "他按住突突直跳的太阳穴，深呼吸了两次。",
                type = "narration",
            },
            {
                node = "ch01_decide_01",
                type = "goto",
            },
        },
    id = "ch01_calm_01",
}

M.nodes["ch01_decide_01"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……先下楼看看吧。万一是只孤魂野鬼，超度了也能积点功德。",
                type = "thought",
            },
            {
                node = "ch01_checkpoint_01",
                type = "goto",
            },
        },
    id = "ch01_decide_01",
}

M.nodes["ch01_checkpoint_01"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch01_enter_room",
                type = "goto",
            },
        },
    id = "ch01_checkpoint_01",
}

M.nodes["ch01_enter_room"] = {
    cmds = {
            {
                scene = "ch01_rental_room",
                type = "set_scene",
            },
            {
                node = "ch01_enter_room_end",
                type = "goto",
            },
        },
    id = "ch01_enter_room",
}

M.nodes["ch01_enter_room_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_enter_room_end",
}

return M

