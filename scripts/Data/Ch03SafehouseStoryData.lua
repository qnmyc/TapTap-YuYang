-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch03
-- 生成时间: 2026-09-08 06:50:07
-- ============================================================================

local M = {}

M.chapter = "ch03"
M.source_file = "docs/story_原始文案_UTF8.txt"
M.ENTRY_NODE = "ch03_safehouse_enter"

M.nodes = {}

M.nodes["ch03_safehouse_enter"] = {
    cmds = {
            {
                text = "画面亮起。安全屋——赵叶的出租屋。时间：第二幕结束后的当晚。周愿安坐在沙发上，身上还披着赵叶那件过大的外套，低着头，手指在膝盖上无意识地敲着，节奏很稳，像在数什么。",
                type = "narration",
            },
            {
                node = "ch03_safehouse_enter_scene",
                type = "goto",
            },
        },
    id = "ch03_safehouse_enter",
}

M.nodes["ch03_safehouse_enter_scene"] = {
    cmds = {
            {
                scene = "ch03_safehouse",
                type = "set_scene",
            },
            {
                node = "ch03_safehouse_table",
                type = "goto",
            },
        },
    id = "ch03_safehouse_enter_scene",
}

M.nodes["ch03_safehouse_table"] = {
    cmds = {
            {
                text = "赵叶站在矮桌前，桌上摆着从市一中带回来的东西——魇祟锚点石刻（用破布包着）、爬壁鬼残片（封在黄符里）、周愿安的旧试卷、老孙的名片。他拿起那个封着爬壁鬼残片的黄符，放在手心。",
                type = "narration",
            },
            {
                node = "ch03_safehouse_fragment_sys",
                type = "goto",
            },
        },
    id = "ch03_safehouse_table",
}

M.nodes["ch03_safehouse_fragment_sys"] = {
    cmds = {
            {
                mode = "toast",
                text = "封存的爬壁鬼残片：回到安全屋后可以审讯它，询问来历和被驱赶的指令。审讯消耗灵力 15 点。",
                type = "system_message",
            },
            {
                node = "ch03_interrogate_choice",
                type = "goto",
            },
        },
    id = "ch03_safehouse_fragment_sys",
}

M.nodes["ch03_interrogate_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch03_interrogate_commit",
                            id = "opt_interrogate_now",
                            text = "审讯残片（消耗灵力15，获取信息）",
                        },
                        {
                            ["goto"] = "ch03_meditate",
                            id = "opt_meditate_first",
                            text = "先不审讯，打坐恢复灵力",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch03_interrogate_choice",
}

M.nodes["ch03_meditate"] = {
    cmds = {
            {
                action = "meditate",
                type = "safehouse",
            },
            {
                node = "ch03_meditate_02",
                type = "goto",
            },
        },
    id = "ch03_meditate",
}

M.nodes["ch03_meditate_02"] = {
    cmds = {
            {
                text = "赵叶闭上眼睛，呼吸逐渐平稳。右上角的蓝色条开始缓慢上涨，暗角逐渐消退。十秒后，灵力恢复到 100%。他睁开眼睛，窗外依然是那片惨淡的月光。",
                type = "narration",
            },
            {
                node = "ch03_interrogate_commit",
                type = "goto",
            },
        },
    id = "ch03_meditate_02",
}

M.nodes["ch03_interrogate_commit"] = {
    cmds = {
            {
                action = "interrogate_fragment",
                insufficient_node = "ch03_interrogate_choice",
                item_id = "sealed_wall_climber_fragment",
                sp_cost = 15,
                type = "safehouse",
            },
            {
                node = "ch03_interrogate_cast",
                type = "goto",
            },
        },
    id = "ch03_interrogate_commit",
}

M.nodes["ch03_interrogate_cast"] = {
    cmds = {
            {
                text = "赵叶将灵力注入黄符。黄符微微发亮，残片在符纸里扭动，发出细微的嘶嘶声。他的意识进入残片的记忆——碎片化的、不完整的画面。",
                type = "narration",
            },
            {
                node = "ch03_interrogate_vision1",
                type = "goto",
            },
        },
    id = "ch03_interrogate_cast",
}

M.nodes["ch03_interrogate_vision1"] = {
    cmds = {
            {
                text = "画面一：一只手在画符，符纹是暗红色的，和赵叶画的符同源，但更霸道。画符的人戴着帽子，看不清脸。",
                type = "narration",
            },
            {
                node = "ch03_interrogate_vision2",
                type = "goto",
            },
        },
    id = "ch03_interrogate_vision1",
}

M.nodes["ch03_interrogate_vision2"] = {
    cmds = {
            {
                text = "画面二：一个声音在说：「测试目标……周愿安……阴阳眼能力……标记完成……」",
                type = "narration",
            },
            {
                node = "ch03_interrogate_vision3",
                type = "goto",
            },
        },
    id = "ch03_interrogate_vision2",
}

M.nodes["ch03_interrogate_vision3"] = {
    cmds = {
            {
                text = "画面三：车棚的天花板，五只爬壁鬼被固定在上面，有人用禁术将它们「钉」在临死前的姿态里。",
                type = "narration",
            },
            {
                node = "ch03_interrogate_vision4",
                type = "goto",
            },
        },
    id = "ch03_interrogate_vision3",
}

M.nodes["ch03_interrogate_vision4"] = {
    cmds = {
            {
                text = "画面四：戴帽男子站在车棚外，通过远程符阵驱策鬼物。他的嘴里念着：「等待下一步指令……目标确认……」",
                type = "narration",
            },
            {
                node = "ch03_interrogate_done",
                type = "goto",
            },
        },
    id = "ch03_interrogate_vision4",
}

M.nodes["ch03_interrogate_done"] = {
    cmds = {
            {
                text = "赵叶睁开眼睛，黄符已经变成了灰白色，残片彻底消散了。",
                type = "narration",
            },
            {
                node = "ch03_interrogate_clue1",
                type = "goto",
            },
        },
    id = "ch03_interrogate_done",
}

M.nodes["ch03_interrogate_clue1"] = {
    cmds = {
            {
                action = "add",
                clue_id = "bjo_dinghun",
                title = "定魂傀儡",
                type = "give_clue",
            },
            {
                node = "ch03_interrogate_clue2",
                type = "goto",
            },
        },
    id = "ch03_interrogate_clue1",
}

M.nodes["ch03_interrogate_clue2"] = {
    cmds = {
            {
                action = "add",
                clue_id = "bjo_test_mark",
                title = "测试与标记周愿安",
                type = "give_clue",
            },
            {
                node = "ch03_interrogate_clue3",
                type = "goto",
            },
        },
    id = "ch03_interrogate_clue2",
}

M.nodes["ch03_interrogate_clue3"] = {
    cmds = {
            {
                action = "add",
                clue_id = "bjo_remote",
                title = "戴帽男子远程驱策",
                type = "give_clue",
            },
            {
                node = "ch03_interrogate_toast",
                type = "goto",
            },
        },
    id = "ch03_interrogate_clue3",
}

M.nodes["ch03_interrogate_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "审讯完成，获得三条信息碎片。灵力 -15。",
                type = "system_message",
            },
            {
                node = "ch03_interrogate_think",
                type = "goto",
            },
        },
    id = "ch03_interrogate_toast",
}

M.nodes["ch03_interrogate_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "测试目标……他们在测试愿安的阴阳眼。为什么？如果只是想杀她，直接派鬼物就行了，不需要测试。除非……他们想利用她。",
                type = "thought",
            },
            {
                node = "ch03_interrogate_look",
                type = "goto",
            },
        },
    id = "ch03_interrogate_think",
}

M.nodes["ch03_interrogate_look"] = {
    cmds = {
            {
                text = "他转过头，看向沙发上的周愿安。女孩还在敲手指，节奏没变。但赵叶注意到，她的耳朵微微动了一下——她在听。她太冷静了，一个刚被鬼物攻击的高中生，不该这么镇定。",
                type = "narration",
            },
            {
                node = "ch03_probe_start",
                type = "goto",
            },
        },
    id = "ch03_interrogate_look",
}

M.nodes["ch03_probe_start"] = {
    cmds = {
            {
                text = "赵叶把审讯结果在脑子里过了一遍，走到沙发旁边，在周愿安对面的椅子上坐下。两个人对视了几秒。赵叶先开口。",
                type = "narration",
            },
            {
                node = "ch03_probe_zy1",
                type = "goto",
            },
        },
    id = "ch03_probe_start",
}

M.nodes["ch03_probe_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "接下来你打算怎么办。",
                type = "say",
            },
            {
                node = "ch03_probe_ya1",
                type = "goto",
            },
        },
    id = "ch03_probe_zy1",
}

M.nodes["ch03_probe_ya1"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "跟你走。",
                type = "say",
            },
            {
                node = "ch03_probe_zy2",
                type = "goto",
            },
        },
    id = "ch03_probe_ya1",
}

M.nodes["ch03_probe_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你不怕？",
                type = "say",
            },
            {
                node = "ch03_probe_ya2",
                type = "goto",
            },
        },
    id = "ch03_probe_zy2",
}

M.nodes["ch03_probe_ya2"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "怕。但我妈说过，遇到这种事，跑和叫是猎物才会做的事。",
                type = "say",
            },
            {
                node = "ch03_probe_ya3",
                type = "goto",
            },
        },
    id = "ch03_probe_ya2",
}

M.nodes["ch03_probe_ya3"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我妈还留下过一些东西，不止那个护身符。她有一本笔记，藏在她以前住的地方。但我不敢去——我知道有人在盯着我。",
                type = "say",
            },
            {
                node = "ch03_probe_zy_think",
                type = "goto",
            },
        },
    id = "ch03_probe_ya3",
}

M.nodes["ch03_probe_zy_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "她在引导我？",
                type = "thought",
            },
            {
                node = "ch03_probe_zy3",
                type = "goto",
            },
        },
    id = "ch03_probe_zy_think",
}

M.nodes["ch03_probe_zy3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你妈以前住哪儿。",
                type = "say",
            },
            {
                node = "ch03_probe_ya4",
                type = "goto",
            },
        },
    id = "ch03_probe_zy3",
}

M.nodes["ch03_probe_ya4"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "七号楼306。我爸死后我就搬去学校住校了，那套房子一直空着。",
                type = "say",
            },
            {
                node = "ch03_probe_zy4",
                type = "goto",
            },
        },
    id = "ch03_probe_ya4",
}

M.nodes["ch03_probe_zy4"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你为什么不自己去拿。",
                type = "say",
            },
            {
                node = "ch03_probe_ya5",
                type = "goto",
            },
        },
    id = "ch03_probe_zy4",
}

M.nodes["ch03_probe_ya5"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我说了，有人在盯着我。我不能一个人去。",
                type = "say",
            },
            {
                node = "ch03_probe_zy5",
                type = "goto",
            },
        },
    id = "ch03_probe_ya5",
}

M.nodes["ch03_probe_zy5"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你怎么知道有人在盯着你。",
                type = "say",
            },
            {
                node = "ch03_probe_ya6",
                type = "goto",
            },
        },
    id = "ch03_probe_zy5",
}

M.nodes["ch03_probe_ya6"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "直觉。还有……每个月给我打生活费的那个人，我从来没见过。他知道我的银行卡号，知道我在哪个学校，知道我什么时候开学。一个普通人，不会知道这么多。",
                type = "say",
            },
            {
                node = "ch03_probe_zy_think2",
                type = "goto",
            },
        },
    id = "ch03_probe_ya6",
}

M.nodes["ch03_probe_zy_think2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "她比我想的聪明。她早就知道宝聚永在给她打钱，早就知道有人在监视她。但她什么都没说——她在等。",
                type = "thought",
            },
            {
                node = "ch03_probe_surveillance_clue",
                type = "goto",
            },
        },
    id = "ch03_probe_zy_think2",
}

M.nodes["ch03_probe_surveillance_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "yuanan_surveillance",
                title = "周愿安早知被监视",
                type = "give_clue",
            },
            {
                node = "ch03_probe_window",
                type = "goto",
            },
        },
    id = "ch03_probe_surveillance_clue",
}

M.nodes["ch03_probe_window"] = {
    cmds = {
            {
                text = "赵叶站起来，走到窗边，拉开窗帘一角。外面天已经黑了，小区里的路灯亮着，没什么异常。但他的阴阳眼告诉他——楼下的花坛旁边，有一缕极淡的灰白色阴气，正在慢慢消散。",
                type = "narration",
            },
            {
                node = "ch03_probe_think",
                type = "goto",
            },
        },
    id = "ch03_probe_window",
}

M.nodes["ch03_probe_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "有人来过。刚走。",
                type = "thought",
            },
            {
                node = "ch03_probe_leave",
                type = "goto",
            },
        },
    id = "ch03_probe_think",
}

M.nodes["ch03_probe_leave"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "我出去买点东西。你待在这儿，别开门。",
                type = "say",
            },
            {
                node = "ch03_probe_leave_02",
                type = "goto",
            },
        },
    id = "ch03_probe_leave",
}

M.nodes["ch03_probe_leave_02"] = {
    cmds = {
            {
                text = "周愿安点了点头，没有多问。赵叶拿起外套，出门前看了她一眼——她又开始敲手指了，节奏还是那么稳。",
                type = "narration",
            },
            {
                node = "ch03_safehouse_exit",
                type = "goto",
            },
        },
    id = "ch03_probe_leave_02",
}

M.nodes["ch03_safehouse_exit"] = {
    cmds = {
            {
                text = "赵叶下楼，走出小区，拐进旁边的一条小巷。他不是真的要买东西——他是想把跟踪者引出来。",
                type = "narration",
            },
            {
                node = "ch03_goto_alley",
                type = "goto",
            },
        },
    id = "ch03_safehouse_exit",
}

M.nodes["ch03_goto_alley"] = {
    cmds = {
            {
                node = "ch03_alley_enter",
                type = "goto",
            },
        },
    id = "ch03_goto_alley",
}

return M

