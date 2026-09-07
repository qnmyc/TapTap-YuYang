-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch02
-- 生成时间: 2026-09-06 22:25:14
-- ============================================================================

local M = {}

M.chapter = "ch02"
M.source_file = "docs/story_原始文案_UTF8.txt"
M.ENTRY_NODE = "ch02_campus_idle"

M.nodes = {}

M.nodes["ch02_campus_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch02_enter_wh_story",
                            id = "opt_to_wh",
                            text = "走向旧仓库的门（进入旧仓库）",
                        },
                        {
                            ["goto"] = "ch02_campus_stay",
                            id = "opt_campus_look",
                            text = "再在校园里转转",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch02_campus_idle",
}

M.nodes["ch02_campus_stay"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "旧仓库方向的阴气还在往外渗。先把校园里能查的都查一遍，再过去。",
                type = "thought",
            },
            {
                node = "ch02_campus_idle",
                type = "goto",
            },
        },
    id = "ch02_campus_stay",
}

M.nodes["ch02_enter_wh_story"] = {
    cmds = {
            {
                node = "ch02_wh_approach",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch02_enter_wh_story",
}

M.nodes["ch02_sch_notice_first"] = {
    cmds = {
            {
                text = "墙上的旧通知栏：玻璃框里贴着一张褪色的通知，日期是三年前，内容是关于「校园安全隐患排查」的安排，落款是当时的李校长。赵叶扫了一眼，正要移开目光——「涉川市第三建筑工程队 周大伟」。",
                type = "narration",
            },
            {
                node = "ch02_sch_notice_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_notice_first",
}

M.nodes["ch02_sch_notice_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "zhou_school",
                title = "周大伟与市一中",
                type = "give_clue",
            },
            {
                node = "ch02_sch_notice_think",
                type = "goto",
            },
        },
    id = "ch02_sch_notice_clue",
}

M.nodes["ch02_sch_notice_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "周大伟在这所学校干过活。所以他选择把愿安送到这里来上学……不是因为学区，是因为他熟悉这里的每一个角落。这里当时对周愿安来说是安全的，但……现在不是了。",
                type = "thought",
            },
            {
                node = "ch02_sch_notice_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_notice_think",
}

M.nodes["ch02_sch_notice_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_notice_repeat",
}

M.nodes["ch02_sch_broom_first"] = {
    cmds = {
            {
                text = "堆在墙角的报废扫帚：几把竹扫帚靠在一起，扫帚头已经散开了，竹枝发黑发霉。赵叶把它们挪开——墙根露出一个小小的供奉台，是有人用水泥在墙根凹处糊的一个巴掌大的台子。",
                type = "narration",
            },
            {
                node = "ch02_sch_broom_02",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_first",
}

M.nodes["ch02_sch_broom_02"] = {
    cmds = {
            {
                text = "台子上放着一尊古怪的石刻——一个面目模糊的人形，身上缠绕着凸起的纹路，像蛇，又像藤蔓。石刻面前有一只小酒杯，里面盛着早已干涸的暗红色液体——不是酒。",
                type = "narration",
            },
            {
                node = "ch02_sch_broom_03",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_02",
}

M.nodes["ch02_sch_broom_03"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "这东西……并不是大雁山的蚩煞……是魇祟。",
                type = "thought",
            },
            {
                node = "ch02_sch_broom_lore",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_03",
}

M.nodes["ch02_sch_broom_lore"] = {
    cmds = {
            {
                lore_id = "chisha",
                title = "大雁山蚩煞",
                type = "unlock_lore",
            },
            {
                node = "ch02_sch_broom_04",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_lore",
}

M.nodes["ch02_sch_broom_04"] = {
    cmds = {
            {
                text = "赵叶的手指抚过石刻底部。凹凸不平的触感中，有一处刻痕格外深——一条盘绕的蛇，咬着自己的尾巴。蛇身上有五个微微凸起的节点，从蛇头到蛇尾依次排列。第一个节点最大，最后一个最小。",
                type = "narration",
            },
            {
                node = "ch02_sch_broom_05",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_04",
}

M.nodes["ch02_sch_broom_05"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "不是普通的供奉台。这是一个「锚点」。他们把这个石像埋在学校里，用血喂养，让它把这一整片区域都变成标记范围。蛇身上的五个节点……应该对应五处锚点。从大到小，是最早到最晚布设的顺序。",
                type = "thought",
            },
            {
                node = "ch02_sch_broom_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_05",
}

M.nodes["ch02_sch_broom_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "anchor",
                title = "锚点",
                type = "give_clue",
            },
            {
                node = "ch02_sch_broom_warn",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_clue",
}

M.nodes["ch02_sch_broom_warn"] = {
    cmds = {
            {
                mode = "toast",
                text = "警告：这尊像是一个仍在运作的「锚点」。带走它可能引起宝聚永的警觉，并让你成为鬼物锁定的目标。",
                type = "system_message",
            },
            {
                node = "ch02_sch_broom_06",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_warn",
}

M.nodes["ch02_sch_broom_06"] = {
    cmds = {
            {
                text = "赵叶随便找了一块破布，将石刻层层包裹，放进口袋。触到石刻的瞬间，指尖一阵刺麻——像被无数根极细的针同时扎了一下。屏幕边缘泛起一圈极淡的灰白色光晕，持续三秒后消退。",
                type = "narration",
            },
            {
                node = "ch02_sch_broom_item",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_06",
}

M.nodes["ch02_sch_broom_item"] = {
    cmds = {
            {
                item_id = "anchor_stone_carving",
                sp_cost = 10,
                type = "give_item",
            },
            {
                node = "ch02_sch_broom_quest",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_item",
}

M.nodes["ch02_sch_broom_quest"] = {
    cmds = {
            {
                mode = "toast",
                text = "新支线任务·清除锚点：市一中校园内被宝聚永布下多处魇祟锚点，需依靠阴阳眼寻找并摧毁全部锚点（0/5）。",
                type = "system_message",
            },
            {
                node = "ch02_sch_broom_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_quest",
}

M.nodes["ch02_sch_broom_repeat"] = {
    cmds = {
            {
                text = "墙根的供奉台已经空了，只剩一圈水泥凹痕和干涸的暗红色印记。锚点石刻正贴着他的口袋，隐隐发凉。",
                type = "narration",
            },
            {
                node = "ch02_sch_broom_repeat_end",
                type = "goto",
            },
        },
    id = "ch02_sch_broom_repeat",
}

M.nodes["ch02_sch_broom_repeat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_broom_repeat_end",
}

M.nodes["ch02_sch_pipe_first"] = {
    cmds = {
            {
                text = "滴水的水管：一根老旧的铁质排水管从教学楼顶延伸下来，接口处不断渗出水珠。",
                type = "narration",
            },
            {
                node = "ch02_sch_pipe_02",
                type = "goto",
            },
        },
    id = "ch02_sch_pipe_first",
}

M.nodes["ch02_sch_pipe_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "这栋楼少说有三十年了。排水管还是铁铸的，早就该换了。",
                type = "thought",
            },
            {
                node = "ch02_sch_pipe_03",
                type = "goto",
            },
        },
    id = "ch02_sch_pipe_02",
}

M.nodes["ch02_sch_pipe_03"] = {
    cmds = {
            {
                text = "在阴阳眼的视野里，水管接口处渗出来的不再是水——那是一种黏稠的、灰白色的液体，和爬壁鬼皮肤下渗出的东西一模一样。液体顺着水管往下淌，淌到墙根，渗进泥土里。",
                type = "narration",
            },
            {
                node = "ch02_sch_pipe_04",
                type = "goto",
            },
        },
    id = "ch02_sch_pipe_03",
}

M.nodes["ch02_sch_pipe_04"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "阴液。鬼物被驱赶到这里不是今天才开始的。这些痕迹……至少积攒了几个月。",
                type = "thought",
            },
            {
                node = "ch02_sch_pipe_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_pipe_04",
}

M.nodes["ch02_sch_pipe_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "yin_liquid",
                title = "阴液痕迹",
                type = "give_clue",
            },
            {
                node = "ch02_sch_pipe_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_pipe_clue",
}

M.nodes["ch02_sch_pipe_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_pipe_repeat",
}

M.nodes["ch02_sch_desks_first"] = {
    cmds = {
            {
                text = "废旧课桌椅：课桌的抽屉里塞着一些陈旧的垃圾——糖纸、断掉的铅笔、一张揉成团的试卷。展开试卷，是一张三年前的数学月考卷，姓名栏写着「周愿安」，分数是满分。卷子的空白处，用铅笔写着一行极小的字：「爸爸今天来接我放学。他说工地的事忙完了。」",
                type = "narration",
            },
            {
                node = "ch02_sch_desks_02",
                type = "goto",
            },
        },
    id = "ch02_sch_desks_first",
}

M.nodes["ch02_sch_desks_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "三年前。周愿安上高一。那时候周大伟还活着。",
                type = "thought",
            },
            {
                node = "ch02_sch_desks_item",
                type = "goto",
            },
        },
    id = "ch02_sch_desks_02",
}

M.nodes["ch02_sch_desks_item"] = {
    cmds = {
            {
                item_id = "yuanan_old_exam_paper",
                type = "give_item",
            },
            {
                node = "ch02_sch_desks_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_desks_item",
}

M.nodes["ch02_sch_desks_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_desks_repeat",
}

M.nodes["ch02_sch_graffiti_first"] = {
    cmds = {
            {
                text = "仓库外墙上的涂鸦：红砖墙上被人用粉笔画了一些歪歪扭扭的图案。乍一看像是小孩子的涂鸦，但赵叶蹲下来仔细看了看——那些线条看似凌乱，实际上在反复画着同一个形状：一条盘绕的蛇，和石刻上的纹路一模一样。",
                type = "narration",
            },
            {
                node = "ch02_sch_graffiti_02",
                type = "goto",
            },
        },
    id = "ch02_sch_graffiti_first",
}

M.nodes["ch02_sch_graffiti_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "头藏在盘绕的身体里。宝聚永的标记，魇祟的简化符号。",
                type = "thought",
            },
            {
                node = "ch02_sch_graffiti_03",
                type = "goto",
            },
        },
    id = "ch02_sch_graffiti_02",
}

M.nodes["ch02_sch_graffiti_03"] = {
    cmds = {
            {
                text = "在阴阳眼的视野中，校园的多个角落都浮现出淡淡的灰白色光晕——传达室屋顶、操场旗杆底座、花坛边缘、旧仓库后墙根。每一处光晕的中心，都盘旋着一条蛇形虚影，吞吐着信子。蛇的头全部指向同一个方向：旧仓库车棚。",
                type = "narration",
            },
            {
                node = "ch02_sch_graffiti_04",
                type = "goto",
            },
        },
    id = "ch02_sch_graffiti_03",
}

M.nodes["ch02_sch_graffiti_04"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "越完整的蛇形，说明锚点存在的时间越长。灵力浸润得越久，虚影就越清晰。最新布设的锚点——传达室屋顶那个——灵力最弱，应该最容易摧毁。",
                type = "thought",
            },
            {
                node = "ch02_sch_graffiti_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_graffiti_04",
}

M.nodes["ch02_sch_graffiti_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "anchor_positions",
                title = "其余锚点位置",
                type = "give_clue",
            },
            {
                node = "ch02_sch_graffiti_toast",
                type = "goto",
            },
        },
    id = "ch02_sch_graffiti_clue",
}

M.nodes["ch02_sch_graffiti_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "支线任务更新·清除锚点：已发现其余四处锚点。灵力越弱越容易击破，无摧毁顺序要求。",
                type = "system_message",
            },
            {
                node = "ch02_sch_graffiti_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_graffiti_toast",
}

M.nodes["ch02_sch_graffiti_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_graffiti_repeat",
}

M.nodes["ch02_sch_bike_first"] = {
    cmds = {
            {
                text = "一辆覆盖着雨披的电动车：雨披下面盖着一辆老旧的电动车，车筐里放着一只安全帽。安全帽上印着模糊的字样：「涉川市第三建筑工程队」。",
                type = "narration",
            },
            {
                node = "ch02_sch_bike_02",
                type = "goto",
            },
        },
    id = "ch02_sch_bike_first",
}

M.nodes["ch02_sch_bike_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "第三建筑工程队。周大伟生前所在的单位。",
                type = "thought",
            },
            {
                node = "ch02_sch_bike_03",
                type = "goto",
            },
        },
    id = "ch02_sch_bike_02",
}

M.nodes["ch02_sch_bike_03"] = {
    cmds = {
            {
                text = "掀开座位下的储物箱，里面有一副发黄的线手套和一张折叠的工单。工单日期是四年前，施工地点一栏写着「市一中教学楼加固工程」。",
                type = "narration",
            },
            {
                node = "ch02_sch_bike_item",
                type = "goto",
            },
        },
    id = "ch02_sch_bike_03",
}

M.nodes["ch02_sch_bike_item"] = {
    cmds = {
            {
                item_id = "zhou_dawei_workorder",
                type = "give_item",
            },
            {
                node = "ch02_sch_bike_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_bike_item",
}

M.nodes["ch02_sch_bike_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "zhou_workorder",
                title = "周大伟的工单",
                type = "give_clue",
            },
            {
                node = "ch02_sch_bike_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_bike_clue",
}

M.nodes["ch02_sch_bike_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_bike_repeat",
}

M.nodes["ch02_sch_vending_first"] = {
    cmds = {
            {
                text = "车棚角落的自动贩卖机：一台老旧的饮料贩卖机，电源灯还亮着，发出低沉的嗡嗡声。玻璃后面陈列着几瓶矿泉水和罐装咖啡。投币口锈住了，暂时买不了东西。",
                type = "narration",
            },
            {
                node = "ch02_sch_vending_toast",
                type = "goto",
            },
        },
    id = "ch02_sch_vending_first",
}

M.nodes["ch02_sch_vending_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "道具教程：部分消耗品可在探索中购买或拾取，灵力不够时不妨试试它们的效果。（商店功能开发中）",
                type = "system_message",
            },
            {
                node = "ch02_sch_vending_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_vending_toast",
}

M.nodes["ch02_sch_vending_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_vending_repeat",
}

M.nodes["ch02_sch_footprint_first"] = {
    cmds = {
            {
                text = "车棚地面的痕迹：在阴阳眼下，地面上浮现出一串灰白色的脚印。脚印从校门口的方向延伸过来，经过自行车棚，最终走向旧仓库车棚。脚印的尺寸很大，步幅均匀——成年男性。",
                type = "narration",
            },
            {
                node = "ch02_sch_footprint_02",
                type = "goto",
            },
        },
    id = "ch02_sch_footprint_first",
}

M.nodes["ch02_sch_footprint_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "戴帽子的男人。他今天走过这条路。从校门口走到车棚附近，然后停下了。他没有直接参与——驱策鬼物不需要亲自到场。他只是来确认猎物在不在。",
                type = "thought",
            },
            {
                node = "ch02_sch_footprint_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_footprint_02",
}

M.nodes["ch02_sch_footprint_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "gray_footprints",
                title = "灰白脚印",
                type = "give_clue",
            },
            {
                node = "ch02_sch_footprint_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_footprint_clue",
}

M.nodes["ch02_sch_footprint_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_footprint_repeat",
}

M.nodes["ch02_sch_gate_first"] = {
    cmds = {
            {
                text = "铁门：一小片塑胶跑道边缘，紧挨着围墙。围墙上爬满了藤蔓，藤蔓间露出一扇锈迹斑斑的小铁门，通往校外的一条小巷。铁门被一把崭新的挂锁锁住了，锁身上没有锈迹，与周围生锈的环境格格不入。",
                type = "narration",
            },
            {
                node = "ch02_sch_gate_02",
                type = "goto",
            },
        },
    id = "ch02_sch_gate_first",
}

M.nodes["ch02_sch_gate_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "这把锁是新换的。有人最近用过这扇门。需要钥匙或开锁工具，目前打不开。",
                type = "thought",
            },
            {
                node = "ch02_sch_gate_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_gate_02",
}

M.nodes["ch02_sch_gate_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "locked_gate",
                title = "上锁的铁门",
                type = "give_clue",
            },
            {
                node = "ch02_sch_gate_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_gate_clue",
}

M.nodes["ch02_sch_gate_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_gate_repeat",
}

M.nodes["ch02_sch_vine_first"] = {
    cmds = {
            {
                text = "藤蔓下的地面：拨开藤蔓，地面上有一小片被踩实的泥土。泥土里埋着一只空的铁盒——不是周大伟那只，是另一只，更小，像装糖果的盒子。打开铁盒，里面是一张折叠的字条，字迹工整：「愿安：你爸爸让我把这个放在这儿。他说如果你遇到奇怪的事，就打开盒子。里面有你妈妈留下的东西。——传达室孙爷爷」。",
                type = "narration",
            },
            {
                node = "ch02_sch_vine_item",
                type = "goto",
            },
        },
    id = "ch02_sch_vine_first",
}

M.nodes["ch02_sch_vine_item"] = {
    cmds = {
            {
                item_id = "old_sun_note",
                type = "give_item",
            },
            {
                node = "ch02_sch_vine_02",
                type = "goto",
            },
        },
    id = "ch02_sch_vine_item",
}

M.nodes["ch02_sch_vine_02"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "传达室的老孙。他知道些什么。",
                type = "thought",
            },
            {
                node = "ch02_sch_vine_clue",
                type = "goto",
            },
        },
    id = "ch02_sch_vine_02",
}

M.nodes["ch02_sch_vine_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "sun_note",
                title = "传达室孙爷爷",
                type = "give_clue",
            },
            {
                node = "ch02_sch_vine_flag",
                type = "goto",
            },
        },
    id = "ch02_sch_vine_clue",
}

M.nodes["ch02_sch_vine_flag"] = {
    cmds = {
            {
                key = "ch02_sun_clue_found",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch02_sch_vine_repeat",
                type = "goto",
            },
        },
    id = "ch02_sch_vine_flag",
}

M.nodes["ch02_sch_vine_repeat"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_sch_vine_repeat",
}

return M

