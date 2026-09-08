-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: story2.docx（用户提供）
-- 章节: ch04
-- 生成时间: 2026-09-08 07:46:26
-- ============================================================================

local M = {}

M.chapter = "ch04"
M.source_file = "story2.docx（用户提供）"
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
                text = "张风霆立刻警觉，手伸向腰间的短刀。周愿安退后一步，从口袋里掏出那张赵叶给她的三角黄符。阴气凝聚成一个人形——一个穿着旧风衣的男人亡魂，胸口口袋露出笔记本的一角，右手始终攥紧，指节发白。他的脸很模糊，但能看出四十岁上下，眉头紧锁，像在为什么事焦虑。",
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
                text = "李建国……那个失踪的私家侦探。他不是被宝聚永驱策的，他是自己留在这儿的。",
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
                node = "ch04_alley_mutter",
                type = "goto",
            },
        },
    id = "ch04_alley_identity_clue",
}

M.nodes["ch04_alley_mutter"] = {
    cmds = {
            {
                speaker = "李建国",
                text = "不够……不够……",
                type = "say",
            },
            {
                node = "ch04_alley_roar",
                type = "goto",
            },
        },
    id = "ch04_alley_mutter",
}

M.nodes["ch04_alley_roar"] = {
    cmds = {
            {
                text = "亡魂猛地朝赵叶冲来。张风霆拔刀上前，一刀斩在亡魂的肩膀上——刀光闪过，肩膀被劈开一道口子，但很快又愈合了。张风霆退到赵叶身后。",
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
                text = "这家伙不简单，打不动。",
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
                text = "周愿安在后方握紧黄符，随时准备辅助，但她的符法只能防御，无法主动攻击。赵叶甩出一张封灵符，黄符命中亡魂的胸口；他又甩出两张符，一张封灵，一张镇魂。亡魂的动作慢了下来，但身上的阴气依然浓稠——他的血量被锁在一半，所有攻击都无法造成有效伤害。",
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
                text = "怨气护盾已触发。目标 HP 锁定 50%，所有攻击伤害为 0。赵叶收起符纸，闭上眼睛，将灵力注入双眼——溯魂。他的意识侵入了亡魂的残魂。",
                type = "narration",
            },
            {
                node = "ch04_li_observations",
                type = "goto",
            },
        },
    id = "ch04_alley_shield",
}

M.nodes["ch04_li_observations"] = {
    cmds = {
            {
                mode = "modal",
                text = "【观察线索】\n1. 旧风衣与笔记本——胸口口袋露出笔记本一角，风衣肘部磨得发亮。\n2. 攥紧的右手——始终像抓着一张纸，指节发白。\n3. 相机与录音笔——侦探标配，但相机镜头已经碎了。\n4. 念叨「不够」——攻击时反复念叨，声音里有焦虑和绝望。",
                type = "system_message",
            },
            {
                node = "ch04_li_obs_1",
                type = "goto",
            },
        },
    id = "ch04_li_observations",
}

M.nodes["ch04_li_obs_1"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_obs_old_coat",
                title = "旧风衣与笔记本",
                type = "give_clue",
            },
            {
                node = "ch04_li_obs_2",
                type = "goto",
            },
        },
    id = "ch04_li_obs_1",
}

M.nodes["ch04_li_obs_2"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_obs_clenched_hand",
                title = "攥紧的右手",
                type = "give_clue",
            },
            {
                node = "ch04_li_obs_3",
                type = "goto",
            },
        },
    id = "ch04_li_obs_2",
}

M.nodes["ch04_li_obs_3"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_obs_camera_recorder",
                title = "相机与录音笔",
                type = "give_clue",
            },
            {
                node = "ch04_li_obs_4",
                type = "goto",
            },
        },
    id = "ch04_li_obs_3",
}

M.nodes["ch04_li_obs_4"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_obs_muttering_not_enough",
                title = "念叨「不够」",
                type = "give_clue",
            },
            {
                node = "ch04_li_existing_clues",
                type = "goto",
            },
        },
    id = "ch04_li_obs_4",
}

M.nodes["ch04_li_existing_clues"] = {
    cmds = {
            {
                mode = "modal",
                text = "【已有线索】\n1. 灵灵的借阅记录。\n2. 三年前大雁山不明尸体报道。\n3. 私家侦探李建国失踪记录。\n4. 侦探事务所文件袋，内壁有金蛇纹章划痕。\n5. 灵灵刻在桌面的符纹分析：「起手偏左，收笔带钩。不是师父。」",
                type = "system_message",
            },
            {
                node = "ch04_li_traces",
                type = "goto",
            },
        },
    id = "ch04_li_existing_clues",
}

M.nodes["ch04_li_traces"] = {
    cmds = {
            {
                mode = "modal",
                text = "【溯魂线索】\n1. 医院的长椅——他攥着数额很高的缴费单，捂着脸，肩膀在发抖。\n2. 灵灵的委托——灵灵让他查清宝聚永，并说自己怀疑他们杀了人。\n3. 戴帽男子的交易——更厚的信封换取灵灵的行踪；对方知道他女儿需要钱。\n4. 大雁山的陷阱——他发现被骗，想逃却被宝聚永包围，最后喊的是「我女儿——」。",
                type = "system_message",
            },
            {
                node = "ch04_li_trace_1",
                type = "goto",
            },
        },
    id = "ch04_li_traces",
}

M.nodes["ch04_li_trace_1"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_trace_hospital_bench",
                title = "医院的长椅",
                type = "give_clue",
            },
            {
                node = "ch04_li_trace_2",
                type = "goto",
            },
        },
    id = "ch04_li_trace_1",
}

M.nodes["ch04_li_trace_2"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_trace_lingling_commission",
                title = "灵灵的委托",
                type = "give_clue",
            },
            {
                node = "ch04_li_trace_3",
                type = "goto",
            },
        },
    id = "ch04_li_trace_2",
}

M.nodes["ch04_li_trace_3"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_trace_hat_deal",
                title = "戴帽男子的交易",
                type = "give_clue",
            },
            {
                node = "ch04_li_trace_4",
                type = "goto",
            },
        },
    id = "ch04_li_trace_3",
}

M.nodes["ch04_li_trace_4"] = {
    cmds = {
            {
                action = "add",
                clue_id = "li_trace_mountain_trap",
                title = "大雁山的陷阱",
                type = "give_clue",
            },
            {
                node = "ch04_li_reasoning_text",
                type = "goto",
            },
        },
    id = "ch04_li_trace_4",
}

M.nodes["ch04_li_reasoning_text"] = {
    cmds = {
            {
                mode = "modal",
                text = "【推理连线】\n第 1 次：旧风衣与笔记本 + 李建国失踪记录——他就是失踪的私家侦探李建国。\n第 2 次：攥紧的右手 + 医院的长椅——他攥着女儿的缴费单，急需一大笔手术费。\n第 3 次：相机与录音笔 + 戴帽男子的交易——他拿灵灵的钱调查宝聚永，又拿宝聚永的钱出卖灵灵行踪。\n第 4 次：念叨「不够」+ 大雁山的陷阱 + 大雁山不明尸体报道 + 全部关联——他想勒索更多钱带女儿离开，却被宝聚永在大雁山设局杀害。他不是恶鬼，而是在绝境中做出错误选择的父亲。",
                type = "system_message",
            },
            {
                node = "ch04_alley_reasoning_stub",
                type = "goto",
            },
        },
    id = "ch04_li_reasoning_text",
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
                text = "四次连线全部正确，怨气护盾进度达到 100%。李建国的执念是女儿的手术费还没凑够：他接受灵灵的委托调查宝聚永，又收下宝聚永的钱出卖灵灵行踪；当他发现宝聚永要杀灵灵后，又想勒索更多钱带女儿离开，最终在大雁山被设局杀害。",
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
                text = "怨气护盾已经破除。亡魂身上的阴气开始消散，露出他真实的脸——一张疲惫、焦虑的脸，眼睛里没有恶意，只有走投无路的茫然。",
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
                text = "他看着赵叶，嘴唇动了动。",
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
                speaker = "李建国",
                text = "钱……还没凑够……我女儿……",
                type = "say",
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
                key = "ch04_li_memories_complete",
                type = "set_flag",
                value = true,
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
                            text = "超度（安抚他的执念，告诉他女儿会有人照顾）",
                        },
                        {
                            ["goto"] = "ch04_alley_slay",
                            id = "opt_slay",
                            text = "灭杀（直接打散他的残魂）",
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
                text = "赵叶沉默了几秒，看着李建国疲惫的脸。",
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
                text = "你女儿……会有人照顾的。杀害你的人，最终都会得到惩罚。你不用再撑着了。",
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
                text = "那就好。我还以为……没人管她了。笔记本……我把笔记本……藏在大雁山……山涧左转……第三块石头下面……灵灵的事……都在里面……",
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
                text = "高级鬼怪已超度。灵力恢复 15。获得关键线索：李建国的临终遗言——笔记本藏在大雁山山涧左转第三块石头下面。",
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
                text = "李建国的身体开始变得透明。消散前，他慢慢松开右手——手心里是一张皱巴巴的病历单，上面写着「手术费：还差八万」。然后他彻底消散了。",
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
                text = "赵叶没有说话，直接甩出一张镇魂符。黄符命中亡魂的眉心，亡魂的身体猛地一震，然后开始碎裂。他发出一声凄厉的惨叫——不是怨恨，是绝望，像是在喊一个人的名字。",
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
                text = "「我女儿——」他的身体化为灰白色的灰烬，散落在地。灰烬中，一张皱巴巴的病历单飘了出来，上面写着「手术费：还差八万」，然后也化为了灰烬。",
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
                text = "高级鬼怪已灭杀。灵力恢复 25。获得负面状态：怨念反噬——灵力上限 -20%，生命值上限 -10%，持续到返回安全屋并完整休息一次。（无法获得李建国的临终遗言）",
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
                text = "李建国。灵灵雇他查宝聚永，他两头吃，最后被宝聚永在大雁山杀了。",
                type = "say",
            },
            {
                node = "ch04_alley_zft_question",
                type = "goto",
            },
        },
    id = "ch04_alley_zy6",
}

M.nodes["ch04_alley_zft_question"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "两头吃？",
                type = "say",
            },
            {
                node = "ch04_alley_zy_explain",
                type = "goto",
            },
        },
    id = "ch04_alley_zft_question",
}

M.nodes["ch04_alley_zy_explain"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "他拿了灵灵的钱调查宝聚永，又拿宝聚永的钱出卖灵灵的行踪。他女儿重病，需要手术费，灵灵给的钱不够。",
                type = "say",
            },
            {
                node = "ch04_alley_after_silence",
                type = "goto",
            },
        },
    id = "ch04_alley_zy_explain",
}

M.nodes["ch04_alley_after_silence"] = {
    cmds = {
            {
                text = "张风霆沉默了。周愿安走过来，看着李建国消散的方向，没有说话，但她的手攥紧了——她想起了自己的母亲。",
                type = "narration",
            },
            {
                node = "ch04_alley_stone_gate",
                type = "goto",
            },
        },
    id = "ch04_alley_after_silence",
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
                speaker = "赵叶",
                text = "他说他把笔记本藏在大雁山，山涧左转，第三块石头下面。灵灵的事，都在里面。",
                type = "say",
            },
            {
                node = "ch04_alley_stare",
                type = "goto",
            },
        },
    id = "ch04_alley_stone_dialog",
}

M.nodes["ch04_alley_stone_skip"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "他没来得及说什么。但他是在大雁山死的，笔记本大概率也藏在大雁山。我们得去一趟。",
                type = "say",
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

