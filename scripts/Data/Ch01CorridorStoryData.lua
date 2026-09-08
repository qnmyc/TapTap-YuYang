-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/对话(1).txt
-- 章节: ch01
-- 生成时间: 2026-09-08 08:13:32
-- ============================================================================

local M = {}

M.chapter = "ch01"
M.source_file = "docs/对话(1).txt"
M.ENTRY_NODE = "ch01_corr_enter"

M.nodes = {}

M.nodes["ch01_yard_enter"] = {
    id = "ch01_yard_enter",
    cmds = { { type = "enter_state", state = "STORY", node = "ch01_shed_sealed", terminal = true } },
}
M.nodes["ch01_yard_ready"] = {
    id = "ch01_yard_ready",
    cmds = {
        { type = "set_flag", key = "ch01_yard_sealed_done", value = true },
        { type = "goto", node = "ch01_yard_idle" },
    },
}
M.nodes["ch01_yard_idle"] = {
    id = "ch01_yard_idle",
    cmds = { { type = "end", mode = "state", state = "EXPLORATION" } },
}
M.nodes["ch01_yard_to_carport"] = {
    id = "ch01_yard_to_carport",
    cmds = { { type = "enter_state", state = "STORY", node = "ch01_shed_approach", terminal = true } },
}

M.nodes["ch01_corr_enter"] = {
    cmds = {
            {
                text = "赵叶推开出租屋的门，走进昏暗的楼道。外面隐约传来几声犬吠，在夜色中格外刺耳。",
                type = "narration",
            },
            {
                node = "ch01_corr_enter_scene",
                type = "goto",
            },
        },
    id = "ch01_corr_enter",
}

M.nodes["ch01_corr_enter_scene"] = {
    cmds = {
            {
                scene = "ch01_apartment_corridor",
                type = "set_scene",
            },
            {
                text = "头顶的白炽灯管忽明忽暗，发出细微的电流声。",
                type = "narration",
            },
            {
                speaker = "赵叶",
                text = "老房子通电时好时坏，经常这样。房东很早就说了要换线路，到现在也没换。",
                type = "thought",
            },
            {
                node = "ch01_corr_enter_end",
                type = "goto",
            },
        },
    id = "ch01_corr_enter_scene",
}

M.nodes["ch01_corr_enter_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_corr_enter_end",
}

M.nodes["ch01_corr_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_enter_shed_story",
                            id = "opt_to_shed",
                            text = "朝废车棚方向查看",
                        },
                        {
                            ["goto"] = "ch01_corr_stay",
                            id = "opt_stay_corr",
                            text = "在楼道里再看看",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_corr_idle",
}

M.nodes["ch01_corr_stay"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "楼道里灯忽明忽暗，不是久留的地方。邮箱……似乎塞着什么东西。",
                type = "thought",
            },
            {
                node = "ch01_corr_idle",
                type = "goto",
            },
        },
    id = "ch01_corr_stay",
}

M.nodes["ch01_enter_shed_story"] = {
    cmds = {
            {
                node = "ch01_shed_approach_direct",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch01_enter_shed_story",
}

M.nodes["ch01_shed_approach_direct"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "车棚那边……好像有什么东西在等我。",
                type = "thought",
            },
            {
                node = "ch01_shed_sealed",
                type = "goto",
            },
        },
    id = "ch01_shed_approach_direct",
}

M.nodes["ch01_corr_door_first"] = {
    cmds = {
            {
                text = "门上倒贴着一个“福”字。红纸已经褪色发白，边缘卷曲。",
                type = "narration",
            },
            {
                node = "ch01_corr_door_02",
                type = "goto",
            },
        },
    id = "ch01_corr_door_first",
}

M.nodes["ch01_corr_door_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "上个月也这样贴过。大爷在的时候还挺热闹，他孙子经常在旁边玩。就是人神神叨叨的，整天讲些所谓的“鬼故事”。讲的时候还老往我家门的方向看。",
                type = "thought",
            },
            {
                node = "ch01_corr_door_repeat",
                type = "goto",
            },
        },
    id = "ch01_corr_door_02",
}

M.nodes["ch01_corr_door_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_corr_door_repeat",
}

M.nodes["ch01_corr_ad_first"] = {
    cmds = {
            {
                text = "门上的小广告：开锁、疏通下水道、空调维修……小广告贴了一层又一层，被雨水泡过，字迹洇成模糊的一团。",
                type = "narration",
            },
            {
                node = "ch01_corr_ad_02",
                type = "goto",
            },
        },
    id = "ch01_corr_ad_first",
}

M.nodes["ch01_corr_ad_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "上个月才清理过，现在又贴满了。",
                type = "thought",
            },
            {
                node = "ch01_corr_ad_repeat",
                type = "goto",
            },
        },
    id = "ch01_corr_ad_02",
}

M.nodes["ch01_corr_ad_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_corr_ad_repeat",
}

M.nodes["ch01_corr_mailbox_first"] = {
    cmds = {
            {
                text = "邮箱：一楼楼梯间墙上嵌着一排锈迹斑斑的铁皮邮箱。赵叶的邮箱是306，锁早就坏了，半开着。",
                type = "narration",
            },
            {
                node = "ch01_corr_mailbox_02",
                type = "goto",
            },
        },
    id = "ch01_corr_mailbox_first",
}

M.nodes["ch01_corr_mailbox_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "里面似乎塞着什么东西……",
                type = "thought",
            },
            {
                node = "ch01_corr_letter_01",
                type = "goto",
            },
        },
    id = "ch01_corr_mailbox_02",
}

M.nodes["ch01_corr_letter_01"] = {
    cmds = {
            {
                text = "打开邮箱，发现两封信。展开信纸，抬头是行疆旅社的公章——一只展翅的鸿雁剪影。信一：致赵叶：经本社查证核实，你举报社员滥用黄静淑「解封术」一事属实。黄静淑在不当操作中，致使社内十余名老成员伤亡，情节严重。鉴于你举报有功，且历年社内综合考评均位列第一，经本社研究决定，特擢升你为第三队队长。望再接再厉。——行疆旅社事务处",
                type = "narration",
            },
            {
                node = "ch01_corr_letter_01_item",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_01",
}

M.nodes["ch01_corr_letter_01_item"] = {
    cmds = {
            {
                item_id = "xingjiang_promotion_letter",
                type = "give_item",
            },
            {
                node = "ch01_corr_letter_01_clue",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_01_item",
}

M.nodes["ch01_corr_letter_01_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "promotion_letter",
                title = "行疆旅社的擢升信",
                type = "give_clue",
            },
            {
                node = "ch01_corr_letter_02",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_01_clue",
}

M.nodes["ch01_corr_letter_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "举报黄老师之后我就退队了……这些应该也是当天发的。",
                type = "thought",
            },
            {
                node = "ch01_corr_letter_03",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_02",
}

M.nodes["ch01_corr_letter_03"] = {
    cmds = {
            {
                text = "第二封信没有公章，只有一张对折的纸条。纸质粗糙，像是从笔记本上撕下来的。字迹潦草，墨迹洇开：信二：遇周家父女，务必相助，小心…（后面模糊不清）",
                type = "narration",
            },
            {
                node = "ch01_corr_letter_04",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_03",
}

M.nodes["ch01_corr_letter_04"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "「遇周家父女，务必相助，小心」——小心什么？后面看不清了。",
                type = "thought",
            },
            {
                node = "ch01_corr_letter_05",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_04",
}

M.nodes["ch01_corr_letter_05"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不是正式信函。是有人私下塞进我邮箱的。行疆旅社的人到底想干什么？我都已经退队了。",
                type = "thought",
            },
            {
                node = "ch01_corr_letter_05_item",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_05",
}

M.nodes["ch01_corr_letter_05_item"] = {
    cmds = {
            {
                item_id = "anonymous_note_zhou",
                type = "give_item",
            },
            {
                node = "ch01_corr_clue_zhou",
                type = "goto",
            },
        },
    id = "ch01_corr_letter_05_item",
}

M.nodes["ch01_corr_clue_zhou"] = {
    cmds = {
            {
                action = "add",
                clue_id = "zhou_family",
                title = "周家父女",
                type = "give_clue",
            },
            {
                node = "ch01_enter_anomaly_story",
                type = "goto",
            },
        },
    id = "ch01_corr_clue_zhou",
}

M.nodes["ch01_enter_anomaly_story"] = {
    cmds = {
            {
                node = "ch01_corr_anomaly",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch01_enter_anomaly_story",
}

M.nodes["ch01_corr_anomaly"] = {
    cmds = {
            {
                text = "读完信，门口正对的一辆废弃车棚里传来窸窸窣窣的响声。赵叶抬起头。那团黑影彻底熄灭——灯不知道什么时候坏了。",
                type = "narration",
            },
            {
                node = "ch01_corr_anomaly_02",
                type = "goto",
            },
        },
    id = "ch01_corr_anomaly",
}

M.nodes["ch01_corr_anomaly_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "看不清……太黑了。门口好像有什么东西堵住了。",
                type = "thought",
            },
            {
                node = "ch01_corr_tutorial_yy",
                type = "goto",
            },
        },
    id = "ch01_corr_anomaly_02",
}

M.nodes["ch01_corr_tutorial_yy"] = {
    cmds = {
            {
                mode = "modal",
                text = "【教程·阴阳眼】你天生具备阴阳眼能力。开启阴阳眼后，可以看到鬼物的真实形态、残留的阴气痕迹。消耗：灵力每秒。可在 HUD 的阴阳眼按钮手动开关。",
                type = "system_message",
            },
            {
                key = "yinyang_unlocked",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_corr_surround_01",
                type = "goto",
            },
        },
    id = "ch01_corr_tutorial_yy",
}

M.nodes["ch01_corr_surround_01"] = {
    cmds = {
            {
                text = "赵叶本能地开启阴阳眼，屏幕边缘泛起一层微弱的青光。往前跑！血肉向内聚拢，四处摸索。赵叶只感觉自己被完全包围——柔软的、温热的，还带着微微的跳动。那些东西从四面八方挤压过来，没有固定的形状，像无数条被剥了皮的蛇纠缠在一起。",
                type = "narration",
            },
            {
                node = "ch01_corr_surround_02",
                type = "goto",
            },
        },
    id = "ch01_corr_surround_01",
}

M.nodes["ch01_corr_surround_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "好恶心……",
                type = "thought",
            },
            {
                node = "ch01_corr_soul_speak",
                type = "goto",
            },
        },
    id = "ch01_corr_surround_02",
}

M.nodes["ch01_corr_soul_speak"] = {
    cmds = {
            {
                speaker = "鬼魂",
                text = "去…………车棚…………我。",
                type = "say",
            },
            {
                node = "ch01_corr_surround_03",
                type = "goto",
            },
        },
    id = "ch01_corr_soul_speak",
}

M.nodes["ch01_corr_surround_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……不放开我，我怎么过去？",
                type = "thought",
            },
            {
                node = "ch01_corr_surround_04",
                type = "goto",
            },
        },
    id = "ch01_corr_surround_03",
}

M.nodes["ch01_corr_surround_04"] = {
    cmds = {
            {
                text = "那些东西贴着他的耳朵，呼出的气冰冷刺骨，声音却仿佛从很远的地方飘来。轻微挣扎。那血肉不但没有离开，反而聚拢得更紧。一团冰凉的东西贴上他的喉咙——",
                type = "narration",
            },
            {
                node = "ch01_corr_surround_05",
                type = "goto",
            },
        },
    id = "ch01_corr_surround_04",
}

M.nodes["ch01_corr_surround_05"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "得想办法摆脱这恶心的东西……",
                type = "thought",
            },
            {
                node = "ch01_pre_talisman_cp",
                type = "goto",
            },
        },
    id = "ch01_corr_surround_05",
}

M.nodes["ch01_pre_talisman_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch01_talisman_choice",
                type = "goto",
            },
        },
    id = "ch01_pre_talisman_cp",
}

M.nodes["ch01_talisman_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_talisman_win",
                            id = "opt_use_talisman",
                            text = "使用黄符",
                        },
                        {
                            ["goto"] = "ch01_talisman_death",
                            id = "opt_no_talisman",
                            text = "不使用黄符",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_talisman_choice",
}

M.nodes["ch01_talisman_win"] = {
    cmds = {
            {
                text = "血肉一样的东西猛然炸开，擦着胸口四散飞溅。灰白色的碎片落在地上，像被火烧过的纸灰，被风一吹就散了。",
                type = "narration",
            },
            {
                node = "ch01_talisman_win_flag",
                type = "goto",
            },
        },
    id = "ch01_talisman_win",
}

M.nodes["ch01_talisman_win_flag"] = {
    cmds = {
            {
                key = "ch01_talisman_used",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_talisman_win_02",
                type = "goto",
            },
        },
    id = "ch01_talisman_win_flag",
}

M.nodes["ch01_talisman_win_02"] = {
    cmds = {
            {
                mode = "toast",
                text = "系统提示：击杀低阶游魂·执念残片。",
                type = "system_message",
            },
            {
                node = "ch01_shed_aftermath",
                type = "goto",
            },
        },
    id = "ch01_talisman_win_02",
}

M.nodes["ch01_talisman_death"] = {
    cmds = {
            {
                text = "赵叶犹豫了一瞬。就这一瞬——那团血肉猛地收紧。喉咙被勒住了。呼吸困难。视线开始发黑。红色大字浮现：你被亡魂的执念勒死。亡魂没有恶意，只是太急切了。",
                type = "narration",
            },
            {
                node = "ch01_talisman_death_reload",
                type = "goto",
            },
        },
    id = "ch01_talisman_death",
}

M.nodes["ch01_talisman_death_reload"] = {
    cmds = {
            {
                type = "auto_reload",
            },
        },
    id = "ch01_talisman_death_reload",
}

M.nodes["ch01_shed_aftermath"] = {
    cmds = {
            {
                text = "血肉炸开后，灯突然又亮了。隔壁大爷的家门不知何时开了一条缝。原本倒贴的「福」字已经看不清了，歪歪扭扭还在继续蠕动，最后变成了一个「死」字。门缝里，半张脸贴了上来，又像液体一样顺流消失。",
                type = "narration",
            },
            {
                node = "ch01_shed_aftermath_02",
                type = "goto",
            },
        },
    id = "ch01_shed_aftermath",
}

M.nodes["ch01_shed_aftermath_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不是邻居大爷……是谁…",
                type = "thought",
            },
            {
                node = "ch01_shed_aftermath_03",
                type = "goto",
            },
        },
    id = "ch01_shed_aftermath_02",
}

M.nodes["ch01_shed_aftermath_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "总之，先离开这儿再说。",
                type = "thought",
            },
            {
                node = "ch01_shed_close_yy",
                type = "goto",
            },
        },
    id = "ch01_shed_aftermath_03",
}

M.nodes["ch01_shed_close_yy"] = {
    cmds = {
            {
                text = "他关闭阴阳眼。屏幕边缘的青光消退。灵力条的自动扣除停止。",
                type = "narration",
            },
            {
                node = "ch01_shed_sealed",
                type = "goto",
            },
        },
    id = "ch01_shed_close_yy",
}

M.nodes["ch01_shed_sealed"] = {
    cmds = {
            { type = "set_scene", scene = "ch01_building_yard" },
            {
                text = "赵叶向左右两边的车里钻去，却被无形的东西堵住。除了通往车棚的那一条通道，其余方向都像坠上了一堵不存在的墙。",
                type = "narration",
            },
            {
                node = "ch01_shed_sealed_scene",
                type = "goto",
            },
        },
    id = "ch01_shed_sealed",
}

M.nodes["ch01_shed_sealed_scene"] = {
    cmds = {
            {
                scene = "ch01_building_yard",
                type = "set_scene",
            },
            {
                node = "ch01_shed_sealed_02",
                type = "goto",
            },
        },
    id = "ch01_shed_sealed_scene",
}

M.nodes["ch01_shed_sealed_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "哪儿都出不去……除了车棚。",
                type = "thought",
            },
            {
                node = "ch01_shed_shadow_look",
                type = "goto",
            },
        },
    id = "ch01_shed_sealed_02",
}

M.nodes["ch01_shed_shadow_look"] = {
    cmds = {
            {
                text = "他转头看向那团蜷缩在废车棚里的黑影。",
                type = "narration",
            },
            {
                node = "ch01_shed_shadow_look_02",
                type = "goto",
            },
        },
    id = "ch01_shed_shadow_look",
}

M.nodes["ch01_shed_shadow_look_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "看来是专门冲我来的。",
                type = "thought",
            },
            {
                node = "ch01_yard_ready",
                type = "goto",
            },
        },
    id = "ch01_shed_shadow_look_02",
}

M.nodes["ch01_shed_approach"] = {
    cmds = {
            { type = "set_scene", scene = "ch01_abandoned_carport" },
            {
                text = "赵叶硬着头皮朝废车棚走去。废车棚的阴影里，那团黑影逐渐清晰——是一个掉了半张脸的阴魂。穿着旧工作服，上面印着模糊的字样：「涉川市第三建筑工程队」。胸口的布料被什么东西撕裂了，露出下面灰白色的、不再起伏的皮肤。",
                type = "narration",
            },
            {
                node = "ch01_shed_approach_yy",
                type = "goto",
            },
        },
    id = "ch01_shed_approach",
}

M.nodes["ch01_shed_approach_yy"] = {
    cmds = {
            {
                mode = "on",
                type = "set_yinyang",
            },
            {
                node = "ch01_shed_approach_02",
                type = "goto",
            },
        },
    id = "ch01_shed_approach_yy",
}

M.nodes["ch01_shed_approach_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "这半张脸……感觉跟门缝里那张对上了。",
                type = "thought",
            },
            {
                node = "ch01_zhou_d1",
                type = "goto",
            },
        },
    id = "ch01_shed_approach_02",
}

M.nodes["ch01_zhou_d1"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "你能看见我的。是我在找你，别装看不见。",
                type = "say",
            },
            {
                node = "ch01_zhou_d2",
                type = "goto",
            },
        },
    id = "ch01_zhou_d1",
}

M.nodes["ch01_zhou_d2"] = {
    cmds = {
            {
                text = "赵叶无视对方，径直走进车棚，却被黑气拦住。黑气没有攻击性，只是像一堵墙一样挡在他面前。",
                type = "narration",
            },
            {
                node = "ch01_zhou_d3",
                type = "goto",
            },
        },
    id = "ch01_zhou_d2",
}

M.nodes["ch01_zhou_d3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你我本无冤无仇，不用在这儿为难我吧。想投胎转世，我送你一程不就行了？",
                type = "say",
            },
            {
                node = "ch01_zhou_d4",
                type = "goto",
            },
        },
    id = "ch01_zhou_d3",
}

M.nodes["ch01_zhou_d4"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "我老婆……王灵灵，让我找到你。她说，如果我们两个人都死了，麻烦你照顾我们的女儿……",
                type = "say",
            },
            {
                node = "ch01_zhou_d5",
                type = "goto",
            },
        },
    id = "ch01_zhou_d4",
}

M.nodes["ch01_zhou_d5"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵姐？……怎么会……",
                type = "thought",
            },
            {
                node = "ch01_zhou_d6",
                type = "goto",
            },
        },
    id = "ch01_zhou_d5",
}

M.nodes["ch01_zhou_d6"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你说灵灵姐是你老婆？我从没听她提起过结了婚，更没听说过有女儿。你到底是谁？",
                type = "say",
            },
            {
                node = "ch01_zhou_d7",
                type = "goto",
            },
        },
    id = "ch01_zhou_d6",
}

M.nodes["ch01_zhou_d7"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "我不知道……她为什么没告诉你。她，三年前因为心脏病走了。我姓周，叫周大伟，也是心脏病走的，女儿今年高三，叫周愿安，马上就要高考了……求求你，帮帮我们。",
                type = "say",
            },
            {
                node = "ch01_zhou_d8",
                type = "goto",
            },
        },
    id = "ch01_zhou_d7",
}

M.nodes["ch01_zhou_d8"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "我只求你一件事——照顾愿安。她成绩很好，不能因为我们……耽误了她。",
                type = "say",
            },
            {
                node = "ch01_zhou_d9",
                type = "goto",
            },
        },
    id = "ch01_zhou_d8",
}

M.nodes["ch01_zhou_d9"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "等等，周先生……你先等等。我自己都快养不活了，还照顾一个高三的孩子？再说，我凭什么相信你？",
                type = "say",
            },
            {
                node = "ch01_zhou_d10",
                type = "goto",
            },
        },
    id = "ch01_zhou_d9",
}

M.nodes["ch01_zhou_d10"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "灵灵说你心善，一定会帮忙的。她走之前给你写了信……",
                type = "say",
            },
            {
                node = "ch01_zhou_d11",
                type = "goto",
            },
        },
    id = "ch01_zhou_d10",
}

M.nodes["ch01_zhou_d11"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……信？不会是先前那封行疆的纸条写着「遇周家父女，务必相助」……师姐那么聪明，不会早就算到这一步了吧？",
                type = "thought",
            },
            {
                node = "ch01_zhou_d12",
                type = "goto",
            },
        },
    id = "ch01_zhou_d11",
}

M.nodes["ch01_zhou_d12"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你……不是在威胁我吧？",
                type = "say",
            },
            {
                node = "ch01_zhou_d13",
                type = "goto",
            },
        },
    id = "ch01_zhou_d12",
}

M.nodes["ch01_zhou_d13"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "威胁？不……我是在求你。灵灵到死都在念叨你，说你是她最放不下的师弟……她说你是最能帮助我们一家的，求求你小兄弟，我给你跪下。",
                type = "say",
            },
            {
                node = "ch01_zhou_d14",
                type = "goto",
            },
        },
    id = "ch01_zhou_d13",
}

M.nodes["ch01_zhou_d14"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵姐……你也有事瞒着我……",
                type = "thought",
            },
            {
                node = "ch01_promise_choice",
                type = "goto",
            },
        },
    id = "ch01_zhou_d14",
}

M.nodes["ch01_promise_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_promise_silent",
                            id = "opt_silent",
                            text = "沉默（不拒绝）",
                        },
                        {
                            ["goto"] = "ch01_promise_refuse",
                            id = "opt_refuse",
                            text = "拒绝",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_promise_choice",
}

M.nodes["ch01_promise_silent"] = {
    cmds = {
            {
                text = "赵叶没有说话，但也没有拒绝。周大伟看懂了他的眼神，缓缓松开了缠绕的血肉。",
                type = "narration",
            },
            {
                node = "ch01_shed_released",
                type = "goto",
            },
        },
    id = "ch01_promise_silent",
}

M.nodes["ch01_promise_refuse"] = {
    cmds = {
            {
                text = "赵叶最终还是摇了摇头。周大伟浑浊的眼神里流露出一丝绝望，但依旧不死心地求道：「求你了兄弟，我……我真的不知道谁还能……」哽咽的声音淹没了没说出口的话……",
                type = "narration",
            },
            {
                node = "ch01_promise_refuse_02",
                type = "goto",
            },
        },
    id = "ch01_promise_refuse",
}

M.nodes["ch01_promise_refuse_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "我会帮你，但是我不欠你们的。",
                type = "say",
            },
            {
                node = "ch01_shed_released",
                type = "goto",
            },
        },
    id = "ch01_promise_refuse_02",
}

M.nodes["ch01_shed_released"] = {
    cmds = {
            {
                text = "周大伟的眼中瞬间燃起光：「谢谢，谢谢你兄弟——不，恩人！」赵叶身上缠绕的血肉也缓缓松开。",
                type = "narration",
            },
            {
                node = "ch01_shed_box_info",
                type = "goto",
            },
        },
    id = "ch01_shed_released",
}

M.nodes["ch01_shed_box_info"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "信……和我给女儿攒的钱，放一起了。我怕楼房不安全，就藏到了这个废弃车棚里。在屋顶夹层下面，你登梯子应该能上去。那边梯子爬上去，掀开第三块铁皮，有个铁盒子。",
                type = "say",
            },
            {
                node = "ch01_ladder_search",
                type = "goto",
            },
        },
    id = "ch01_shed_box_info",
}

M.nodes["ch01_ladder_search"] = {
    cmds = {
            {
                text = "赵叶踩着吱呀作响的梯子爬上去。头顶是覆满灰尘的铁皮屋顶。屏幕出现三块可点击的铁皮区域。",
                type = "narration",
            },
            {
                node = "ch01_ladder_choice",
                type = "goto",
            },
        },
    id = "ch01_ladder_search",
}

M.nodes["ch01_ladder_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_ladder_p1",
                            id = "opt_p1",
                            text = "掀开第一块铁皮",
                        },
                        {
                            ["goto"] = "ch01_ladder_p2",
                            id = "opt_p2",
                            text = "掀开第二块铁皮",
                        },
                        {
                            ["goto"] = "ch01_ladder_p3",
                            id = "opt_p3",
                            text = "掀开第三块铁皮",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_ladder_choice",
}

M.nodes["ch01_ladder_p1"] = {
    cmds = {
            {
                text = "一窝灰老鼠吱吱尖叫着四散奔逃，带起一股腐臭的暖风。赵叶手一缩，差点松了梯子。",
                type = "narration",
            },
            {
                node = "ch01_ladder_choice",
                type = "goto",
            },
        },
    id = "ch01_ladder_p1",
}

M.nodes["ch01_ladder_p2"] = {
    cmds = {
            {
                text = "几只油亮的蟑螂从缝隙里涌出来，擦着他的手腕爬过。他强忍着恶心，没有撒手。",
                type = "narration",
            },
            {
                node = "ch01_ladder_choice",
                type = "goto",
            },
        },
    id = "ch01_ladder_p2",
}

M.nodes["ch01_ladder_p3"] = {
    cmds = {
            {
                text = "他深吸一口气，猛地掀开。铁皮下面，是一个压扁的印痕，形状方方正正，恰好是一个铁盒的大小。但盒子里空空如也，什么都没有。",
                type = "narration",
            },
            {
                node = "ch01_ladder_p3_02",
                type = "goto",
            },
        },
    id = "ch01_ladder_p3",
}

M.nodes["ch01_ladder_p3_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "被别人拿走了？",
                type = "thought",
            },
            {
                node = "ch01_ladder_break",
                type = "goto",
            },
        },
    id = "ch01_ladder_p3_02",
}

M.nodes["ch01_ladder_break"] = {
    cmds = {
            {
                text = "他盯着那个空印痕看了几秒，没再耽误，转身往下爬。刚踩实地面，身后的梯子发出一声垂死的呻吟，紧接着「咔嚓」一声脆响，从中间断成了两截，砸在地上扬起一片灰尘。",
                type = "narration",
            },
            {
                node = "ch01_shed_idle_enter",
                type = "goto",
            },
        },
    id = "ch01_ladder_break",
}

M.nodes["ch01_shed_idle_enter"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_idle_enter",
}

M.nodes["ch01_shed_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_shed_yy_clues",
                            id = "opt_shed_clues",
                            text = "定下心查看车棚线索",
                        },
                        {
                            ["goto"] = "ch01_zhou_menu_intro",
                            id = "opt_ask_zhou",
                            text = "向周大伟提问",
                        },
                        {
                            ["goto"] = "ch01_shed_stay",
                            id = "opt_stay_shed",
                            text = "先看看四周",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_shed_idle",
}

M.nodes["ch01_shed_stay"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "车棚里全是老周的旧物。梯子断得蹊跷……得用阴阳眼看看。",
                type = "thought",
            },
            {
                node = "ch01_shed_idle",
                type = "goto",
            },
        },
    id = "ch01_shed_stay",
}

M.nodes["ch01_shed_yy_clues"] = {
    cmds = {
            {
                mode = "on",
                type = "set_yinyang",
            },
            {
                node = "ch01_shed_yy_clues_02",
                type = "goto",
            },
        },
    id = "ch01_shed_yy_clues",
}

M.nodes["ch01_shed_yy_clues_02"] = {
    cmds = {
            {
                text = "阴阳眼开启，灵力开始缓慢消耗。斑驳的墙面、断梯、铁盒的缝隙——黑暗里似乎还藏着别的东西。",
                type = "narration",
            },
            {
                node = "ch01_shed_idle_enter",
                type = "goto",
            },
        },
    id = "ch01_shed_yy_clues_02",
}

M.nodes["ch01_shed_bike_first"] = {
    cmds = {
            {
                text = "自行车：一辆老式二八大杠，锈迹斑斑，车座上的皮套裂开了花，被胶带缠了又缠。车把上挂着一只已经硬化的工作手套。",
                type = "narration",
            },
            {
                node = "ch01_shed_bike_02",
                type = "goto",
            },
        },
    id = "ch01_shed_bike_first",
}

M.nodes["ch01_shed_bike_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "看来老周之前没少骑它。手套硬成这样，车也很久没人动了。",
                type = "thought",
            },
            {
                node = "ch01_shed_bike_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_bike_02",
}

M.nodes["ch01_shed_bike_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_bike_repeat",
}

M.nodes["ch01_shed_tools_first"] = {
    cmds = {
            {
                text = "架子上摆满修理工具：扳手和螺丝刀锈在一起，锤子柄上长了一层白毛。乱七八糟堆在一起。眼下估计没有我想要的东西。",
                type = "narration",
            },
            {
                node = "ch01_shed_tools_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_tools_first",
}

M.nodes["ch01_shed_tools_repeat"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不想碰，谁知道黑暗里会不会有老鼠窜过去。",
                type = "thought",
            },
            {
                node = "ch01_shed_tools_end",
                type = "goto",
            },
        },
    id = "ch01_shed_tools_repeat",
}

M.nodes["ch01_shed_tools_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_tools_end",
}

M.nodes["ch01_shed_box_first"] = {
    cmds = {
            {
                text = "墙角发霉的纸箱子：纸箱底部洇着深色的水渍，表面长了一层白毛。反正我不想碰……",
                type = "narration",
            },
            {
                node = "ch01_shed_box_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_box_first",
}

M.nodes["ch01_shed_box_repeat"] = {
    cmds = {
            {
                text = "等一下。纸箱旁边的灰尘上，有几个清晰的脚印。鞋底的纹路很新，没有被灰尘覆盖——看样子刚踩上去不久。",
                type = "narration",
            },
            {
                node = "ch01_shed_box_repeat_02",
                type = "goto",
            },
        },
    id = "ch01_shed_box_repeat",
}

M.nodes["ch01_shed_box_repeat_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "有人来过。最近。",
                type = "thought",
            },
            {
                node = "ch01_shed_box_end",
                type = "goto",
            },
        },
    id = "ch01_shed_box_repeat_02",
}

M.nodes["ch01_shed_box_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_box_end",
}

M.nodes["ch01_shed_ladder_first"] = {
    cmds = {
            {
                text = "梯子：刚才登上去就感觉不对劲，晃晃悠悠的。还好不是当时折的。",
                type = "narration",
            },
            {
                node = "ch01_shed_ladder_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_ladder_first",
}

M.nodes["ch01_shed_ladder_repeat"] = {
    cmds = {
            {
                text = "断口处有明显的锯痕，茬口平整，不是自然断裂。是被人故意破坏的。",
                type = "narration",
            },
            {
                node = "ch01_shed_ladder_repeat_02",
                type = "goto",
            },
        },
    id = "ch01_shed_ladder_repeat",
}

M.nodes["ch01_shed_ladder_repeat_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "有人锯过梯子的横杆。算好了承重——我爬上去的时候没断，下来的时候才断。如果我在上面多待一会儿……对方是想让我摔下来，还是想把我困在房梁上？",
                type = "thought",
            },
            {
                node = "ch01_shed_ladder_end",
                type = "goto",
            },
        },
    id = "ch01_shed_ladder_repeat_02",
}

M.nodes["ch01_shed_ladder_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_ladder_end",
}

M.nodes["ch01_shed_cig_first"] = {
    cmds = {
            {
                text = "地上的烟头：赵叶蹲下身，捡起来看了看。烟嘴上印着三道细金线。",
                type = "narration",
            },
            {
                node = "ch01_shed_cig_02",
                type = "goto",
            },
        },
    id = "ch01_shed_cig_first",
}

M.nodes["ch01_shed_cig_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "中华。价格不便宜。而且抽到一半就扔了。老周是工地上的工人，应该不抽这个。",
                type = "thought",
            },
            {
                node = "ch01_shed_cig_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_cig_02",
}

M.nodes["ch01_shed_cig_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_cig_repeat",
}

M.nodes["ch01_shed_blood_first"] = {
    cmds = {
            {
                text = "血字：斑驳的墙面上，一行暗红色的血字正缓缓往下流淌，像是刚写上去不久——「我一直在看着你。跟我们合作吧。」",
                type = "narration",
            },
            {
                node = "ch01_shed_blood_02",
                type = "goto",
            },
        },
    id = "ch01_shed_blood_first",
}

M.nodes["ch01_shed_blood_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "什么意思？「跟我们合作」——谁？",
                type = "thought",
            },
            {
                node = "ch01_shed_blood_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_blood_02",
}

M.nodes["ch01_shed_blood_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_blood_repeat",
}

M.nodes["ch01_shed_shadow_first"] = {
    cmds = {
            {
                text = "虚影：那架断掉的梯子旁边，盘旋着一条淡淡的蛇形虚影，吞吐着信子，紧紧缠绕在木头上。赵叶的瞳孔微微一缩。",
                type = "narration",
            },
            {
                node = "ch01_shed_shadow_02",
                type = "goto",
            },
        },
    id = "ch01_shed_shadow_first",
}

M.nodes["ch01_shed_shadow_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "宝聚永。",
                type = "thought",
            },
            {
                node = "ch01_shed_shadow_03",
                type = "goto",
            },
        },
    id = "ch01_shed_shadow_02",
}

M.nodes["ch01_shed_shadow_03"] = {
    cmds = {
            {
                lore_id = "baojuyong",
                title = "宝聚永",
                type = "unlock_lore",
            },
            {
                node = "ch01_shed_shadow_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_shadow_03",
}

M.nodes["ch01_shed_shadow_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_shadow_repeat",
}

M.nodes["ch01_shed_scrap_first"] = {
    cmds = {
            {
                text = "残片：铁盒原本位置的缝隙里，夹着一片烧焦的纸角，边缘蜷曲发黑。纸角上隐约残留着半个模糊的字迹——在阴阳眼的视野里，烧焦的纤维慢慢浮现出轮廓。残片上只剩下一个字。「死」。",
                type = "narration",
            },
            {
                node = "ch01_shed_scrap_02",
                type = "goto",
            },
        },
    id = "ch01_shed_scrap_first",
}

M.nodes["ch01_shed_scrap_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "信被人烧了。她的字，他认得。",
                type = "thought",
            },
            {
                node = "ch01_shed_scrap_03",
                type = "goto",
            },
        },
    id = "ch01_shed_scrap_02",
}

M.nodes["ch01_shed_scrap_03"] = {
    cmds = {
            {
                action = "add",
                clue_id = "burnt_letter",
                title = "烧焦的纸角（死）",
                type = "give_clue",
            },
            {
                node = "ch01_shed_scrap_item",
                type = "goto",
            },
        },
    id = "ch01_shed_scrap_03",
}

M.nodes["ch01_shed_scrap_item"] = {
    cmds = {
            {
                item_id = "burned_letter_fragment",
                type = "give_item",
            },
            {
                node = "ch01_shed_scrap_repeat",
                type = "goto",
            },
        },
    id = "ch01_shed_scrap_item",
}

M.nodes["ch01_shed_scrap_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch01_shed_scrap_repeat",
}

M.nodes["ch01_zhou_menu_intro"] = {
    cmds = {
            {
                text = "赵叶的声音压得很低，带着一种刻意压平的冷静：「周先生。我问你几件事。」周大伟的虚影微微晃动了一下，像是点了点头。",
                type = "narration",
            },
            {
                node = "ch01_zhou_menu",
                type = "goto",
            },
        },
    id = "ch01_zhou_menu_intro",
}

M.nodes["ch01_zhou_menu"] = {
    cmds = {
            {
                options = {
                        {
                            effects = {
                                    {
                                        key = "topic_q1_done",
                                        type = "set_flag",
                                        value = true,
                                    },
                                },
                            ["goto"] = "ch01_zhou_q1",
                            id = "q1",
                            text = "周愿安……她知道你死了吗？",
                            visibleIf = {
                                flag = "topic_q1_done",
                                op = "not_exists",
                            },
                        },
                        {
                            effects = {
                                    {
                                        key = "topic_q2_done",
                                        type = "set_flag",
                                        value = true,
                                    },
                                },
                            ["goto"] = "ch01_zhou_q2",
                            id = "q2",
                            text = "铁盒子是空的，东西被人拿走了",
                            visibleIf = {
                                flag = "topic_q2_done",
                                op = "not_exists",
                            },
                        },
                        {
                            effects = {
                                    {
                                        key = "topic_q3_done",
                                        type = "set_flag",
                                        value = true,
                                    },
                                },
                            ["goto"] = "ch01_zhou_q3",
                            id = "q3",
                            text = "周先生，你抽烟吗？",
                            visibleIf = {
                                flag = "topic_q3_done",
                                op = "not_exists",
                            },
                        },
                        {
                            effects = {
                                    {
                                        key = "topic_q4_done",
                                        type = "set_flag",
                                        value = true,
                                    },
                                },
                            ["goto"] = "ch01_zhou_q4",
                            id = "q4",
                            text = "谁帮你收的尸体？谁帮的你？",
                            visibleIf = {
                                flag = "topic_q4_done",
                                op = "not_exists",
                            },
                        },
                        {
                            effects = {
                                    {
                                        key = "topic_q5_done",
                                        type = "set_flag",
                                        value = true,
                                    },
                                },
                            ["goto"] = "ch01_zhou_q5",
                            id = "q5",
                            text = "你真正的死因是什么？",
                            visibleIf = {
                                flag = "topic_q5_done",
                                op = "not_exists",
                            },
                        },
                        {
                            enabledIf = {
                                all = {
                                        {
                                            flag = "topic_q1_done",
                                            op = "is_true",
                                        },
                                        {
                                            flag = "topic_q2_done",
                                            op = "is_true",
                                        },
                                        {
                                            flag = "topic_q3_done",
                                            op = "is_true",
                                        },
                                        {
                                            flag = "topic_q4_done",
                                            op = "is_true",
                                        },
                                        {
                                            flag = "topic_q5_done",
                                            op = "is_true",
                                        },
                                    },
                            },
                            ["goto"] = "ch01_after_questions",
                            id = "finish_topics",
                            text = "结束提问",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_zhou_menu",
}

M.nodes["ch01_zhou_q1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "周愿安……她知道你死了吗？",
                type = "say",
            },
            {
                node = "ch01_zhou_q1_02",
                type = "goto",
            },
        },
    id = "ch01_zhou_q1",
}

M.nodes["ch01_zhou_q1_02"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "……不知道。我跟她说，厂里派我去外省的分厂盯一批活，要去很久。她那天在校门口等我，我把生活费足足一年的塞给她，说爸走了啊，她头都没抬，就「嗯」了一声。我都没敢回头看她。我死以后……没人告诉她，也不会有人告诉她……我的死是必然的……怎么让她再受一次？",
                type = "say",
            },
            {
                node = "ch01_zhou_q1_03",
                type = "goto",
            },
        },
    id = "ch01_zhou_q1_02",
}

M.nodes["ch01_zhou_q1_03"] = {
    cmds = {
            {
                key = "asked_q1",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_zhou_menu",
                type = "goto",
            },
        },
    id = "ch01_zhou_q1_03",
}

M.nodes["ch01_zhou_q2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "铁盒子我找到了，但是空的。东西被人拿走了。",
                type = "say",
            },
            {
                node = "ch01_zhou_q2_02",
                type = "goto",
            },
        },
    id = "ch01_zhou_q2",
}

M.nodes["ch01_zhou_q2_02"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "空的？怎么会……信和钱我都放里面的，用橡皮筋捆好的，压在铁盒最底下——没人知道那个地方！我连愿安都没告诉！",
                type = "say",
            },
            {
                node = "ch01_zhou_q2_03",
                type = "goto",
            },
        },
    id = "ch01_zhou_q2_02",
}

M.nodes["ch01_zhou_q2_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "信的内容你还记得吗？",
                type = "say",
            },
            {
                node = "ch01_zhou_q2_04",
                type = "goto",
            },
        },
    id = "ch01_zhou_q2_03",
}

M.nodes["ch01_zhou_q2_04"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "……记得……一部分。灵灵写的。她说如果有一天她不在了，让我一定找到你，只有你，才能救我们的女儿。",
                type = "say",
            },
            {
                node = "ch01_zhou_q2_05",
                type = "goto",
            },
        },
    id = "ch01_zhou_q2_04",
}

M.nodes["ch01_zhou_q2_05"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "只有我能救？灵灵姐，你到底瞒了我什么。",
                type = "thought",
            },
            {
                node = "ch01_zhou_q2_06",
                type = "goto",
            },
        },
    id = "ch01_zhou_q2_05",
}

M.nodes["ch01_zhou_q2_06"] = {
    cmds = {
            {
                key = "asked_q2",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_zhou_menu",
                type = "goto",
            },
        },
    id = "ch01_zhou_q2_06",
}

M.nodes["ch01_zhou_q3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "周先生，你抽烟吗？",
                type = "say",
            },
            {
                node = "ch01_zhou_q3_02",
                type = "goto",
            },
        },
    id = "ch01_zhou_q3",
}

M.nodes["ch01_zhou_q3_02"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "……不抽。家里人不喜欢，对身体不好。我就戒了。",
                type = "say",
            },
            {
                node = "ch01_zhou_q3_03",
                type = "goto",
            },
        },
    id = "ch01_zhou_q3_02",
}

M.nodes["ch01_zhou_q3_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "宝聚永。",
                type = "thought",
            },
            {
                node = "ch01_zhou_q3_04",
                type = "goto",
            },
        },
    id = "ch01_zhou_q3_03",
}

M.nodes["ch01_zhou_q3_04"] = {
    cmds = {
            {
                key = "asked_q3",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_zhou_menu",
                type = "goto",
            },
        },
    id = "ch01_zhou_q3_04",
}

M.nodes["ch01_zhou_q4"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "那你现在是什么？你不是普通的游魂。普通的游魂离不开肉身太远。你不仅能离开，还能找到我，还能把纸条塞到我手里。谁帮的你？",
                type = "say",
            },
            {
                node = "ch01_zhou_q4_02",
                type = "goto",
            },
        },
    id = "ch01_zhou_q4",
}

M.nodes["ch01_zhou_q4_02"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "不能说。我不能说。说了你就走不了了。你也得卷进来——",
                type = "say",
            },
            {
                node = "ch01_zhou_q4_03",
                type = "goto",
            },
        },
    id = "ch01_zhou_q4_02",
}

M.nodes["ch01_zhou_q4_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "我已经卷进来了。梯子被锯了，铁盒被拿了，有人在墙上留了血字告诉我「一直看着我」。你觉得我现在还出得去吗？",
                type = "say",
            },
            {
                node = "ch01_zhou_q4_04",
                type = "goto",
            },
        },
    id = "ch01_zhou_q4_03",
}

M.nodes["ch01_zhou_q4_04"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "赵叶。别再往下问了。你帮我照顾愿安，其他的不要管。",
                type = "say",
            },
            {
                node = "ch01_zhou_q4_05",
                type = "goto",
            },
        },
    id = "ch01_zhou_q4_04",
}

M.nodes["ch01_zhou_q4_05"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "那你自己呢？你就打算这么飘着？肉身烂在外面没人收，女儿不知道你死了，铁盒被人拿走你连是谁都不知道——你就打算这么算了？",
                type = "say",
            },
            {
                node = "ch01_zhou_q4_06",
                type = "goto",
            },
        },
    id = "ch01_zhou_q4_05",
}

M.nodes["ch01_zhou_q4_06"] = {
    cmds = {
            {
                key = "asked_q4",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_zhou_menu",
                type = "goto",
            },
        },
    id = "ch01_zhou_q4_06",
}

M.nodes["ch01_zhou_q5"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你真正的死因是什么。",
                type = "say",
            },
            {
                node = "ch01_zhou_q5_02",
                type = "goto",
            },
        },
    id = "ch01_zhou_q5",
}

M.nodes["ch01_zhou_q5_02"] = {
    cmds = {
            {
                speaker = "周大伟",
                text = "我不是……心脏病……",
                type = "say",
            },
            {
                node = "ch01_zhou_q5_03",
                type = "goto",
            },
        },
    id = "ch01_zhou_q5_02",
}

M.nodes["ch01_zhou_q5_03"] = {
    cmds = {
            {
                action = "update",
                clue_id = "zhou_death",
                title = "周大伟的死因",
                type = "give_clue",
            },
            {
                node = "ch01_zhou_q5_04",
                type = "goto",
            },
        },
    id = "ch01_zhou_q5_03",
}

M.nodes["ch01_zhou_q5_04"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不是心脏病。那是什么。谁杀了他。为什么灵灵姐的信会被人烧掉，只剩一个角。为什么铁盒里的钱和信都不见了，周愿安处境现在安全吗。还有那条蛇的虚影——宝聚永。",
                type = "thought",
            },
            {
                node = "ch01_zhou_q5_05",
                type = "goto",
            },
        },
    id = "ch01_zhou_q5_04",
}

M.nodes["ch01_zhou_q5_05"] = {
    cmds = {
            {
                key = "asked_q5",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch01_zhou_menu",
                type = "goto",
            },
        },
    id = "ch01_zhou_q5_05",
}

M.nodes["ch01_after_questions"] = {
    cmds = {
            {
                node = "ch01_after_questions_01",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch01_after_questions",
}

M.nodes["ch01_after_questions_01"] = {
    cmds = {
            {
                text = "车棚里重新安静下来。头顶的铁皮被风吹得哐当作响，月光从破洞里漏进来，照在那架断成两截的梯子上。走出车棚的那一刻，手机忽然震了一下。一条新消息，没有号码显示。",
                type = "narration",
            },
            {
                node = "ch01_after_questions_02",
                type = "goto",
            },
        },
    id = "ch01_after_questions_01",
}

M.nodes["ch01_after_questions_02"] = {
    cmds = {
            {
                text = "屏幕上只有四个字：「问完了吗？」",
                type = "narration",
            },
            {
                node = "ch01_after_questions_03",
                type = "goto",
            },
        },
    id = "ch01_after_questions_02",
}

M.nodes["ch01_after_questions_03"] = {
    cmds = {
            {
                text = "赵叶的脊背一阵发凉。他猛地抬起头，阴阳眼全力张开——楼道的窗户、对面的屋顶、废车棚的入口、身后的黑暗，什么都没有。但那种被注视的感觉，从始至终，没有消失过。",
                type = "narration",
            },
            {
                node = "ch01_back_home",
                type = "goto",
            },
        },
    id = "ch01_after_questions_03",
}

M.nodes["ch01_back_home"] = {
    cmds = {
            {
                scene = "ch01_safehouse",
                type = "set_scene",
            },
            {
                node = "ch01_back_home_02",
                type = "goto",
            },
        },
    id = "ch01_back_home",
}

M.nodes["ch01_back_home_02"] = {
    cmds = {
            {
                text = "夜风从破了的楼道窗户灌进来。赵叶慢慢吐出一口气，把手机塞回口袋，转身朝出租屋走去。楼道里的灯又灭了。他摸着黑爬上三楼，掏出钥匙开了门。出租屋里还是离开时的样子。他把门反锁，又拉过一把椅子抵住门把手。",
                type = "narration",
            },
            {
                node = "ch01_safehouse_unlock",
                type = "goto",
            },
        },
    id = "ch01_back_home_02",
}

M.nodes["ch01_safehouse_unlock"] = {
    cmds = {
            {
                mode = "modal",
                text = "【安全屋解锁】这里是你的安全屋——出租屋。在此处可以：打坐恢复（灵力完全恢复）、使用道具恢复灵力、存档、直接休息。安全屋内的操作不会触发敌袭。",
                type = "system_message",
            },
            {
                node = "ch01_safehouse_choice",
                type = "goto",
            },
        },
    id = "ch01_safehouse_unlock",
}

M.nodes["ch01_safehouse_choice"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch01_safe_meditate",
                            id = "opt_meditate",
                            text = "打坐恢复",
                        },
                        {
                            ["goto"] = "ch01_safe_item",
                            id = "opt_item",
                            text = "使用道具",
                        },
                        {
                            ["goto"] = "ch01_safe_save",
                            id = "opt_save",
                            text = "存档",
                        },
                        {
                            ["goto"] = "ch01_safe_rest",
                            id = "opt_rest",
                            text = "直接休息",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch01_safehouse_choice",
}

M.nodes["ch01_safe_meditate"] = {
    cmds = {
            {
                action = "meditate",
                type = "safehouse",
            },
            {
                node = "ch01_safe_meditate_02",
                type = "goto",
            },
        },
    id = "ch01_safe_meditate",
}

M.nodes["ch01_safe_meditate_02"] = {
    cmds = {
            {
                text = "赵叶闭上眼睛，呼吸逐渐平稳。屏幕上的画面微微晃动，像在水面上漂浮。右上角的蓝色条开始缓慢上涨。暗角逐渐消退，色彩饱和度慢慢恢复。片刻后，灵力恢复圆满。赵叶睁开眼睛。窗外依然是那片惨淡的月光。",
                type = "narration",
            },
            {
                node = "ch01_after_safe",
                type = "goto",
            },
        },
    id = "ch01_safe_meditate_02",
}

M.nodes["ch01_safe_item"] = {
    cmds = {
            {
                action = "use_item",
                type = "safehouse",
            },
            {
                node = "ch01_after_safe",
                type = "goto",
            },
        },
    id = "ch01_safe_item",
}

M.nodes["ch01_safe_save"] = {
    cmds = {
            {
                action = "save",
                type = "safehouse",
            },
            {
                node = "ch01_safe_save_02",
                type = "goto",
            },
        },
    id = "ch01_safe_save",
}

M.nodes["ch01_safe_save_02"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch01_safehouse_choice",
                type = "goto",
            },
        },
    id = "ch01_safe_save_02",
}

M.nodes["ch01_safe_rest"] = {
    cmds = {
            {
                action = "rest",
                type = "safehouse",
            },
            {
                node = "ch01_after_safe",
                type = "goto",
            },
        },
    id = "ch01_safe_rest",
}

M.nodes["ch01_after_safe"] = {
    cmds = {
            {
                text = "锁得住门，锁不住那条没有号码的短信。赵叶在沙发上坐下来，把手机掏出来放在矮桌上，盯着它。屏幕亮着。那四个字还停留在消息界面里。「问完了吗？」",
                type = "narration",
            },
            {
                node = "ch01_after_safe_02",
                type = "goto",
            },
        },
    id = "ch01_after_safe",
}

M.nodes["ch01_after_safe_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不管你是谁，今晚别来烦我了。",
                type = "thought",
            },
            {
                node = "ch01_zhang_msg",
                type = "goto",
            },
        },
    id = "ch01_after_safe_02",
}

M.nodes["ch01_zhang_msg"] = {
    cmds = {
            {
                text = "手机忽然又震了一下。这次屏幕显示联系人「张风霆」发来的消息：「在吗，我想找时间跟你聊聊。」",
                type = "narration",
            },
            {
                node = "ch01_zhang_msg_02",
                type = "goto",
            },
        },
    id = "ch01_zhang_msg",
}

M.nodes["ch01_zhang_msg_02"] = {
    cmds = {
            {
                text = "赵叶盯着这条消息看了很久，然后吸了一口气，直接关了手机，把它塞进沙发垫子底下。张风霆。行疆旅社第三队的前任队长。他退队之前，队长的位置就是张风霆的。这人话多，爱笑，做起事来却比谁都狠。赵叶亲眼见过他一边笑一边把厉鬼的脑袋砍下来，连眼睛都没眨一下。",
                type = "narration",
            },
            {
                node = "ch01_act1_end_01",
                type = "goto",
            },
        },
    id = "ch01_zhang_msg_02",
}

M.nodes["ch01_act1_end_01"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵姐，你到底给我留了什么。",
                type = "thought",
            },
            {
                node = "ch01_act1_end_02",
                type = "goto",
            },
        },
    id = "ch01_act1_end_01",
}

M.nodes["ch01_act1_end_02"] = {
    cmds = {
            {
                text = "不知道什么时候，他睡着了。没有梦。",
                type = "narration",
            },
            {
                node = "ch01_nextday_01",
                type = "goto",
            },
        },
    id = "ch01_act1_end_02",
}

return M

