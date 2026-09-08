-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: story2.docx（用户提供）
-- 章节: ch03
-- 生成时间: 2026-09-08 07:46:18
-- ============================================================================

local M = {}

M.chapter = "ch03"
M.source_file = "story2.docx（用户提供）"
M.ENTRY_NODE = "ch03_alley_enter"

M.nodes = {}

M.nodes["ch03_alley_enter"] = {
    cmds = {
            {
                text = "小巷很窄，两边是老旧的居民楼，路灯坏了一盏，光线昏暗。地上有积水，倒映着昏黄的灯光。赵叶走了大约二十米，停下来。",
                type = "narration",
            },
            {
                node = "ch03_alley_enter_scene",
                type = "goto",
            },
        },
    id = "ch03_alley_enter",
}

M.nodes["ch03_alley_enter_scene"] = {
    cmds = {
            {
                scene = "ch03_residential_alley",
                type = "set_scene",
            },
            {
                node = "ch03_alley_sense",
                type = "goto",
            },
        },
    id = "ch03_alley_enter_scene",
}

M.nodes["ch03_alley_sense"] = {
    cmds = {
            {
                text = "他没有回头，但他的阴阳眼已经看到了——巷子深处的阴影里，有一团灰白色的阴气，比普通游魂浓得多，正在慢慢蠕动。",
                type = "narration",
            },
            {
                node = "ch03_alley_think",
                type = "goto",
            },
        },
    id = "ch03_alley_sense",
}

M.nodes["ch03_alley_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不是跟踪者。是鬼。高阶的。",
                type = "thought",
            },
            {
                node = "ch03_doctor_appearance",
                type = "goto",
            },
        },
    id = "ch03_alley_think",
}

M.nodes["ch03_doctor_appearance"] = {
    cmds = {
            {
                text = "赵叶转过身。一个老人从阴影里走出来。他穿着一件洗得发白的白大褂，口袋里插着钢笔和手电筒，脖子上挂着听诊器。他的脸很模糊，像被一层雾气罩着，但能看出年纪很大——六十多岁，背微驼。他的左手始终握着听诊器，右手垂在身侧，指尖有暗红色的血迹。",
                type = "narration",
            },
            {
                node = "ch03_doctor_encounter",
                type = "goto",
            },
        },
    id = "ch03_doctor_appearance",
}

M.nodes["ch03_doctor_encounter"] = {
    cmds = {
            {
                mode = "modal",
                text = "遭遇高级鬼怪。",
                type = "system_message",
            },
            {
                node = "ch03_doctor_mutter",
                type = "goto",
            },
        },
    id = "ch03_doctor_encounter",
}

M.nodes["ch03_doctor_mutter"] = {
    cmds = {
            {
                speaker = "老医生",
                text = "病人……病人……",
                type = "say",
            },
            {
                node = "ch03_doctor_attack",
                type = "goto",
            },
        },
    id = "ch03_doctor_mutter",
}

M.nodes["ch03_doctor_attack"] = {
    cmds = {
            {
                text = "赵叶没有犹豫，抬手甩出一张封灵符。黄符命中老人的胸口，爆发出一团灵光。老人被震得后退一步，但身上的灰白色阴气只是晃了晃，没有消散。赵叶又甩出两张符，一张封灵，一张镇魂。老人的动作慢了下来，但阴气依然浓稠——他的血量被锁在一半，所有攻击都无法造成有效伤害。",
                type = "narration",
            },
            {
                node = "ch03_doctor_shield_notice",
                type = "goto",
            },
        },
    id = "ch03_doctor_attack",
}

M.nodes["ch03_doctor_shield_notice"] = {
    cmds = {
            {
                mode = "modal",
                text = "怨气护盾已触发。目标 HP 锁定 50%，所有攻击伤害为 0。\n破解方式：使用「溯魂」读取目标生前记忆，通过推理连线破除怨气护盾。",
                type = "system_message",
            },
            {
                node = "ch03_alley_battle_cp",
                type = "goto",
            },
        },
    id = "ch03_doctor_shield_notice",
}

M.nodes["ch03_alley_battle_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch03_alley_battle_stub",
                type = "goto",
            },
        },
    id = "ch03_alley_battle_cp",
}

M.nodes["ch03_alley_battle_stub"] = {
    cmds = {
            {
                battle_id = "ch03_alley_fight",
                result = "win",
                type = "battle_stub",
            },
            {
                node = "ch03_doctor_soul_cast",
                type = "goto",
            },
        },
    id = "ch03_alley_battle_stub",
}

M.nodes["ch03_doctor_soul_cast"] = {
    cmds = {
            {
                text = "赵叶收起符纸，闭上眼睛，将灵力注入双眼——溯魂。他的意识侵入了老人的残魂。",
                type = "narration",
            },
            {
                node = "ch03_doctor_observations",
                type = "goto",
            },
        },
    id = "ch03_doctor_soul_cast",
}

M.nodes["ch03_doctor_observations"] = {
    cmds = {
            {
                mode = "modal",
                text = "【观察线索】\n1. 洗白的白大褂——口袋里插着钢笔和手电筒，袖口有陈旧药渍。\n2. 攥着听诊器——攻击时也不松开，像在抓着救命的东西。\n3. 不瞄准要害——手术刀和针管只划手臂和肩膀，像在做手术而不是杀人。\n4. 念叨「病人」——攻击时反复轻声念叨，像在自言自语。",
                type = "system_message",
            },
            {
                node = "ch03_doctor_obs_1",
                type = "goto",
            },
        },
    id = "ch03_doctor_observations",
}

M.nodes["ch03_doctor_obs_1"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_white_coat",
                title = "洗白的白大褂",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_obs_2",
                type = "goto",
            },
        },
    id = "ch03_doctor_obs_1",
}

M.nodes["ch03_doctor_obs_2"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_stethoscope",
                title = "攥着听诊器",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_obs_3",
                type = "goto",
            },
        },
    id = "ch03_doctor_obs_2",
}

M.nodes["ch03_doctor_obs_3"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_avoids_vitals",
                title = "不瞄准要害",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_obs_4",
                type = "goto",
            },
        },
    id = "ch03_doctor_obs_3",
}

M.nodes["ch03_doctor_obs_4"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_muttering_patient",
                title = "念叨「病人」",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_traces",
                type = "goto",
            },
        },
    id = "ch03_doctor_obs_4",
}

M.nodes["ch03_doctor_traces"] = {
    cmds = {
            {
                mode = "modal",
                text = "【溯魂线索】\n1. 诊所的灯——极小的诊所挂着「医者仁心」，门牌写着「24 小时应诊」。\n2. 半夜的敲门声——深夜有人急促敲门，他披衣出来，说「来了来了，别急」。\n3. 不流血的伤口——针线穿过病人的皮肤，却没有血渗出来；病人在笑。\n4. 最后一针——他剪断缝线后被扼住喉咙，倒地时仍说「还有病人……没看完……」。",
                type = "system_message",
            },
            {
                node = "ch03_doctor_trace_1",
                type = "goto",
            },
        },
    id = "ch03_doctor_traces",
}

M.nodes["ch03_doctor_trace_1"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_clinic_light",
                title = "诊所的灯",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_trace_2",
                type = "goto",
            },
        },
    id = "ch03_doctor_trace_1",
}

M.nodes["ch03_doctor_trace_2"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_midnight_knock",
                title = "半夜的敲门声",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_trace_3",
                type = "goto",
            },
        },
    id = "ch03_doctor_trace_2",
}

M.nodes["ch03_doctor_trace_3"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_bloodless_wound",
                title = "不流血的伤口",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_trace_4",
                type = "goto",
            },
        },
    id = "ch03_doctor_trace_3",
}

M.nodes["ch03_doctor_trace_4"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_last_stitch",
                title = "最后一针",
                type = "give_clue",
            },
            {
                node = "ch03_doctor_reasoning_text",
                type = "goto",
            },
        },
    id = "ch03_doctor_trace_4",
}

M.nodes["ch03_doctor_reasoning_text"] = {
    cmds = {
            {
                mode = "modal",
                text = "【推理连线】\n第 1 次：洗白的白大褂 + 诊所的灯——他是医生，死在仍亮着灯的诊所里。\n第 2 次：攥着听诊器 + 半夜的敲门声——他半夜应诊，死时仍握着职业象征。\n第 3 次：不瞄准要害 + 不流血的伤口——他不是在攻击，而是在「治疗」。\n第 4 次：念叨「病人」+ 最后一针 + 全部关联——他是社区老医生，半夜救治宝聚永成员时发现伤口异常而被灭口。死后仍认为还有病人没看完；他把人当成需要处理的伤口，并无恶意。",
                type = "system_message",
            },
            {
                node = "ch03_doctor_reasoning_stub",
                type = "goto",
            },
        },
    id = "ch03_doctor_reasoning_text",
}

M.nodes["ch03_doctor_reasoning_stub"] = {
    cmds = {
            {
                battle_id = "ch03_doctor_reasoning",
                result = "win",
                type = "battle_stub",
            },
            {
                node = "ch03_doctor_truth",
                type = "goto",
            },
        },
    id = "ch03_doctor_reasoning_stub",
}

M.nodes["ch03_doctor_truth"] = {
    cmds = {
            {
                text = "四次连线全部正确，怨气护盾进度达到 100%。赵叶终于明白：老人一辈子救人，半夜应诊时发现宝聚永成员的伤口异常而被灭口；他死后仍在等待下一个病人。",
                type = "narration",
            },
            {
                node = "ch03_doctor_truth_clue",
                type = "goto",
            },
        },
    id = "ch03_doctor_truth",
}

M.nodes["ch03_doctor_truth_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "doctor_truth",
                title = "老医生的执念",
                type = "give_clue",
            },
            {
                node = "ch03_alley_battle_settle",
                type = "goto",
            },
        },
    id = "ch03_doctor_truth_clue",
}

M.nodes["ch03_alley_battle_settle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch03_alley_win",
                            id = "opt_alley_win",
                            text = "胜利并继续",
                        },
                        {
                            ["goto"] = "ch03_alley_lose",
                            id = "opt_alley_lose",
                            text = "失败并回退检查点",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch03_alley_battle_settle",
}

M.nodes["ch03_alley_lose"] = {
    cmds = {
            {
                type = "auto_reload",
            },
        },
    id = "ch03_alley_lose",
}

M.nodes["ch03_alley_lose_fallback"] = {
    cmds = {
            {
                node = "ch03_alley_sense",
                type = "goto",
            },
        },
    id = "ch03_alley_lose_fallback",
}

M.nodes["ch03_alley_win"] = {
    cmds = {
            {
                text = "怨气护盾破除。老人身上的灰白色阴气开始消散，露出一张苍老、疲惫的脸。他的眼睛里没有恶意，只有困惑和疲惫。他看着赵叶，嘴唇动了动。",
                type = "narration",
            },
            {
                node = "ch03_doctor_patient_line",
                type = "goto",
            },
        },
    id = "ch03_alley_win",
}

M.nodes["ch03_doctor_patient_line"] = {
    cmds = {
            {
                speaker = "老医生",
                text = "病人……还有吗？",
                type = "say",
            },
            {
                node = "ch03_doctor_mercy_choice",
                type = "goto",
            },
        },
    id = "ch03_doctor_patient_line",
}

M.nodes["ch03_doctor_mercy_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch03_doctor_mercy",
                            id = "opt_doctor_mercy",
                            text = "超度（告诉他没有病人了，引导他放下执念）",
                        },
                        {
                            ["goto"] = "ch03_doctor_slay",
                            id = "opt_doctor_slay",
                            text = "灭杀（直接打散他的残魂）",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch03_doctor_mercy_choice",
}

M.nodes["ch03_doctor_mercy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "没有了。今晚没有病人了。你可以休息了。",
                type = "say",
            },
            {
                node = "ch03_doctor_mercy_response",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy",
}

M.nodes["ch03_doctor_mercy_response"] = {
    cmds = {
            {
                text = "老人愣了一下，像是听懂了。他低头看了看自己的白大褂，又看了看手里的听诊器，忽然笑了——很轻，很释然。",
                type = "narration",
            },
            {
                node = "ch03_doctor_mercy_line",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy_response",
}

M.nodes["ch03_doctor_mercy_line"] = {
    cmds = {
            {
                speaker = "老医生",
                text = "那就好。我还以为……还有人等着我。",
                type = "say",
            },
            {
                node = "ch03_doctor_mercy_gone",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy_line",
}

M.nodes["ch03_doctor_mercy_gone"] = {
    cmds = {
            {
                text = "他的身体开始变得透明，像一层被风吹散的雾。听诊器从他脖子上滑落，掉在地上，发出清脆的声响，然后也消失了。",
                type = "narration",
            },
            {
                node = "ch03_doctor_mercy_item",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy_gone",
}

M.nodes["ch03_doctor_mercy_item"] = {
    cmds = {
            {
                item_id = "old_stethoscope",
                type = "give_item",
            },
            {
                node = "ch03_doctor_mercy_toast",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy_item",
}

M.nodes["ch03_doctor_mercy_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "高级鬼怪已超度。灵力恢复 15。获得物品：陈旧的听诊器。",
                type = "system_message",
            },
            {
                node = "ch03_doctor_mercy_flag",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy_toast",
}

M.nodes["ch03_doctor_mercy_flag"] = {
    cmds = {
            {
                key = "ch03_doctor_mercy",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch03_alley_win_snake",
                type = "goto",
            },
        },
    id = "ch03_doctor_mercy_flag",
}

M.nodes["ch03_doctor_slay"] = {
    cmds = {
            {
                text = "赵叶没有说话，直接甩出一张镇魂符。黄符命中老人的眉心，老人的身体猛地一震，然后开始碎裂。他发出的惨叫不是怨恨，而是困惑，像是不明白为什么。",
                type = "narration",
            },
            {
                node = "ch03_doctor_slay_line",
                type = "goto",
            },
        },
    id = "ch03_doctor_slay",
}

M.nodes["ch03_doctor_slay_line"] = {
    cmds = {
            {
                speaker = "老医生",
                text = "为什么……我只是……想看完……最后一个病人……",
                type = "say",
            },
            {
                node = "ch03_doctor_slay_gone",
                type = "goto",
            },
        },
    id = "ch03_doctor_slay_line",
}

M.nodes["ch03_doctor_slay_gone"] = {
    cmds = {
            {
                text = "他的身体化为灰白色的灰烬，散落在地。",
                type = "narration",
            },
            {
                node = "ch03_doctor_slay_item",
                type = "goto",
            },
        },
    id = "ch03_doctor_slay_gone",
}

M.nodes["ch03_doctor_slay_item"] = {
    cmds = {
            {
                item_id = "broken_stethoscope",
                type = "give_item",
            },
            {
                node = "ch03_doctor_slay_toast",
                type = "goto",
            },
        },
    id = "ch03_doctor_slay_item",
}

M.nodes["ch03_doctor_slay_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "高级鬼怪已灭杀。灵力恢复 25。获得负面状态：怨念反噬——灵力上限 -20%，生命值上限 -10%，持续到返回安全屋并完整休息一次。获得物品：碎裂的听诊器。",
                type = "system_message",
            },
            {
                node = "ch03_doctor_slay_flag",
                type = "goto",
            },
        },
    id = "ch03_doctor_slay_toast",
}

M.nodes["ch03_doctor_slay_flag"] = {
    cmds = {
            {
                key = "ch03_doctor_slain",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch03_alley_win_snake",
                type = "goto",
            },
        },
    id = "ch03_doctor_slay_flag",
}

M.nodes["ch03_alley_win_snake"] = {
    cmds = {
            {
                text = "赵叶蹲下来，用阴阳眼查看地面——老人消散的地方，有一缕极淡的暗红色阴气，和市一中锚点石刻上的纹路同源，但更淡，像是被什么东西吸引过来的。",
                type = "narration",
            },
            {
                node = "ch03_alley_win_think",
                type = "goto",
            },
        },
    id = "ch03_alley_win_snake",
}

M.nodes["ch03_alley_win_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "锚点的影响。宝聚永的锚点已经布到了这附近，把附近的鬼物都扰动了。这个老医生……本来不该变成这样的。",
                type = "thought",
            },
            {
                node = "ch03_alley_win_item",
                type = "goto",
            },
        },
    id = "ch03_alley_win_think",
}

M.nodes["ch03_alley_win_item"] = {
    cmds = {
            {
                key = "ch03_doctor_battle_resolved",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch03_alley_win_out",
                type = "goto",
            },
        },
    id = "ch03_alley_win_item",
}

M.nodes["ch03_alley_win_out"] = {
    cmds = {
            {
                text = "赵叶站起来，拍了拍裤子上的灰，继续往巷子外面走。他知道，真正的接触还在后面。",
                type = "narration",
            },
            {
                node = "ch03_corner_enter",
                type = "goto",
            },
        },
    id = "ch03_alley_win_out",
}

M.nodes["ch03_corner_enter"] = {
    cmds = {
            {
                scene = "ch03_street_corner",
                type = "set_scene",
            },
            {
                node = "ch03_corner_enter_02",
                type = "goto",
            },
        },
    id = "ch03_corner_enter",
}

M.nodes["ch03_corner_enter_02"] = {
    cmds = {
            {
                text = "走出巷子，拐过一个街角，赵叶停住了。戴帽男子靠在对面的墙上，帽檐压得很低，手里夹着一根没点的烟。他像是在这儿等了很久了。赵叶没有动，手已经伸进了口袋，指尖触到了一张黄符。",
                type = "narration",
            },
            {
                node = "ch03_corner_hat1",
                type = "goto",
            },
        },
    id = "ch03_corner_enter_02",
}

M.nodes["ch03_corner_hat1"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "别紧张。我不是来打架的。两只低阶的，只是打个招呼。",
                type = "say",
            },
            {
                node = "ch03_corner_zy1",
                type = "goto",
            },
        },
    id = "ch03_corner_hat1",
}

M.nodes["ch03_corner_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你们在测试我。",
                type = "say",
            },
            {
                node = "ch03_corner_hat2",
                type = "goto",
            },
        },
    id = "ch03_corner_zy1",
}

M.nodes["ch03_corner_hat2"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "也可以这么说。我们需要知道你还有多少价值。毕竟……三年前你用了解封术之后，就从行疆旅社消失了。我们不确定你是废了，还是在藏拙。",
                type = "say",
            },
            {
                node = "ch03_corner_zy_think",
                type = "goto",
            },
        },
    id = "ch03_corner_hat2",
}

M.nodes["ch03_corner_zy_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "他知道解封术是我用的……",
                type = "thought",
            },
            {
                node = "ch03_corner_hat_usb",
                type = "goto",
            },
        },
    id = "ch03_corner_zy_think",
}

M.nodes["ch03_corner_hat_usb"] = {
    cmds = {
            {
                text = "戴帽男子把烟放进嘴里，还是没点。他从口袋里掏出一个东西，扔给赵叶。赵叶伸手接住——是一个旧的 U 盘，金属外壳，上面贴着一张小标签，写着「12-25」。",
                type = "narration",
            },
            {
                node = "ch03_corner_hat_usb_line",
                type = "goto",
            },
        },
    id = "ch03_corner_hat_usb",
}

M.nodes["ch03_corner_hat_usb_line"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "灵灵三年前最后去过的地方，都在里面。她在查解封术的事，也在查我们。你想知道真相，就自己去看。",
                type = "say",
            },
            {
                node = "ch03_corner_hat_usb_item",
                type = "goto",
            },
        },
    id = "ch03_corner_hat_usb_line",
}

M.nodes["ch03_corner_hat_usb_item"] = {
    cmds = {
            {
                item_id = "bjo_usb",
                type = "give_item",
            },
            {
                node = "ch03_corner_zy2",
                type = "goto",
            },
        },
    id = "ch03_corner_hat_usb_item",
}

M.nodes["ch03_corner_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你们杀了她。",
                type = "say",
            },
            {
                node = "ch03_corner_hat3",
                type = "goto",
            },
        },
    id = "ch03_corner_zy2",
}

M.nodes["ch03_corner_hat3"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "是因果杀了她。她阻碍了因果的运转，她的死是因果的一部分。",
                type = "say",
            },
            {
                node = "ch03_corner_hat4",
                type = "goto",
            },
        },
    id = "ch03_corner_hat3",
}

M.nodes["ch03_corner_hat4"] = {
    cmds = {
            {
                text = "他的语气很平，像在陈述一个事实，没有任何情绪波动。赵叶攥紧了 U 盘，指节发白。",
                type = "narration",
            },
            {
                node = "ch03_corner_hat5",
                type = "goto",
            },
        },
    id = "ch03_corner_hat4",
}

M.nodes["ch03_corner_hat5"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "赵叶，我们比行疆旅社更了解你。你做过什么，我们都知道。你想做什么，我们也知道。你想取代山神，对吗？你想建立新秩序。我们可以帮你。",
                type = "say",
            },
            {
                node = "ch03_corner_hat_recruit_clue",
                type = "goto",
            },
        },
    id = "ch03_corner_hat5",
}

M.nodes["ch03_corner_hat_recruit_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "hat_recruit",
                title = "戴帽男子的拉拢",
                type = "give_clue",
            },
            {
                node = "ch03_corner_hat6",
                type = "goto",
            },
        },
    id = "ch03_corner_hat_recruit_clue",
}

M.nodes["ch03_corner_hat6"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "你不用现在回答。你先看看 U 盘里的东西。想通了，来大雁山找我们。",
                type = "say",
            },
            {
                node = "ch03_corner_hat7",
                type = "goto",
            },
        },
    id = "ch03_corner_hat6",
}

M.nodes["ch03_corner_hat7"] = {
    cmds = {
            {
                text = "他转身要走，走了两步又停下来，背对着赵叶。",
                type = "narration",
            },
            {
                node = "ch03_corner_hat8",
                type = "goto",
            },
        },
    id = "ch03_corner_hat7",
}

M.nodes["ch03_corner_hat8"] = {
    cmds = {
            {
                speaker = "戴帽男子",
                text = "对了，那个女孩——周愿安。她比你想的聪明。你最好小心点。",
                type = "say",
            },
            {
                node = "ch03_corner_hat_leave",
                type = "goto",
            },
        },
    id = "ch03_corner_hat8",
}

M.nodes["ch03_corner_hat_leave"] = {
    cmds = {
            {
                text = "然后他走进了巷子深处的阴影里，消失了。赵叶站在原地，手里攥着 U 盘，很久没有动。",
                type = "narration",
            },
            {
                node = "ch03_corner_zy_back",
                type = "goto",
            },
        },
    id = "ch03_corner_hat_leave",
}

M.nodes["ch03_corner_zy_back"] = {
    cmds = {
            {
                text = "他把 U 盘放进口袋，转身往回走。",
                type = "narration",
            },
            {
                node = "ch03_goto_night",
                type = "goto",
            },
        },
    id = "ch03_corner_zy_back",
}

M.nodes["ch03_goto_night"] = {
    cmds = {
            {
                node = "ch03_night_enter",
                type = "goto",
            },
        },
    id = "ch03_goto_night",
}

return M

