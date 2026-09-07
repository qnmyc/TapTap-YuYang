-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch04
-- 生成时间: 2026-09-06 16:17:45
-- ============================================================================

local M = {}

M.chapter = "ch04"
M.source_file = "docs/story_原始文案_UTF8.txt"
M.ENTRY_NODE = "ch04_evening_enter"

M.nodes = {}

M.nodes["ch04_evening_enter"] = {
    cmds = {
            {
                text = "回到安全屋，三人整理线索。矮桌上摊着从图书馆带回来的复印件、U 盘里的监视记录、知情人的临终线索。",
                type = "narration",
            },
            {
                node = "ch04_evening_scene",
                type = "goto",
            },
        },
    id = "ch04_evening_enter",
}

M.nodes["ch04_evening_scene"] = {
    cmds = {
            {
                scene = "ch04_safehouse_evening",
                type = "set_scene",
            },
            {
                node = "ch04_evening_zy1",
                type = "goto",
            },
        },
    id = "ch04_evening_scene",
}

M.nodes["ch04_evening_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵三年前在查解封术事件，她发现用解封术的人不是师父。她雇了私家侦探李建国查宝聚永，李建国查到了宝聚永在大雁山的据点，被灭口。灵灵自己去了大雁山，也死在那儿。",
                type = "say",
            },
            {
                node = "ch04_evening_zy2",
                type = "goto",
            },
        },
    id = "ch04_evening_zy1",
}

M.nodes["ch04_evening_zy2"] = {
    cmds = {
            {
                text = "他顿了顿。",
                type = "narration",
            },
            {
                node = "ch04_evening_zy3",
                type = "goto",
            },
        },
    id = "ch04_evening_zy2",
}

M.nodes["ch04_evening_zy3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "宝聚永在大雁山有一个据点，瀑布后面有石门。他们在那儿做仪式，和魇祟有关。",
                type = "say",
            },
            {
                node = "ch04_evening_zft1",
                type = "goto",
            },
        },
    id = "ch04_evening_zy3",
}

M.nodes["ch04_evening_zft1"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "组织的档案里提到过大雁山的魇祟崇拜，但一直没找到具体据点。如果真的在瀑布后面……",
                type = "say",
            },
            {
                node = "ch04_evening_zy4",
                type = "goto",
            },
        },
    id = "ch04_evening_zft1",
}

M.nodes["ch04_evening_zy4"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "明天出发。",
                type = "say",
            },
            {
                node = "ch04_evening_zft2",
                type = "goto",
            },
        },
    id = "ch04_evening_zy4",
}

M.nodes["ch04_evening_zft2"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我跟你们去。",
                type = "say",
            },
            {
                node = "ch04_evening_zy5",
                type = "goto",
            },
        },
    id = "ch04_evening_zft2",
}

M.nodes["ch04_evening_zy5"] = {
    cmds = {
            {
                text = "赵叶看了他一眼。",
                type = "narration",
            },
            {
                node = "ch04_evening_zy6",
                type = "goto",
            },
        },
    id = "ch04_evening_zy5",
}

M.nodes["ch04_evening_zy6"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "组织知道吗？",
                type = "say",
            },
            {
                node = "ch04_evening_zft3",
                type = "goto",
            },
        },
    id = "ch04_evening_zy6",
}

M.nodes["ch04_evening_zft3"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "组织让我盯着你，我跟着你去大雁山，合理。",
                type = "say",
            },
            {
                node = "ch04_evening_zft3b",
                type = "goto",
            },
        },
    id = "ch04_evening_zft3",
}

M.nodes["ch04_evening_zft3b"] = {
    cmds = {
            {
                text = "赵叶没有拒绝。周愿安在一旁收拾背包，动作很利落。她把灵灵的旧护身符和赵叶给她的新符放在一起，又把那张合影放进贴身口袋。",
                type = "narration",
            },
            {
                node = "ch04_evening_zy7",
                type = "goto",
            },
        },
    id = "ch04_evening_zft3b",
}

M.nodes["ch04_evening_zy7"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你确定要去？",
                type = "say",
            },
            {
                node = "ch04_evening_ya1",
                type = "goto",
            },
        },
    id = "ch04_evening_zy7",
}

M.nodes["ch04_evening_ya1"] = {
    cmds = {
            {
                text = "周愿安头也不抬。",
                type = "narration",
            },
            {
                node = "ch04_evening_ya2",
                type = "goto",
            },
        },
    id = "ch04_evening_ya1",
}

M.nodes["ch04_evening_ya2"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我妈死在那儿。",
                type = "say",
            },
            {
                node = "ch04_evening_zy8",
                type = "goto",
            },
        },
    id = "ch04_evening_ya2",
}

M.nodes["ch04_evening_zy8"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你可能也会死。",
                type = "say",
            },
            {
                node = "ch04_evening_ya3",
                type = "goto",
            },
        },
    id = "ch04_evening_zy8",
}

M.nodes["ch04_evening_ya3"] = {
    cmds = {
            {
                text = "周愿安抬起头，看着他。",
                type = "narration",
            },
            {
                node = "ch04_evening_ya4",
                type = "goto",
            },
        },
    id = "ch04_evening_ya3",
}

M.nodes["ch04_evening_ya4"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我妈死的时候，我不在。这一次，我在。",
                type = "say",
            },
            {
                node = "ch04_evening_zy_silent",
                type = "goto",
            },
        },
    id = "ch04_evening_ya4",
}

M.nodes["ch04_evening_zy_silent"] = {
    cmds = {
            {
                text = "赵叶没有再劝。张风霆去准备装备了——符纸、灵力武器、防护符咒，从行疆旅社的仓库里拿的。他说「算公出，组织报销」，但赵叶知道他是在冒险。",
                type = "narration",
            },
            {
                node = "ch04_evening_usb",
                type = "goto",
            },
        },
    id = "ch04_evening_zy_silent",
}

M.nodes["ch04_evening_usb"] = {
    cmds = {
            {
                text = "周愿安在里屋收拾东西，赵叶坐在沙发上，拿出那个 U 盘，又看了一遍灵灵的符纹分析截图。「起手偏左，收笔带钩。不是师父。」",
                type = "narration",
            },
            {
                node = "ch04_evening_usb_think",
                type = "goto",
            },
        },
    id = "ch04_evening_usb",
}

M.nodes["ch04_evening_usb_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵姐，你查到了真相，但没有揭发我。为什么？是因为你还把我当师弟，还是因为你觉得我还有救？",
                type = "thought",
            },
            {
                node = "ch04_night_enter",
                type = "goto",
            },
        },
    id = "ch04_evening_usb_think",
}

M.nodes["ch04_night_enter"] = {
    cmds = {
            {
                text = "他把 U 盘收好，闭上眼睛。深夜，安全屋。张风霆在客厅的地板上打地铺，已经睡着了，鼾声不大但很有节奏。周愿安在里屋，门关着，不知道睡没睡。",
                type = "narration",
            },
            {
                node = "ch04_night_window",
                type = "goto",
            },
        },
    id = "ch04_night_enter",
}

M.nodes["ch04_night_window"] = {
    cmds = {
            {
                text = "赵叶坐在窗边，手里攥着一张黄符，没有画——他在想事情。今天张风霆问他的那句话，一直在他脑子里转：「解封术的事，到底是不是黄静淑干的？」他没有回答。但他知道，张风霆已经开始怀疑了。",
                type = "narration",
            },
            {
                node = "ch04_night_think",
                type = "goto",
            },
        },
    id = "ch04_night_window",
}

M.nodes["ch04_night_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵查到了，张风霆也开始怀疑了。等到了大雁山，找到灵灵的日记……一切都会暴露。",
                type = "thought",
            },
            {
                node = "ch04_night_door",
                type = "goto",
            },
        },
    id = "ch04_night_think",
}

M.nodes["ch04_night_door"] = {
    cmds = {
            {
                text = "他看着窗外的月亮，很圆，很亮。他把黄符放进口袋，站起来，走到里屋门口。门虚掩着，里面没有灯光。周愿安躺在床上，背对着门，被子盖到肩膀。赵叶站了一会儿，轻轻把门带上。",
                type = "narration",
            },
            {
                node = "ch04_night_ya_eyes",
                type = "goto",
            },
        },
    id = "ch04_night_door",
}

M.nodes["ch04_night_ya_eyes"] = {
    cmds = {
            {
                text = "他没有看到，门关上的瞬间，周愿安睁开了眼睛。她看着天花板，手放在贴身的口袋上——那里放着灵灵和赵叶的合影。",
                type = "narration",
            },
            {
                node = "ch04_night_ya_think",
                type = "goto",
            },
        },
    id = "ch04_night_ya_eyes",
}

M.nodes["ch04_night_ya_think"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "妈，明天我就去你死的地方。我会揭发真相，我会让他还债。",
                type = "thought",
            },
            {
                node = "ch04_night_ya_sleep",
                type = "goto",
            },
        },
    id = "ch04_night_ya_think",
}

M.nodes["ch04_night_ya_sleep"] = {
    cmds = {
            {
                text = "她翻了个身，闭上眼睛。窗外，远处的天边，一道暗红色的光一闪而过——魇祟的气息，从大雁山的方向传来。",
                type = "narration",
            },
            {
                node = "ch04_night_quest_clue",
                type = "goto",
            },
        },
    id = "ch04_night_ya_sleep",
}

M.nodes["ch04_night_quest_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "dayan_stronghold",
                title = "前往大雁山据点",
                type = "give_clue",
            },
            {
                node = "ch04_night_quest_toast",
                type = "goto",
            },
        },
    id = "ch04_night_quest_clue",
}

M.nodes["ch04_night_quest_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "第四幕·完 —— 图书馆与知情人。当前任务：前往大雁山，寻找灵灵留下的日记和宝聚永的据点。同行人员：赵叶、周愿安、张风霆。",
                type = "system_message",
            },
            {
                node = "ch04_act4_complete_flag",
                type = "goto",
            },
        },
    id = "ch04_night_quest_toast",
}

M.nodes["ch04_act4_complete_flag"] = {
    cmds = {
            {
                key = "ch04_act4_complete",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch04_act4_complete_cp",
                type = "goto",
            },
        },
    id = "ch04_act4_complete_flag",
}

M.nodes["ch04_act4_complete_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch04_act4_banner",
                type = "goto",
            },
        },
    id = "ch04_act4_complete_cp",
}

M.nodes["ch04_act4_banner"] = {
    cmds = {
            {
                mode = "banner",
                text = "第四幕·完 —— 图书馆与知情人",
                type = "system_message",
            },
            {
                node = "ch04_act4_end",
                type = "goto",
            },
        },
    id = "ch04_act4_banner",
}

M.nodes["ch04_act4_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_act4_end",
}

M.nodes["ch04_night_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch04_night_rest",
                            id = "opt_rest_night4",
                            text = "先安顿下来（第五幕暂未开放）",
                        },
                        {
                            ["goto"] = "ch04_night_look",
                            id = "opt_look_night4",
                            text = "看看窗外的夜色",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch04_night_idle",
}

M.nodes["ch04_night_rest"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "大雁山……灵灵姐死在那儿，李建国的执念也留在那儿。今晚先养足精神，明天，三个人一起出发。",
                type = "thought",
            },
            {
                node = "ch04_night_idle",
                type = "goto",
            },
        },
    id = "ch04_night_rest",
}

M.nodes["ch04_night_look"] = {
    cmds = {
            {
                text = "窗外的月亮很圆，很亮。远处天边那道暗红色的光消失的方向，就是大雁山。灵灵的日记、宝聚永的据点、石门后的仪式——明天，全都会揭晓。",
                type = "narration",
            },
            {
                node = "ch04_night_idle",
                type = "goto",
            },
        },
    id = "ch04_night_look",
}

return M

