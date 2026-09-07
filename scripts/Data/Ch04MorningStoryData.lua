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
M.ENTRY_NODE = "ch04_morning_enter"

M.nodes = {}

M.nodes["ch04_morning_enter"] = {
    cmds = {
            {
                text = "画面亮起。安全屋。时间：第三幕次日上午。赵叶是被敲门声吵醒的。他从沙发上坐起来，脑袋还有点沉——昨晚没怎么睡。",
                type = "narration",
            },
            {
                node = "ch04_morning_scene",
                type = "goto",
            },
        },
    id = "ch04_morning_enter",
}

M.nodes["ch04_morning_scene"] = {
    cmds = {
            {
                scene = "ch04_safehouse_morning",
                type = "set_scene",
            },
            {
                node = "ch04_morning_ya",
                type = "goto",
            },
        },
    id = "ch04_morning_scene",
}

M.nodes["ch04_morning_ya"] = {
    cmds = {
            {
                text = "周愿安已经起来了，坐在矮桌旁边，手里拿着一杯水，看着门的方向。",
                type = "narration",
            },
            {
                node = "ch04_morning_zy1",
                type = "goto",
            },
        },
    id = "ch04_morning_ya",
}

M.nodes["ch04_morning_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "谁。",
                type = "say",
            },
            {
                node = "ch04_morning_peephole",
                type = "goto",
            },
        },
    id = "ch04_morning_zy1",
}

M.nodes["ch04_morning_peephole"] = {
    cmds = {
            {
                text = "周愿安摇了摇头。赵叶走到门边，从猫眼看出去——张风霆站在走廊里，嘴里叼着一根没点的烟，手里拎着一袋豆浆和几根油条。赵叶拉开门。",
                type = "narration",
            },
            {
                node = "ch04_morning_zft1",
                type = "goto",
            },
        },
    id = "ch04_morning_peephole",
}

M.nodes["ch04_morning_zft1"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "早啊。买了早餐，一起吃？",
                type = "say",
            },
            {
                node = "ch04_morning_sit",
                type = "goto",
            },
        },
    id = "ch04_morning_zft1",
}

M.nodes["ch04_morning_sit"] = {
    cmds = {
            {
                text = "赵叶侧身让他进来。张风霆把早餐放在矮桌上，自来熟地找了个椅子坐下，目光扫了一圈屋里的陈设。",
                type = "narration",
            },
            {
                node = "ch04_morning_zft2",
                type = "goto",
            },
        },
    id = "ch04_morning_sit",
}

M.nodes["ch04_morning_zft2"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "你这地方……还是这么寒酸。",
                type = "say",
            },
            {
                node = "ch04_morning_zy2",
                type = "goto",
            },
        },
    id = "ch04_morning_zft2",
}

M.nodes["ch04_morning_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "有事说事。",
                type = "say",
            },
            {
                node = "ch04_morning_paper",
                type = "goto",
            },
        },
    id = "ch04_morning_zy2",
}

M.nodes["ch04_morning_paper"] = {
    cmds = {
            {
                text = "张风霆收起笑，从口袋里掏出一张折好的纸，推到赵叶面前。",
                type = "narration",
            },
            {
                node = "ch04_morning_zft3",
                type = "goto",
            },
        },
    id = "ch04_morning_paper",
}

M.nodes["ch04_morning_zft3"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我昨晚回组织查了一下。三年前，灵灵退社之后，频繁出入市图书馆的旧报刊阅览室。她借过几本书，都是限制书籍——《行疆旅社内部符法图鉴》《解封术案例汇编》《涉川地区民间神祀考》。",
                type = "say",
            },
            {
                node = "ch04_morning_zft3b",
                type = "goto",
            },
        },
    id = "ch04_morning_zft3",
}

M.nodes["ch04_morning_zft3b"] = {
    cmds = {
            {
                text = "他顿了顿。",
                type = "narration",
            },
            {
                node = "ch04_morning_zft4",
                type = "goto",
            },
        },
    id = "ch04_morning_zft3b",
}

M.nodes["ch04_morning_zft4"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "借阅记录上，还有我的名字。是我帮她调的书。",
                type = "say",
            },
            {
                node = "ch04_morning_doc",
                type = "goto",
            },
        },
    id = "ch04_morning_zft4",
}

M.nodes["ch04_morning_doc"] = {
    cmds = {
            {
                body = "市图书馆限制性书籍借阅记录（打印件）：王灵灵，三年前11月3日至11月20日，借阅《行疆旅社内部符法图鉴》《解封术案例汇编》《涉川地区民间神祀考》。批准人：张风霆。",
                docId = "borrow_printout",
                title = "灵灵借阅记录（打印件）",
                type = "show_document",
            },
            {
                node = "ch04_morning_item",
                type = "goto",
            },
        },
    id = "ch04_morning_doc",
}

M.nodes["ch04_morning_item"] = {
    cmds = {
            {
                item_id = "borrow_record_paper",
                type = "give_item",
            },
            {
                node = "ch04_morning_zy_look",
                type = "goto",
            },
        },
    id = "ch04_morning_item",
}

M.nodes["ch04_morning_zy_look"] = {
    cmds = {
            {
                text = "赵叶看着那张纸，没有说话。",
                type = "narration",
            },
            {
                node = "ch04_morning_zft5",
                type = "goto",
            },
        },
    id = "ch04_morning_zy_look",
}

M.nodes["ch04_morning_zft5"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我知道你在查灵灵的事。我也知道……她的死不是意外。",
                type = "say",
            },
            {
                node = "ch04_morning_zft6",
                type = "goto",
            },
        },
    id = "ch04_morning_zft5",
}

M.nodes["ch04_morning_zft6"] = {
    cmds = {
            {
                text = "他的声音低下去。",
                type = "narration",
            },
            {
                node = "ch04_morning_zft7",
                type = "goto",
            },
        },
    id = "ch04_morning_zft6",
}

M.nodes["ch04_morning_zft7"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "我帮不了你太多，但至少……我可以告诉你我知道的。",
                type = "say",
            },
            {
                node = "ch04_morning_ya_look",
                type = "goto",
            },
        },
    id = "ch04_morning_zft7",
}

M.nodes["ch04_morning_ya_look"] = {
    cmds = {
            {
                text = "周愿安在一旁看着张风霆，眼神很平静，但赵叶注意到她放在膝盖上的手攥紧了。",
                type = "narration",
            },
            {
                node = "ch04_morning_zy3",
                type = "goto",
            },
        },
    id = "ch04_morning_ya_look",
}

M.nodes["ch04_morning_zy3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "去图书馆。",
                type = "say",
            },
            {
                node = "ch04_morning_zft8",
                type = "goto",
            },
        },
    id = "ch04_morning_zy3",
}

M.nodes["ch04_morning_zft8"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "现在？",
                type = "say",
            },
            {
                node = "ch04_morning_zy4",
                type = "goto",
            },
        },
    id = "ch04_morning_zft8",
}

M.nodes["ch04_morning_zy4"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "现在。灵灵三年前在查什么，我们得先搞清楚。",
                type = "say",
            },
            {
                node = "ch04_morning_leave",
                type = "goto",
            },
        },
    id = "ch04_morning_zy4",
}

M.nodes["ch04_morning_leave"] = {
    cmds = {
            {
                text = "三人匆匆吃了早餐，出门。张风霆开车，赵叶坐在副驾，周愿安坐在后排。车载广播又在播大雁山的土味广告，赵叶面无表情地伸手关掉了。车内很安静。张风霆偶尔从后视镜看一眼周愿安，欲言又止。周愿安看着窗外，没有说话。",
                type = "narration",
            },
            {
                node = "ch04_morning_lib_arrive",
                type = "goto",
            },
        },
    id = "ch04_morning_leave",
}

M.nodes["ch04_morning_lib_arrive"] = {
    cmds = {
            {
                text = "市图书馆是一栋老式建筑，外墙爬满了爬山虎，门口的台阶上坐着几个晒太阳的老人。三人走进去，张风霆出示了行疆旅社的工作证，管理员带他们去了旧报刊阅览室——一个在地下室的小房间，堆满了泛黄的报纸合订本和旧档案。",
                type = "narration",
            },
            {
                node = "ch04_morning_lib_scene",
                type = "goto",
            },
        },
    id = "ch04_morning_lib_arrive",
}

M.nodes["ch04_morning_lib_scene"] = {
    cmds = {
            {
                scene = "ch04_library_archive_room",
                type = "set_scene",
            },
            {
                node = "ch04_morning_lib_tutorial",
                type = "goto",
            },
        },
    id = "ch04_morning_lib_scene",
}

M.nodes["ch04_morning_lib_tutorial"] = {
    cmds = {
            {
                mode = "modal",
                text = "【自由探索·市图书馆旧报刊阅览室】调查借阅登记册、旧报纸合订本、失踪人口档案、储物柜、灵灵的座位，收集全部五条线索后，再离开阅览室与张风霆交谈。",
                type = "system_message",
            },
            {
                node = "ch04_morning_lib_end",
                type = "goto",
            },
        },
    id = "ch04_morning_lib_tutorial",
}

M.nodes["ch04_morning_lib_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch04_morning_lib_end",
}

return M

