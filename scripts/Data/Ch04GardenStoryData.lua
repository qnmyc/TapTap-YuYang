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
M.ENTRY_NODE = "ch04_garden_enter"

M.nodes = {}

M.nodes["ch04_garden_enter"] = {
    cmds = {
            {
                text = "图书馆外面的小花园，三个人站在一棵梧桐树下。秋天了，梧桐叶黄了一半，风一吹就往下掉。",
                type = "narration",
            },
            {
                node = "ch04_garden_scene",
                type = "goto",
            },
        },
    id = "ch04_garden_enter",
}

M.nodes["ch04_garden_scene"] = {
    cmds = {
            {
                scene = "ch04_library_garden",
                type = "set_scene",
            },
            {
                node = "ch04_garden_zy1",
                type = "goto",
            },
        },
    id = "ch04_garden_scene",
}

M.nodes["ch04_garden_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "三年前，灵灵找你帮过忙。她让你调内部档案——关于宝聚永的。",
                type = "say",
            },
            {
                node = "ch04_garden_zft_face",
                type = "goto",
            },
        },
    id = "ch04_garden_zy1",
}

M.nodes["ch04_garden_zft_face"] = {
    cmds = {
            {
                text = "张风霆的脸色变了。",
                type = "narration",
            },
            {
                node = "ch04_garden_zy2",
                type = "goto",
            },
        },
    id = "ch04_garden_zft_face",
}

M.nodes["ch04_garden_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你没调。",
                type = "say",
            },
            {
                node = "ch04_garden_zft_nod",
                type = "goto",
            },
        },
    id = "ch04_garden_zy2",
}

M.nodes["ch04_garden_zft_nod"] = {
    cmds = {
            {
                text = "张风霆沉默了很久，然后点了点头。",
                type = "narration",
            },
            {
                node = "ch04_garden_zft1",
                type = "goto",
            },
        },
    id = "ch04_garden_zft_nod",
}

M.nodes["ch04_garden_zft1"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "她让我调宝聚永的内部档案。那是绝对禁止被查阅的书籍，调了会被组织查。而且……我觉得她查的东西太危险了。她一个退社的人，查宝聚永，不是找死吗？",
                type = "say",
            },
            {
                node = "ch04_garden_zft2",
                type = "goto",
            },
        },
    id = "ch04_garden_zft1",
}

M.nodes["ch04_garden_zft2"] = {
    cmds = {
            {
                text = "他顿了顿，声音低下去。",
                type = "narration",
            },
            {
                node = "ch04_garden_zft3",
                type = "goto",
            },
        },
    id = "ch04_garden_zft2",
}

M.nodes["ch04_garden_zft3"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我劝过她别查。她不听。后来组织知道了，派我去大雁山劝她回来。",
                type = "say",
            },
            {
                node = "ch04_garden_zy3",
                type = "goto",
            },
        },
    id = "ch04_garden_zft3",
}

M.nodes["ch04_garden_zy3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你去了。",
                type = "say",
            },
            {
                node = "ch04_garden_zft4",
                type = "goto",
            },
        },
    id = "ch04_garden_zy3",
}

M.nodes["ch04_garden_zft4"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "去了。在后山的山涧找到了她。我劝她回去，她说不查清楚不回去。我们吵了一架。她说我怂，说我明明知道真相却不敢说。我……我生气了，转身走了。",
                type = "say",
            },
            {
                node = "ch04_garden_zft_tremble",
                type = "goto",
            },
        },
    id = "ch04_garden_zft4",
}

M.nodes["ch04_garden_zft_tremble"] = {
    cmds = {
            {
                text = "他的手在发抖，一言不发，似乎在考虑要不要继续说。",
                type = "narration",
            },
            {
                node = "ch04_garden_zft5",
                type = "goto",
            },
        },
    id = "ch04_garden_zft_tremble",
}

M.nodes["ch04_garden_zft5"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我走了不到半小时。等我觉得不对，赶回去的时候……她已经死了。宝聚永派了很多人……我来晚了。",
                type = "say",
            },
            {
                node = "ch04_garden_zy_silent",
                type = "goto",
            },
        },
    id = "ch04_garden_zft5",
}

M.nodes["ch04_garden_zy_silent"] = {
    cmds = {
            {
                text = "赵叶没有说话。周愿安站在一旁，脸上没有表情，但她的指甲已经嵌进了掌心。",
                type = "narration",
            },
            {
                node = "ch04_garden_zy4",
                type = "goto",
            },
        },
    id = "ch04_garden_zy_silent",
}

M.nodes["ch04_garden_zy4"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵在查什么，你知道吗？",
                type = "say",
            },
            {
                node = "ch04_garden_zft6",
                type = "goto",
            },
        },
    id = "ch04_garden_zy4",
}

M.nodes["ch04_garden_zft6"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "她跟我提过一次……她说解封术的事有问题。她说用解封术的人不是黄静淑。",
                type = "say",
            },
            {
                node = "ch04_garden_doubt_clue",
                type = "goto",
            },
        },
    id = "ch04_garden_zft6",
}

M.nodes["ch04_garden_doubt_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "lingling_doubt",
                title = "灵灵的怀疑",
                type = "give_clue",
            },
            {
                node = "ch04_garden_zy_heart",
                type = "goto",
            },
        },
    id = "ch04_garden_doubt_clue",
}

M.nodes["ch04_garden_zy_heart"] = {
    cmds = {
            {
                text = "赵叶的心跳漏了一拍。张风霆没有注意到赵叶的反应，继续说。",
                type = "narration",
            },
            {
                node = "ch04_garden_zft7",
                type = "goto",
            },
        },
    id = "ch04_garden_zy_heart",
}

M.nodes["ch04_garden_zft7"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我当时没当回事。黄静淑的案子已经结了，组织都定了性，我觉得她是想太多了。现在看来……她可能是对的。",
                type = "say",
            },
            {
                node = "ch04_garden_zft8",
                type = "goto",
            },
        },
    id = "ch04_garden_zft7",
}

M.nodes["ch04_garden_zft8"] = {
    cmds = {
            {
                text = "他抬起头，看着赵叶。",
                type = "narration",
            },
            {
                node = "ch04_garden_zft9",
                type = "goto",
            },
        },
    id = "ch04_garden_zft8",
}

M.nodes["ch04_garden_zft9"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "赵叶，你老实告诉我——解封术的事，到底是不是黄静淑干的？",
                type = "say",
            },
            {
                node = "ch04_garden_zy_stare",
                type = "goto",
            },
        },
    id = "ch04_garden_zft9",
}

M.nodes["ch04_garden_zy_stare"] = {
    cmds = {
            {
                text = "赵叶和他对视了几秒。然后他移开了目光。",
                type = "narration",
            },
            {
                node = "ch04_garden_zy5",
                type = "goto",
            },
        },
    id = "ch04_garden_zy_stare",
}

M.nodes["ch04_garden_zy5"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "和我有什么关系？",
                type = "say",
            },
            {
                node = "ch04_garden_zft_change",
                type = "goto",
            },
        },
    id = "ch04_garden_zy5",
}

M.nodes["ch04_garden_zft_change"] = {
    cmds = {
            {
                text = "张风霆看着他，眼神里有什么东西变了。但他没有追问。周愿安在一旁看着这一切，没有说话。但她的嘴角微微弯了一下——很淡，像是在确认什么。",
                type = "narration",
            },
            {
                node = "ch04_garden_confess_clue",
                type = "goto",
            },
        },
    id = "ch04_garden_zft_change",
}

M.nodes["ch04_garden_confess_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "zhang_confess",
                title = "张风霆的大雁山坦白",
                type = "give_clue",
            },
            {
                node = "ch04_garden_leave",
                type = "goto",
            },
        },
    id = "ch04_garden_confess_clue",
}

M.nodes["ch04_garden_leave"] = {
    cmds = {
            {
                text = "三人离开图书馆，往停车场走。经过一条小巷的时候，赵叶停住了。",
                type = "narration",
            },
            {
                node = "ch04_alley_scene",
                type = "goto",
            },
        },
    id = "ch04_garden_leave",
}

M.nodes["ch04_alley_scene"] = {
    cmds = {
            {
                scene = "ch04_return_alley",
                type = "set_scene",
            },
            {
                node = "ch04_alley_hint",
                type = "goto",
            },
        },
    id = "ch04_alley_scene",
}

M.nodes["ch04_alley_hint"] = {
    cmds = {
            {
                mode = "modal",
                text = "前面好像有什么问题，打开阴阳眼观察一下吧。",
                type = "system_message",
            },
            {
                node = "ch04_alley_yinyang_on",
                type = "goto",
            },
        },
    id = "ch04_alley_hint",
}

M.nodes["ch04_alley_yinyang_on"] = {
    cmds = {
            {
                mode = "on",
                type = "set_yinyang",
            },
            {
                node = "ch04_alley_see",
                type = "goto",
            },
        },
    id = "ch04_alley_yinyang_on",
}

M.nodes["ch04_alley_see"] = {
    cmds = {
            {
                text = "阴阳眼开启后——巷子深处，有一团浓重的阴气，正在朝他们移动。",
                type = "narration",
            },
            {
                node = "ch04_alley_zy1",
                type = "goto",
            },
        },
    id = "ch04_alley_see",
}

M.nodes["ch04_alley_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "有东西。",
                type = "say",
            },
            {
                node = "ch04_alley_alert",
                type = "goto",
            },
        },
    id = "ch04_alley_zy1",
}

M.nodes["ch04_alley_alert"] = {
    cmds = {
            {
                text = "张风霆立刻警觉，手伸向腰间的短刀。周愿安退后一步，从口袋里掏出那张赵叶给她的三角黄符。阴气凝聚成一个人形——一个穿着旧风衣的男人亡魂，手里攥着一个笔记本，脸上的表情扭曲而痛苦。他的胸口有一个金蛇纹章的刻印，和宝聚永的标记一样。",
                type = "narration",
            },
            {
                node = "ch04_alley_zy_think",
                type = "goto",
            },
        },
    id = "ch04_alley_alert",
}

M.nodes["ch04_alley_zy_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "这是……李建国！？宝聚永杀了他，还把他的亡魂驱策成了守卫。他在这儿，是因为宝聚永知道我们会来图书馆。",
                type = "thought",
            },
            {
                node = "ch04_alley_identity_clue",
                type = "goto",
            },
        },
    id = "ch04_alley_zy_think",
}

M.nodes["ch04_alley_identity_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "informed_identity",
                title = "知情人的身份",
                type = "give_clue",
            },
            {
                node = "ch04_alley_roar",
                type = "goto",
            },
        },
    id = "ch04_alley_identity_clue",
}

M.nodes["ch04_alley_roar"] = {
    cmds = {
            {
                text = "侦探亡魂发出一声不属于人声的嘶吼，朝赵叶冲过来。张风霆拔刀上前，一刀斩在侦探亡魂的肩膀上——刀光闪过，亡魂的肩膀被劈开一道口子，但很快又愈合了。张风霆退到赵叶身后。",
                type = "narration",
            },
            {
                node = "ch04_alley_zft1",
                type = "goto",
            },
        },
    id = "ch04_alley_roar",
}

M.nodes["ch04_alley_zft1"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "这家伙不简单。",
                type = "say",
            },
            {
                node = "ch04_alley_zft1b",
                type = "goto",
            },
        },
    id = "ch04_alley_zft1",
}

M.nodes["ch04_alley_zft1b"] = {
    cmds = {
            {
                text = "张风霆的开场攻击已经见了效——亡魂的身形比刚才淡了一分。周愿安在后方握紧黄符，随时准备辅助，但她的符法只能防御，无法主动攻击。",
                type = "narration",
            },
            {
                node = "ch04_alley_battle_cp",
                type = "goto",
            },
        },
    id = "ch04_alley_zft1b",
}

M.nodes["ch04_alley_battle_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch04_alley_battle_stub",
                type = "goto",
            },
        },
    id = "ch04_alley_battle_cp",
}

M.nodes["ch04_alley_battle_stub"] = {
    cmds = {
            {
                battle_id = "ch04_informed_fight",
                result = "win",
                type = "battle_stub",
            },
            {
                node = "ch04_alley_shield",
                type = "goto",
            },
        },
    id = "ch04_alley_battle_stub",
}

M.nodes["ch04_alley_shield"] = {
    cmds = {
            {
                text = "知情人身上的伤口不再流血——一层黑色鳞片状的护盾将他整个包裹起来，所有攻击落上去都无声无息地滑开。怨气盾。赵叶进入「思维聚焦」，把今天收集到的线索一一摆开：灵灵的借阅记录、大雁山尸体报道、李建国失踪记录、文件袋上的金蛇划痕。",
                type = "narration",
            },
            {
                node = "ch04_alley_reasoning_stub",
                type = "goto",
            },
        },
    id = "ch04_alley_shield",
}

M.nodes["ch04_alley_reasoning_stub"] = {
    cmds = {
            {
                battle_id = "ch04_reasoning_shield",
                result = "win",
                type = "battle_stub",
            },
            {
                node = "ch04_alley_reasoning_result",
                type = "goto",
            },
        },
    id = "ch04_alley_reasoning_stub",
}

M.nodes["ch04_alley_reasoning_result"] = {
    cmds = {
            {
                text = "线索在赵叶脑中连成了一条线：灵灵雇佣李建国调查宝聚永，李建国查到了宝聚永在大雁山的据点，被宝聚永灭口，尸体在大雁山被发现，亡魂被驱策成守卫。他攻击人，是因为宝聚永的禁术控制，不是他的本意。",
                type = "narration",
            },
            {
                node = "ch04_alley_truth_clue",
                type = "goto",
            },
        },
    id = "ch04_alley_reasoning_result",
}

M.nodes["ch04_alley_truth_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_truth",
                title = "李建国遇害真相",
                type = "give_clue",
            },
            {
                node = "ch04_alley_battle_settle",
                type = "goto",
            },
        },
    id = "ch04_alley_truth_clue",
}

M.nodes["ch04_alley_battle_settle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch04_alley_win",
                            id = "opt_alley4_win",
                            text = "胜利并继续",
                        },
                        {
                            ["goto"] = "ch04_alley_lose",
                            id = "opt_alley4_lose",
                            text = "失败并回退检查点",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch04_alley_battle_settle",
}

M.nodes["ch04_alley_lose"] = {
    cmds = {
            {
                type = "auto_reload",
            },
        },
    id = "ch04_alley_lose",
}

M.nodes["ch04_alley_lose_fallback"] = {
    cmds = {
            {
                node = "ch04_alley_hint",
                type = "goto",
            },
        },
    id = "ch04_alley_lose_fallback",
}

M.nodes["ch04_alley_win"] = {
    cmds = {
            {
                text = "黑色鳞片护盾崩散，知情人发出一声痛苦的呜咽。他的表情从扭曲变得茫然，像是恢复了一丝自我意识。",
                type = "narration",
            },
            {
                node = "ch04_alley_soulsight",
                type = "goto",
            },
        },
    id = "ch04_alley_win",
}

M.nodes["ch04_alley_soulsight"] = {
    cmds = {
            {
                text = "赵叶使用溯魂，看到碎片化的生前记忆——画面一：一个中年男人在办公室里打电话，桌上放着一叠照片，照片里是大雁山后山的瀑布和石门。",
                type = "narration",
            },
            {
                node = "ch04_alley_soulsight2",
                type = "goto",
            },
        },
    id = "ch04_alley_soulsight",
}

M.nodes["ch04_alley_soulsight2"] = {
    cmds = {
            {
                text = "画面二：他在电话里说：「王女士，我查到了，他们在大雁山——」电话被打断，门被撞开。画面三：他被两个人按在地上，一个戴帽男子站在他面前，说：「你查了不该查的东西。」最后一句：「我女儿……还在等我回家……」",
                type = "narration",
            },
            {
                node = "ch04_alley_memory_clue",
                type = "goto",
            },
        },
    id = "ch04_alley_soulsight2",
}

M.nodes["ch04_alley_memory_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "informed_memory",
                title = "李建国的生前记忆",
                type = "give_clue",
            },
            {
                node = "ch04_alley_mercy_choice",
                type = "goto",
            },
        },
    id = "ch04_alley_memory_clue",
}

M.nodes["ch04_alley_mercy_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch04_alley_mercy",
                            id = "opt_mercy",
                            text = "超度（消耗灵力20，让他释然离去，消散前提供额外信息）",
                        },
                        {
                            ["goto"] = "ch04_alley_slay",
                            id = "opt_slay",
                            text = "灭杀（继续攻击快速结束战斗，获得灵力恢复15）",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch04_alley_mercy_choice",
}

M.nodes["ch04_alley_mercy"] = {
    cmds = {
            {
                text = "赵叶收起攻击的符纸，把灵力缓缓注入知情人的眉心，安抚他残存的执念。",
                type = "narration",
            },
            {
                node = "ch04_alley_mercy_zy",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy",
}

M.nodes["ch04_alley_mercy_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你的女儿……会有人照顾的。杀害你的人，最终都会得到惩罚。",
                type = "say",
            },
            {
                node = "ch04_alley_mercy_li",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy_zy",
}

M.nodes["ch04_alley_mercy_li"] = {
    cmds = {
            {
                speaker = "李建国",
                text = "笔记本……藏在……大雁山……第三块石头……",
                type = "say",
            },
            {
                node = "ch04_alley_mercy_clue",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy_li",
}

M.nodes["ch04_alley_mercy_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "informed_dying",
                title = "知情人的临终遗言",
                type = "give_clue",
            },
            {
                node = "ch04_alley_mercy_toast",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy_clue",
}

M.nodes["ch04_alley_mercy_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "超度完成：知情人的执念已安抚，灵力 -20。获得临终线索。",
                type = "system_message",
            },
            {
                node = "ch04_alley_mercy_gone",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy_toast",
}

M.nodes["ch04_alley_mercy_gone"] = {
    cmds = {
            {
                text = "知情人的亡魂渐渐消散，脸上的痛苦一点点松开，最后彻底消失。巷子恢复了平静。",
                type = "narration",
            },
            {
                node = "ch04_alley_mercy_flag",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy_gone",
}

M.nodes["ch04_alley_mercy_flag"] = {
    cmds = {
            {
                key = "ch04_informed_mercy",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch04_alley_aftermath",
                type = "goto",
            },
        },
    id = "ch04_alley_mercy_flag",
}

M.nodes["ch04_alley_slay"] = {
    cmds = {
            {
                text = "赵叶没有收手。知情人怨气盾已破，残存的执念却让他爆发出最后的力量——暗红色的怨气从他胸口喷涌而出。赵叶咬破拇指，血符脱手飞出，正正贴在他的额心。",
                type = "narration",
            },
            {
                node = "ch04_alley_slay_gone",
                type = "goto",
            },
        },
    id = "ch04_alley_slay",
}

M.nodes["ch04_alley_slay_gone"] = {
    cmds = {
            {
                text = "知情人的身形猛地一僵，随即从边缘开始崩解，化作灰白色的碎屑，被巷子里的风吹散。他攥着的那个笔记本虚影，也一起散了。",
                type = "narration",
            },
            {
                node = "ch04_alley_slay_toast",
                type = "goto",
            },
        },
    id = "ch04_alley_slay_gone",
}

M.nodes["ch04_alley_slay_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "灭杀完成：知情人已消散，灵力恢复 15。（错过了他的临终线索）",
                type = "system_message",
            },
            {
                node = "ch04_alley_slay_flag",
                type = "goto",
            },
        },
    id = "ch04_alley_slay_toast",
}

M.nodes["ch04_alley_slay_flag"] = {
    cmds = {
            {
                key = "ch04_informed_slain",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch04_alley_aftermath",
                type = "goto",
            },
        },
    id = "ch04_alley_slay_flag",
}

M.nodes["ch04_alley_aftermath"] = {
    cmds = {
            {
                text = "战斗结束后，巷子恢复了平静。张风霆收起刀，走过来。",
                type = "narration",
            },
            {
                node = "ch04_alley_zft2",
                type = "goto",
            },
        },
    id = "ch04_alley_aftermath",
}

M.nodes["ch04_alley_zft2"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "这家伙……是那个失踪的侦探？",
                type = "say",
            },
            {
                node = "ch04_alley_zy6",
                type = "goto",
            },
        },
    id = "ch04_alley_zft2",
}

M.nodes["ch04_alley_zy6"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "宝聚永杀了他，把他的亡魂驱策成守卫。他在查大雁山的据点。",
                type = "say",
            },
            {
                node = "ch04_alley_stone_gate",
                type = "goto",
            },
        },
    id = "ch04_alley_zy6",
}

M.nodes["ch04_alley_stone_gate"] = {
    cmds = {
            {
                flag = "ch04_informed_mercy",
                op = "is_true",
                then_goto = "ch04_alley_stone_dialog",
                type = "condition",
            },
            {
                node = "ch04_alley_stone_skip",
                type = "goto",
            },
        },
    id = "ch04_alley_stone_gate",
}

M.nodes["ch04_alley_stone_dialog"] = {
    cmds = {
            {
                text = "周愿安走过来，看着知情人消散的方向，轻声说。",
                type = "narration",
            },
            {
                node = "ch04_alley_stone_ya",
                type = "goto",
            },
        },
    id = "ch04_alley_stone_dialog",
}

M.nodes["ch04_alley_stone_ya"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "他最后提到了第三块石头。",
                type = "say",
            },
            {
                node = "ch04_alley_stone_zy",
                type = "goto",
            },
        },
    id = "ch04_alley_stone_ya",
}

M.nodes["ch04_alley_stone_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "我知道。灵灵的门票背面也写了——山涧左转，第三块石头下面。",
                type = "say",
            },
            {
                node = "ch04_alley_stare",
                type = "goto",
            },
        },
    id = "ch04_alley_stone_zy",
}

M.nodes["ch04_alley_stone_skip"] = {
    cmds = {
            {
                text = "周愿安走过来，看了一眼亡魂消散的地方，没有说话。",
                type = "narration",
            },
            {
                node = "ch04_alley_stare",
                type = "goto",
            },
        },
    id = "ch04_alley_stone_skip",
}

M.nodes["ch04_alley_stare"] = {
    cmds = {
            {
                text = "三个人对视了一眼。大雁山。必须去了。",
                type = "narration",
            },
            {
                node = "ch04_alley_yinyang_off",
                type = "goto",
            },
        },
    id = "ch04_alley_stare",
}

M.nodes["ch04_alley_yinyang_off"] = {
    cmds = {
            {
                mode = "off",
                type = "set_yinyang",
            },
            {
                node = "ch04_goto_evening",
                type = "goto",
            },
        },
    id = "ch04_alley_yinyang_off",
}

M.nodes["ch04_goto_evening"] = {
    cmds = {
            {
                node = "ch04_evening_enter",
                type = "goto",
            },
        },
    id = "ch04_goto_evening",
}

return M

