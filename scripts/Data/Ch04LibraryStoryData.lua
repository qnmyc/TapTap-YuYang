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
M.ENTRY_NODE = "ch04_lib_idle"

M.nodes = {}

M.nodes["ch04_lib_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch04_lib_exit_a",
                            id = "opt_lib_leave",
                            text = "离开阅览室，找张风霆谈谈（需集齐五条线索）",
                        },
                        {
                            ["goto"] = "ch04_lib_stay",
                            id = "opt_lib_look",
                            text = "再在地下室里转转",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch04_lib_idle",
}

M.nodes["ch04_lib_stay"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "地下室里全是灵灵三年前留下的痕迹。先把能查的都查一遍，再出去说。",
                type = "thought",
            },
            {
                node = "ch04_lib_idle",
                type = "goto",
            },
        },
    id = "ch04_lib_stay",
}

M.nodes["ch04_lib_exit_a"] = {
    cmds = {
            {
                flag = "clue_ch04_clue_a",
                op = "is_true",
                then_goto = "ch04_lib_exit_b",
                type = "condition",
            },
            {
                node = "ch04_lib_locked",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_a",
}

M.nodes["ch04_lib_exit_b"] = {
    cmds = {
            {
                flag = "clue_ch04_clue_b",
                op = "is_true",
                then_goto = "ch04_lib_exit_c",
                type = "condition",
            },
            {
                node = "ch04_lib_locked",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_b",
}

M.nodes["ch04_lib_exit_c"] = {
    cmds = {
            {
                flag = "clue_ch04_clue_c",
                op = "is_true",
                then_goto = "ch04_lib_exit_d",
                type = "condition",
            },
            {
                node = "ch04_lib_locked",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_c",
}

M.nodes["ch04_lib_exit_d"] = {
    cmds = {
            {
                flag = "clue_ch04_clue_d",
                op = "is_true",
                then_goto = "ch04_lib_exit_e",
                type = "condition",
            },
            {
                node = "ch04_lib_locked",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_d",
}

M.nodes["ch04_lib_exit_e"] = {
    cmds = {
            {
                flag = "clue_ch04_clue_e",
                op = "is_true",
                then_goto = "ch04_lib_exit_go",
                type = "condition",
            },
            {
                node = "ch04_lib_locked",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_e",
}

M.nodes["ch04_lib_locked"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "还有地方没查完。灵灵留下的线索，一条都不能漏。",
                type = "thought",
            },
            {
                node = "ch04_lib_idle",
                type = "goto",
            },
        },
    id = "ch04_lib_locked",
}

M.nodes["ch04_lib_exit_go"] = {
    cmds = {
            {
                text = "赵叶把收集到的线索在脑子里过了一遍，然后走到张风霆面前。张风霆正在帮周愿安找一本旧书，看到赵叶过来，放下了手里的东西。",
                type = "narration",
            },
            {
                node = "ch04_lib_exit_go_line",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_go",
}

M.nodes["ch04_lib_exit_go_line"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "出去说。",
                type = "say",
            },
            {
                node = "ch04_lib_exit_enter",
                type = "goto",
            },
        },
    id = "ch04_lib_exit_go_line",
}

M.nodes["ch04_lib_exit_enter"] = {
    cmds = {
            {
                node = "ch04_garden_enter",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch04_lib_exit_enter",
}

M.nodes["ch04_lib_register_first"] = {
    cmds = {
            {
                text = "一本厚厚的登记册，记录了三年前所有限制性书籍的借阅情况。赵叶翻到灵灵的名字——王灵灵，三年前11月3日至11月20日，借阅《行疆旅社内部符法图鉴》《解封术案例汇编》《涉川地区民间神祀考》。批准人：张风霆。",
                type = "narration",
            },
            {
                node = "ch04_lib_register_clue",
                type = "goto",
            },
        },
    id = "ch04_lib_register_first",
}

M.nodes["ch04_lib_register_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "ch04_clue_a",
                title = "灵灵的借阅记录",
                type = "give_clue",
            },
            {
                node = "ch04_lib_register_think",
                type = "goto",
            },
        },
    id = "ch04_lib_register_clue",
}

M.nodes["ch04_lib_register_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "张风霆帮她批的。他说的是实话。",
                type = "thought",
            },
            {
                node = "ch04_lib_register_end",
                type = "goto",
            },
        },
    id = "ch04_lib_register_think",
}

M.nodes["ch04_lib_register_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_register_end",
}

M.nodes["ch04_lib_register_repeat"] = {
    cmds = {
            {
                text = "登记册摊在灵灵的那一页：11月3日至11月20日，三本限制书籍，批准人张风霆。字迹工整，像她做事的样子。",
                type = "narration",
            },
            {
                node = "ch04_lib_register_repeat_end",
                type = "goto",
            },
        },
    id = "ch04_lib_register_repeat",
}

M.nodes["ch04_lib_register_repeat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_register_repeat_end",
}

M.nodes["ch04_lib_newspaper_first"] = {
    cmds = {
            {
                text = "三年前12月的本地晚报。赵叶翻了几页，找到一则不起眼的短讯——「本报讯，12月26日，大雁山景区后山发现一具不明身份男性尸体，警方正在调查。死者约四十岁，随身物品中无身份证件。」",
                type = "narration",
            },
            {
                node = "ch04_lib_newspaper_clue",
                type = "goto",
            },
        },
    id = "ch04_lib_newspaper_first",
}

M.nodes["ch04_lib_newspaper_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "ch04_clue_b",
                title = "大雁山不明尸体报道",
                type = "give_clue",
            },
            {
                node = "ch04_lib_newspaper_think",
                type = "goto",
            },
        },
    id = "ch04_lib_newspaper_clue",
}

M.nodes["ch04_lib_newspaper_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "12月26日。灵灵是12月25日进入大雁山的。这具尸体……是灵灵杀的人？或者说……",
                type = "thought",
            },
            {
                node = "ch04_lib_newspaper_end",
                type = "goto",
            },
        },
    id = "ch04_lib_newspaper_think",
}

M.nodes["ch04_lib_newspaper_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_newspaper_end",
}

M.nodes["ch04_lib_newspaper_repeat"] = {
    cmds = {
            {
                text = "短讯只有巴掌大的一小块，缩在版面角落。「12月26日，大雁山景区后山，不明身份男性尸体。」三年前，没有人在意过这则消息。",
                type = "narration",
            },
            {
                node = "ch04_lib_newspaper_repeat_end",
                type = "goto",
            },
        },
    id = "ch04_lib_newspaper_repeat",
}

M.nodes["ch04_lib_newspaper_repeat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_newspaper_repeat_end",
}

M.nodes["ch04_lib_archive_first"] = {
    cmds = {
            {
                text = "调取失踪人口档案需要权限。张风霆刷了工作证，电脑屏幕上跳出三年前12月的失踪人口记录。其中一条引起了赵叶的注意——「李建国，男，42岁，私家侦探。三年前12月20日报失踪，最后出现地点：市图书馆。家人称其生前在接一个私人调查委托，但未透露委托内容。」",
                type = "narration",
            },
            {
                node = "ch04_lib_archive_clue",
                type = "goto",
            },
        },
    id = "ch04_lib_archive_first",
}

M.nodes["ch04_lib_archive_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "ch04_clue_c",
                title = "私家侦探李建国失踪记录",
                type = "give_clue",
            },
            {
                node = "ch04_lib_archive_think",
                type = "goto",
            },
        },
    id = "ch04_lib_archive_clue",
}

M.nodes["ch04_lib_archive_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "私家侦探……12月20日失踪，最后出现在图书馆。灵灵11月开始在图书馆查资料。这个侦探……是灵灵雇的？",
                type = "thought",
            },
            {
                node = "ch04_lib_archive_end",
                type = "goto",
            },
        },
    id = "ch04_lib_archive_think",
}

M.nodes["ch04_lib_archive_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_archive_end",
}

M.nodes["ch04_lib_archive_repeat"] = {
    cmds = {
            {
                text = "屏幕上的记录还亮着：李建国，42岁，私家侦探，12月20日报失踪，最后出现地点——就是这间地下室所在的市图书馆。",
                type = "narration",
            },
            {
                node = "ch04_lib_archive_repeat_end",
                type = "goto",
            },
        },
    id = "ch04_lib_archive_repeat",
}

M.nodes["ch04_lib_archive_repeat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_archive_repeat_end",
}

M.nodes["ch04_lib_locker_first"] = {
    cmds = {
            {
                text = "阅览室角落有一排寄存柜，大部分是空的。其中一个柜子的门虚掩着——里面有一个空的文件袋，袋子上印着「李建国-侦探事务所」的字样。袋子里什么都没有，但内壁上有一个淡淡的金蛇纹章划痕——和宝聚永的标记一样。",
                type = "narration",
            },
            {
                node = "ch04_lib_locker_clue",
                type = "goto",
            },
        },
    id = "ch04_lib_locker_first",
}

M.nodes["ch04_lib_locker_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "ch04_clue_d",
                title = "侦探事务所文件袋",
                type = "give_clue",
            },
            {
                node = "ch04_lib_locker_think",
                type = "goto",
            },
        },
    id = "ch04_lib_locker_clue",
}

M.nodes["ch04_lib_locker_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "宝聚永来过。他们拿走了里面的东西。",
                type = "thought",
            },
            {
                node = "ch04_lib_locker_end",
                type = "goto",
            },
        },
    id = "ch04_lib_locker_think",
}

M.nodes["ch04_lib_locker_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_locker_end",
}

M.nodes["ch04_lib_locker_repeat"] = {
    cmds = {
            {
                text = "空文件袋还躺在柜子里，「李建国-侦探事务所」几个字被摩挲得发亮。内壁那道金蛇划痕很淡，不凑近根本看不见。",
                type = "narration",
            },
            {
                node = "ch04_lib_locker_repeat_end",
                type = "goto",
            },
        },
    id = "ch04_lib_locker_repeat",
}

M.nodes["ch04_lib_locker_repeat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_locker_repeat_end",
}

M.nodes["ch04_lib_seat_first"] = {
    cmds = {
            {
                text = "阅览室最里面的一个座位，靠窗，桌面上有刻字的痕迹。赵叶凑近了看——桌面上用指甲刻着一行极小的字：「起手偏左，收笔带钩。不是师父。」",
                type = "narration",
            },
            {
                node = "ch04_lib_seat_clue",
                type = "goto",
            },
        },
    id = "ch04_lib_seat_first",
}

M.nodes["ch04_lib_seat_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "ch04_clue_e",
                title = "灵灵刻在桌面的符纹",
                type = "give_clue",
            },
            {
                node = "ch04_lib_seat_think",
                type = "goto",
            },
        },
    id = "ch04_lib_seat_clue",
}

M.nodes["ch04_lib_seat_think"] = {
    cmds = {
            {
                text = "赵叶的手指在那行字上停了很久。",
                type = "narration",
            },
            {
                node = "ch04_lib_seat_think_line",
                type = "goto",
            },
        },
    id = "ch04_lib_seat_think",
}

M.nodes["ch04_lib_seat_think_line"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵姐……你在这儿分析符纹的时候，就已经知道是我了。",
                type = "thought",
            },
            {
                node = "ch04_lib_seat_end",
                type = "goto",
            },
        },
    id = "ch04_lib_seat_think_line",
}

M.nodes["ch04_lib_seat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_seat_end",
}

M.nodes["ch04_lib_seat_repeat"] = {
    cmds = {
            {
                text = "刻痕很浅，是指甲一下一下抠出来的。「起手偏左，收笔带钩。不是师父。」她坐在这个位置上，一笔一笔，把结论刻进了木头里。",
                type = "narration",
            },
            {
                node = "ch04_lib_seat_repeat_end",
                type = "goto",
            },
        },
    id = "ch04_lib_seat_repeat",
}

M.nodes["ch04_lib_seat_repeat_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_lib_seat_repeat_end",
}

return M

