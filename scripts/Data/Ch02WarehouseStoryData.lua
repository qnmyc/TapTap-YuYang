-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch02
-- 生成时间: 2026-09-06 16:19:13
-- ============================================================================

local M = {}

M.chapter = "ch02"
M.source_file = "docs/story_原始文案_UTF8.txt"
M.ENTRY_NODE = "ch02_wh_approach"

M.nodes = {}

M.nodes["ch02_wh_approach"] = {
    cmds = {
            {
                text = "旧仓库的门虚掩着，里面黑洞洞的，一股霉味和旧皮革的味道从门缝里渗出来。赵叶推开门走了进去。瘪了气的篮球、生锈的单杠部件，墙角结着蛛网。",
                type = "narration",
            },
            {
                node = "ch02_wh_approach_scene",
                type = "goto",
            },
        },
    id = "ch02_wh_approach",
}

M.nodes["ch02_wh_approach_scene"] = {
    cmds = {
            {
                scene = "ch02_old_warehouse",
                type = "set_scene",
            },
            {
                node = "ch02_wh_approach_end",
                type = "goto",
            },
        },
    id = "ch02_wh_approach_scene",
}

M.nodes["ch02_wh_approach_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_wh_approach_end",
}

M.nodes["ch02_wh_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch02_enter_battle_story",
                            id = "opt_back_window",
                            text = "翻出仓库后窗（进入主线战斗）",
                        },
                        {
                            ["goto"] = "ch02_wh_back_campus",
                            id = "opt_back_campus",
                            text = "先返回校园",
                        },
                        {
                            ["goto"] = "ch02_wh_stay",
                            id = "opt_wh_look",
                            text = "查看仓库内部",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch02_wh_idle",
}

M.nodes["ch02_enter_battle_story"] = {
    cmds = {
            {
                node = "ch02_wh_mainline_confirm",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch02_enter_battle_story",
}

M.nodes["ch02_wh_stay"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "仓库里阴气最重的地方在后窗那头。先看看这两处痕迹，再翻出去。",
                type = "thought",
            },
            {
                node = "ch02_wh_idle",
                type = "goto",
            },
        },
    id = "ch02_wh_stay",
}

M.nodes["ch02_wh_back_campus"] = {
    cmds = {
            {
                scene = "ch02_school_campus",
                type = "set_scene",
            },
            {
                node = "ch02_wh_back_campus_end",
                type = "goto",
            },
        },
    id = "ch02_wh_back_campus",
}

M.nodes["ch02_wh_back_campus_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_wh_back_campus_end",
}

M.nodes["ch02_wh_bar_first"] = {
    cmds = {
            {
                text = "生锈的单杠部件：若开启阴阳眼，会看到单杠上缠绕着一缕极细的灰白色雾气——鬼物残留的气息。它们曾在此处停留过。",
                type = "narration",
            },
            {
                node = "ch02_wh_bar_repeat",
                type = "goto",
            },
        },
    id = "ch02_wh_bar_first",
}

M.nodes["ch02_wh_bar_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_wh_bar_repeat",
}

M.nodes["ch02_wh_corner_first"] = {
    cmds = {
            {
                text = "墙角：有一滩干涸的暗色水渍，旁边散落着几根烟头。赵叶蹲下身捡起一根——烟头滤嘴上印着三道细金线。",
                type = "narration",
            },
            {
                node = "ch02_wh_corner_02",
                type = "goto",
            },
        },
    id = "ch02_wh_corner_first",
}

M.nodes["ch02_wh_corner_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "又是三道金线。和废车棚地上那根一样。戴帽男子曾在这里长时间停留。",
                type = "thought",
            },
            {
                node = "ch02_wh_corner_clue",
                type = "goto",
            },
        },
    id = "ch02_wh_corner_02",
}

M.nodes["ch02_wh_corner_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "golden_cig",
                title = "三道金线的烟头",
                type = "give_clue",
            },
            {
                node = "ch02_wh_corner_repeat",
                type = "goto",
            },
        },
    id = "ch02_wh_corner_clue",
}

M.nodes["ch02_wh_corner_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_wh_corner_repeat",
}

M.nodes["ch02_wh_mainline_confirm"] = {
    cmds = {
            {
                mode = "modal",
                text = "【进入主线】前方即将触发战斗剧情。请确认：灵力值是否充足（建议 60% 以上）、是否已收集到足够的线索、是否准备好进入战斗。",
                type = "system_message",
            },
            {
                node = "ch02_wh_mainline_choice",
                type = "goto",
            },
        },
    id = "ch02_wh_mainline_confirm",
}

M.nodes["ch02_wh_mainline_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch02_wh_battle_cp",
                            id = "opt_battle_go",
                            text = "翻出后窗，进入战斗",
                        },
                        {
                            ["goto"] = "ch02_wh_idle",
                            id = "opt_battle_wait",
                            text = "再准备一下",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch02_wh_mainline_choice",
}

M.nodes["ch02_wh_battle_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch02_wh_battle_scene",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_cp",
}

M.nodes["ch02_wh_battle_scene"] = {
    cmds = {
            {
                text = "赵叶翻出仓库后窗，落地的瞬间，阴阳眼自动触发。屏幕边缘泛起青光，车棚天花板上的景象清晰起来——四五个灰白色的人形轮廓贴在天花板上，四肢反折，像蜘蛛一样爬行。皮肤是半透明的灰白，像被水泡发的尸体。",
                type = "narration",
            },
            {
                node = "ch02_wh_battle_scene2",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_scene",
}

M.nodes["ch02_wh_battle_scene2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "爬壁鬼。不是自然形成的游魂——是被人用禁术固定过的。四只……不对，五只。角落里还蜷着一只。",
                type = "thought",
            },
            {
                node = "ch02_wh_battle_yuanan",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_scene2",
}

M.nodes["ch02_wh_battle_yuanan"] = {
    cmds = {
            {
                text = "赵叶的目光扫过车棚尽头——一个穿校服的女孩缩在雨披和阴影的夹缝里，书包抱在胸前。周愿安。她的右手从口袋里摸出一小片黄色的三角形符纸贴在胸口，符纸微微发亮，但亮度正在以肉眼可见的速度衰减。",
                type = "narration",
            },
            {
                node = "ch02_wh_battle_yuanan_think",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_yuanan",
}

M.nodes["ch02_wh_battle_yuanan_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "护身符……灵力快散了，撑不过三十秒。那符纸的折法——我见过。",
                type = "thought",
            },
            {
                node = "ch02_wh_battle_stub",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_yuanan_think",
}

M.nodes["ch02_wh_battle_stub"] = {
    cmds = {
            {
                battle_id = "ch02_wall_climber",
                result = "win",
                type = "battle_stub",
            },
            {
                node = "ch02_wh_battle_reasoning",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_stub",
}

M.nodes["ch02_wh_battle_reasoning"] = {
    cmds = {
            {
                text = "那只折叠成两半的爬壁鬼从脊椎处涌出浓稠的黑雾，凝结成半透明的鳞片状屏障，将它整个包裹起来——怨气护盾。在护盾被打破前，所有攻击都无法造成实质伤害。赵叶进入「思维聚焦」，把已收集的线索一一连接：魇祟锚点石刻、周大伟工单、三道金线烟头、脊椎树根纹路、灰白脚印。",
                type = "narration",
            },
            {
                node = "ch02_wh_battle_reasoning_stub",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_reasoning",
}

M.nodes["ch02_wh_battle_reasoning_stub"] = {
    cmds = {
            {
                battle_id = "ch02_reasoning_shield",
                result = "win",
                type = "battle_stub",
            },
            {
                node = "ch02_wh_battle_settle",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_reasoning_stub",
}

M.nodes["ch02_wh_battle_settle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch02_wh_battle_win",
                            id = "opt_battle_win",
                            text = "胜利并继续",
                        },
                        {
                            ["goto"] = "ch02_wh_battle_lose",
                            id = "opt_battle_lose",
                            text = "失败并回退检查点",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch02_wh_battle_settle",
}

M.nodes["ch02_wh_battle_lose"] = {
    cmds = {
            {
                type = "auto_reload",
            },
        },
    id = "ch02_wh_battle_lose",
}

M.nodes["ch02_wh_battle_lose_fallback"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_wh_battle_lose_fallback",
}

M.nodes["ch02_wh_battle_win"] = {
    cmds = {
            {
                text = "怨气散了，执念却还在。赵叶咬破拇指，血符脱手飞出，贴在折叠鬼胸口。暗红色的光从内部炸开，灰白色的躯体碳化成灰烬，被巷雨冲散。地面上留下一小团焦黑的、仍在微微蠕动的树根状纹路——那是「定魂」禁术的核心残留。赵叶以符纸将它封存。",
                type = "narration",
            },
            {
                node = "ch02_wh_battle_win_item",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_win",
}

M.nodes["ch02_wh_battle_win_item"] = {
    cmds = {
            {
                item_id = "sealed_wall_climber_fragment",
                type = "give_item",
            },
            {
                node = "ch02_wh_battle_win_obsession",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_win_item",
}

M.nodes["ch02_wh_battle_win_obsession"] = {
    cmds = {
            {
                item_id = "enslaved_obsession",
                type = "give_item",
            },
            {
                node = "ch02_wh_battle_win_flag",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_win_obsession",
}

M.nodes["ch02_wh_battle_win_flag"] = {
    cmds = {
            {
                key = "ch02_battle_won",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch02_wh_battle_win_scene",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_win_flag",
}

M.nodes["ch02_wh_battle_win_scene"] = {
    cmds = {
            {
                text = "车棚周围的阴气迅速消散，阴阳眼自动关闭。赵叶朝周愿安走过去，在她面前站定。",
                type = "narration",
            },
            {
                node = "ch02_wh_zy_talisman_q",
                type = "goto",
            },
        },
    id = "ch02_wh_battle_win_scene",
}

M.nodes["ch02_wh_zy_talisman_q"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你刚才那个符。灵力快散了。叠了多久。",
                type = "say",
            },
            {
                node = "ch02_wh_yuanan_talisman_a",
                type = "goto",
            },
        },
    id = "ch02_wh_zy_talisman_q",
}

M.nodes["ch02_wh_yuanan_talisman_a"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "三年。临走之前叠的。",
                type = "say",
            },
            {
                node = "ch02_wh_zy_talisman_q2",
                type = "goto",
            },
        },
    id = "ch02_wh_yuanan_talisman_a",
}

M.nodes["ch02_wh_zy_talisman_q2"] = {
    cmds = {
            {
                text = "赵叶没有问「谁临走之前」。",
                type = "narration",
            },
            {
                node = "ch02_wh_zy_talisman_q3",
                type = "goto",
            },
        },
    id = "ch02_wh_zy_talisman_q2",
}

M.nodes["ch02_wh_zy_talisman_q3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "还有备用的吗。",
                type = "say",
            },
            {
                node = "ch02_wh_yuanan_talisman_a2",
                type = "goto",
            },
        },
    id = "ch02_wh_zy_talisman_q3",
}

M.nodes["ch02_wh_yuanan_talisman_a2"] = {
    cmds = {
            {
                text = "周愿安摇了摇头。",
                type = "narration",
            },
            {
                node = "ch02_wh_talisman_clue",
                type = "goto",
            },
        },
    id = "ch02_wh_yuanan_talisman_a2",
}

M.nodes["ch02_wh_talisman_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "yuanan_talisman",
                title = "周愿安的护身符",
                type = "give_clue",
            },
            {
                node = "ch02_wh_new_talisman",
                type = "goto",
            },
        },
    id = "ch02_wh_talisman_clue",
}

M.nodes["ch02_wh_new_talisman"] = {
    cmds = {
            {
                text = "赵叶从口袋里抽出一张新的黄符，折成同样的三角形，递给她。周愿安接过去，看了看折痕，放进口袋里，和那张旧的放在一起。",
                type = "narration",
            },
            {
                node = "ch02_wh_new_talisman_flag",
                type = "goto",
            },
        },
    id = "ch02_wh_new_talisman",
}

M.nodes["ch02_wh_new_talisman_flag"] = {
    cmds = {
            {
                key = "ch02_blank_talisman_given",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch02_wh_yuanan_witness",
                type = "goto",
            },
        },
    id = "ch02_wh_new_talisman_flag",
}

M.nodes["ch02_wh_yuanan_witness"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "刚才外面有人。一个男的，穿黑色衣服，站在校门口对面的路灯下面，戴帽子，帽檐压得很低。他看了我一眼——就是那一眼之后，眼睛开始疼，然后那些东西就全冒出来了。",
                type = "say",
            },
            {
                node = "ch02_wh_zy_witness_q",
                type = "goto",
            },
        },
    id = "ch02_wh_yuanan_witness",
}

M.nodes["ch02_wh_zy_witness_q"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "他看你的时候，你感觉到什么。",
                type = "say",
            },
            {
                node = "ch02_wh_yuanan_witness_a",
                type = "goto",
            },
        },
    id = "ch02_wh_zy_witness_q",
}

M.nodes["ch02_wh_yuanan_witness_a"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "像被什么东西碰了一下。不是碰身上，是碰眼睛后面。像有人用手指头在你眼球背面敲了一下。",
                type = "say",
            },
            {
                node = "ch02_wh_zy_witness_think",
                type = "goto",
            },
        },
    id = "ch02_wh_yuanan_witness_a",
}

M.nodes["ch02_wh_zy_witness_think"] = {
    cmds = {
            {
                text = "赵叶的手指在口袋里攥紧了。强行开启阴阳眼——这需要至少十年以上的修为打底，而且对受术者的眼睛有损伤。如果多来几次，她的视力会不可逆地下降，甚至可能失明。他看了一眼她虹膜边缘还未消退的血丝，没有说什么。",
                type = "narration",
            },
            {
                node = "ch02_wh_zy_leave",
                type = "goto",
            },
        },
    id = "ch02_wh_zy_witness_think",
}

M.nodes["ch02_wh_zy_leave"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "跟我走。你学校那个陈主任还在跟我朋友扯皮，我们先把你带出去。",
                type = "say",
            },
            {
                node = "ch02_wh_leave_warehouse",
                type = "goto",
            },
        },
    id = "ch02_wh_zy_leave",
}

M.nodes["ch02_wh_leave_warehouse"] = {
    cmds = {
            {
                text = "周愿安接过他递来的外套披上。外套太大了，袖子空荡荡地垂着。她把书包抱在怀里，跟着他穿过仓库，走进教学楼侧门的过道。赵叶隔着窗户看了一眼——张风霆正在跟陈蓉比画着什么，脸上的表情诚恳得像真的一样。",
                type = "narration",
            },
            {
                node = "ch02_wh_leave_office",
                type = "goto",
            },
        },
    id = "ch02_wh_leave_warehouse",
}

M.nodes["ch02_wh_leave_office"] = {
    cmds = {
            {
                text = "赵叶敲了敲教务处的门，推门进去。「在洗手间门口碰见她了，摔了一跤，孩子说不太舒服，想请半天假。」陈蓉看了看浑身湿透、脸色发白的周愿安，嘴唇动了动，最终还是抽出请假条签了字。",
                type = "narration",
            },
            {
                node = "ch02_wh_guardroom_offer",
                type = "goto",
            },
        },
    id = "ch02_wh_leave_office",
}

M.nodes["ch02_wh_guardroom_offer"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch02_sun_enter",
                            id = "opt_go_sun",
                            text = "去传达室找老孙",
                        },
                        {
                            ["goto"] = "ch02_leave_school",
                            id = "opt_skip_sun",
                            text = "先离开学校",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch02_wh_guardroom_offer",
}

M.nodes["ch02_sun_enter"] = {
    cmds = {
            {
                text = "赵叶推开传达室的门。老孙正坐在椅子上，面前的手机屏幕亮着短视频，但他没有在看。他抬起头，看见赵叶，眼神里闪过一丝复杂的东西。",
                type = "narration",
            },
            {
                node = "ch02_sun_q1",
                type = "goto",
            },
        },
    id = "ch02_sun_enter",
}

M.nodes["ch02_sun_q1"] = {
    cmds = {
            {
                speaker = "老孙",
                text = "你是……愿安那孩子的亲戚？",
                type = "say",
            },
            {
                node = "ch02_sun_note_show",
                type = "goto",
            },
        },
    id = "ch02_sun_q1",
}

M.nodes["ch02_sun_note_show"] = {
    cmds = {
            {
                text = "赵叶把那张字条放在桌上：「周大伟托您转交过东西给她。」老孙沉默了很长时间。他摘下老花镜，用衣角擦了擦。",
                type = "narration",
            },
            {
                node = "ch02_sun_a1",
                type = "goto",
            },
        },
    id = "ch02_sun_note_show",
}

M.nodes["ch02_sun_a1"] = {
    cmds = {
            {
                speaker = "老孙",
                text = "大伟是我工友。十几年前在第三建筑工程队，我俩一个班组的。后来我不干工地了，托人找了这学校的保安活儿。大伟四年前来学校施工，认出了我。他说，如果有一天他不能来学校接愿安了，就让我把那个铁盒子交给她。盒子是他媳妇留下的，说能保佑愿安。",
                type = "say",
            },
            {
                node = "ch02_sun_q2",
                type = "goto",
            },
        },
    id = "ch02_sun_a1",
}

M.nodes["ch02_sun_q2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "他出事之前，有没有什么反常。",
                type = "say",
            },
            {
                node = "ch02_sun_a2",
                type = "goto",
            },
        },
    id = "ch02_sun_q2",
}

M.nodes["ch02_sun_a2"] = {
    cmds = {
            {
                speaker = "老孙",
                text = "出事？他出什么事了？……他最后一次来学校，是去年秋天。站在校门口，也不进来，说来看看愿安。他一直看到放学铃响，看见愿安从教学楼出来，才转身走了。",
                type = "say",
            },
            {
                node = "ch02_sun_a3",
                type = "goto",
            },
        },
    id = "ch02_sun_a2",
}

M.nodes["ch02_sun_a3"] = {
    cmds = {
            {
                speaker = "老孙",
                text = "他走的时候，我看见有个人在校门外等他。戴帽子的，穿黑衣服。大伟看见那个人，脸色就变了。他走过去，两个人一起上了路边一辆黑车。我再没见过大伟。",
                type = "say",
            },
            {
                node = "ch02_sun_clue",
                type = "goto",
            },
        },
    id = "ch02_sun_a3",
}

M.nodes["ch02_sun_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "zhou_last_whereabouts",
                title = "周大伟的最后行踪",
                type = "give_clue",
            },
            {
                node = "ch02_sun_think",
                type = "goto",
            },
        },
    id = "ch02_sun_clue",
}

M.nodes["ch02_sun_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "去年秋天。到现在，半年多。周大伟的肉身「没有人管」——时间对得上。",
                type = "thought",
            },
            {
                node = "ch02_sun_card",
                type = "goto",
            },
        },
    id = "ch02_sun_think",
}

M.nodes["ch02_sun_card"] = {
    cmds = {
            {
                item_id = "old_sun_card",
                type = "give_item",
            },
            {
                node = "ch02_leave_school",
                type = "goto",
            },
        },
    id = "ch02_sun_card",
}

M.nodes["ch02_leave_school"] = {
    cmds = {
            {
                text = "走出校门的时候，雨已经小了很多。周愿安走在赵叶和张风霆中间，身上披着赵叶那件对她来说过大的外套。张风霆凑近赵叶，压低声音：「出了什么事。」赵叶目视前方：「上车说。」",
                type = "narration",
            },
            {
                node = "ch02_leave_blackcar",
                type = "goto",
            },
        },
    id = "ch02_leave_school",
}

M.nodes["ch02_leave_blackcar"] = {
    cmds = {
            {
                text = "他注意到周愿安的脚步停了一下，目光朝马路对面扫了一眼又迅速收回。那边停着一辆黑色轿车，车窗贴着深色的膜，车灯是灭的，但发动机位置有淡淡的热浪扭曲——车没熄火，里面有人。雨刷动了一下，刮掉挡风玻璃上的积水，又停了。像一个人在窗帘后面掀开一条缝。",
                type = "narration",
            },
            {
                node = "ch02_leave_car_ride",
                type = "goto",
            },
        },
    id = "ch02_leave_blackcar",
}

M.nodes["ch02_leave_car_ride"] = {
    cmds = {
            {
                text = "张风霆发动车子，驶离了市一中门口。后视镜里，那辆黑色轿车在雨幕中越来越小，始终没有动过。但赵叶知道它不会一直不动。",
                type = "narration",
            },
            {
                node = "ch02_leave_yuanan_q",
                type = "goto",
            },
        },
    id = "ch02_leave_car_ride",
}

M.nodes["ch02_leave_yuanan_q"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "赵叶。我妈说过，如果有一天你来找我，就说明我爸也出事了。对吗。",
                type = "say",
            },
            {
                node = "ch02_leave_zy_a",
                type = "goto",
            },
        },
    id = "ch02_leave_yuanan_q",
}

M.nodes["ch02_leave_zy_a"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……对。",
                type = "say",
            },
            {
                node = "ch02_leave_yuanan_cry",
                type = "goto",
            },
        },
    id = "ch02_leave_zy_a",
}

M.nodes["ch02_leave_yuanan_cry"] = {
    cmds = {
            {
                text = "后座安静了几秒，然后周愿安说了一声「哦」，就一声，像听到一个早就知道答案的谜底。赵叶从后视镜里看见她把脸转向窗外，校服的领口微微抖动。她在哭，但没有声音。雨下了一路。",
                type = "narration",
            },
            {
                node = "ch02_safehouse_night",
                type = "goto",
            },
        },
    id = "ch02_leave_yuanan_cry",
}

M.nodes["ch02_safehouse_night"] = {
    cmds = {
            {
                scene = "ch02_safehouse_night",
                type = "set_scene",
            },
            {
                node = "ch02_safehouse_night_02",
                type = "goto",
            },
        },
    id = "ch02_safehouse_night",
}

M.nodes["ch02_safehouse_night_02"] = {
    cmds = {
            {
                text = "回到出租屋，天已经全黑了。周愿安坐在沙发上，身上还披着那件过大的外套，低着头，手指在膝盖上无意识地敲着，节奏很稳，像在数什么。矮桌上摆着从市一中带回来的东西——魇祟锚点石刻、封存的爬壁鬼残片、周愿安的旧试卷、老孙的名片。",
                type = "narration",
            },
            {
                node = "ch02_act2_complete_flag",
                type = "goto",
            },
        },
    id = "ch02_safehouse_night_02",
}

M.nodes["ch02_act2_complete_flag"] = {
    cmds = {
            {
                key = "ch02_act2_complete",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch02_act2_complete_cp",
                type = "goto",
            },
        },
    id = "ch02_act2_complete_flag",
}

M.nodes["ch02_act2_complete_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch02_act2_complete_banner",
                type = "goto",
            },
        },
    id = "ch02_act2_complete_cp",
}

M.nodes["ch02_act2_complete_banner"] = {
    cmds = {
            {
                mode = "banner",
                text = "第二幕·完 —— 市一中异常事件",
                type = "system_message",
            },
            {
                node = "ch02_act2_end",
                type = "goto",
            },
        },
    id = "ch02_act2_complete_banner",
}

M.nodes["ch02_act2_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_act2_end",
}

M.nodes["ch02_night_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch02_night_to_ch03",
                            id = "opt_start_ch03",
                            text = "审讯爬壁鬼残片（第三幕）",
                        },
                        {
                            ["goto"] = "ch02_night_look",
                            id = "opt_look_night",
                            text = "看看桌上的东西",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch02_night_idle",
}

M.nodes["ch02_night_to_ch03"] = {
    cmds = {
            {
                node = "ch03_safehouse_enter",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch02_night_to_ch03",
}

M.nodes["ch02_night_look"] = {
    cmds = {
            {
                text = "魇祟锚点石刻用破布包着，爬壁鬼残片封在黄符里，周愿安的旧试卷摊开在桌上，老孙的名片压在最下面。每一件，都指向同一个方向——大雁山。",
                type = "narration",
            },
            {
                node = "ch02_night_idle",
                type = "goto",
            },
        },
    id = "ch02_night_look",
}

return M

