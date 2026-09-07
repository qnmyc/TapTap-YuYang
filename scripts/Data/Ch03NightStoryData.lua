-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch03
-- 生成时间: 2026-09-06 16:17:46
-- ============================================================================

local M = {}

M.chapter = "ch03"
M.source_file = "docs/story_原始文案_UTF8.txt"
M.ENTRY_NODE = "ch03_night_enter"

M.nodes = {}

M.nodes["ch03_night_enter"] = {
    cmds = {
            {
                text = "赵叶回到出租屋，推开门——门虚掩着。他明明锁了门。赵叶的手立刻摸向口袋里的黄符，侧身闪进门，快速扫视屋内。",
                type = "narration",
            },
            {
                node = "ch03_night_enter_scene",
                type = "goto",
            },
        },
    id = "ch03_night_enter",
}

M.nodes["ch03_night_enter_scene"] = {
    cmds = {
            {
                scene = "ch03_safehouse_return",
                type = "set_scene",
            },
            {
                node = "ch03_night_notebook",
                type = "goto",
            },
        },
    id = "ch03_night_enter_scene",
}

M.nodes["ch03_night_notebook"] = {
    cmds = {
            {
                text = "周愿安坐在沙发上，面前的矮桌上摊着赵叶的笔记本——他记录退队后日常的那本。",
                type = "narration",
            },
            {
                node = "ch03_night_zy1",
                type = "goto",
            },
        },
    id = "ch03_night_notebook",
}

M.nodes["ch03_night_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你翻我东西。",
                type = "say",
            },
            {
                node = "ch03_night_ya1",
                type = "goto",
            },
        },
    id = "ch03_night_zy1",
}

M.nodes["ch03_night_ya1"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我在找我妈的东西。你这里没有。",
                type = "say",
            },
            {
                node = "ch03_night_zy_look",
                type = "goto",
            },
        },
    id = "ch03_night_ya1",
}

M.nodes["ch03_night_zy_look"] = {
    cmds = {
            {
                text = "赵叶走过去，一把拿起笔记本，翻到最后一页——那行被划掉的字「行疆旅社……黄静淑……解封术……」还在。他看着周愿安。",
                type = "narration",
            },
            {
                node = "ch03_night_zy2",
                type = "goto",
            },
        },
    id = "ch03_night_zy_look",
}

M.nodes["ch03_night_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你看到了什么。",
                type = "say",
            },
            {
                node = "ch03_night_ya_confess1",
                type = "goto",
            },
        },
    id = "ch03_night_zy2",
}

M.nodes["ch03_night_ya_confess1"] = {
    cmds = {
            {
                text = "周愿安站起来，走到窗边，背对着他。",
                type = "narration",
            },
            {
                node = "ch03_night_ya_confess1_line",
                type = "goto",
            },
        },
    id = "ch03_night_ya_confess1",
}

M.nodes["ch03_night_ya_confess1_line"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "他们都说我妈是心脏病死的，我爸也是。我不信。",
                type = "say",
            },
            {
                node = "ch03_night_ya_confess2",
                type = "goto",
            },
        },
    id = "ch03_night_ya_confess1_line",
}

M.nodes["ch03_night_ya_confess2"] = {
    cmds = {
            {
                text = "她转过身，看着赵叶。",
                type = "narration",
            },
            {
                node = "ch03_night_ya_confess2_line",
                type = "goto",
            },
        },
    id = "ch03_night_ya_confess2",
}

M.nodes["ch03_night_ya_confess2_line"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我知道宝聚永在给我打生活费，我知道他们在监视我，我也知道你——赵叶，跟我妈的死有关系。",
                type = "say",
            },
            {
                node = "ch03_night_ya_confess3",
                type = "goto",
            },
        },
    id = "ch03_night_ya_confess2_line",
}

M.nodes["ch03_night_ya_confess3"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我打不过你。我也不打算杀宝聚永的人。我只是想让你知道真相——我妈为什么死，你在其中扮演了什么角色。然后，你自己决定怎么做。",
                type = "say",
            },
            {
                node = "ch03_night_zy3",
                type = "goto",
            },
        },
    id = "ch03_night_ya_confess3",
}

M.nodes["ch03_night_zy3"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你在利用我。",
                type = "say",
            },
            {
                node = "ch03_night_ya4",
                type = "goto",
            },
        },
    id = "ch03_night_zy3",
}

M.nodes["ch03_night_ya4"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "是。你也可以选择不被利用。但你会吗？",
                type = "say",
            },
            {
                node = "ch03_night_zy_silent",
                type = "goto",
            },
        },
    id = "ch03_night_ya4",
}

M.nodes["ch03_night_zy_silent"] = {
    cmds = {
            {
                text = "赵叶沉默了。他看着这个十七岁的女孩，她的眼神里没有恐惧，只有一种冷静的、近乎冷酷的决心。但他没有办法拒绝。因为他确实想知道灵灵的死到底是怎么回事，因为他对灵灵有愧疚。",
                type = "narration",
            },
            {
                node = "ch03_night_zy4",
                type = "goto",
            },
        },
    id = "ch03_night_zy_silent",
}

M.nodes["ch03_night_zy4"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你早就知道我会来。",
                type = "say",
            },
            {
                node = "ch03_night_ya5",
                type = "goto",
            },
        },
    id = "ch03_night_zy4",
}

M.nodes["ch03_night_ya5"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我妈说过，如果有一天你来找我，就说明我爸也出事了。我等了半年。你终于来了。",
                type = "say",
            },
            {
                node = "ch03_night_confess_clue",
                type = "goto",
            },
        },
    id = "ch03_night_ya5",
}

M.nodes["ch03_night_confess_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "yuanan_confess",
                title = "周愿安的坦白",
                type = "give_clue",
            },
            {
                node = "ch03_night_zy_think",
                type = "goto",
            },
        },
    id = "ch03_night_confess_clue",
}

M.nodes["ch03_night_zy_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "半年……周大伟半年前死的。她等了半年。她一直在等我出现。",
                type = "thought",
            },
            {
                node = "ch03_night_usb_out",
                type = "goto",
            },
        },
    id = "ch03_night_zy_think",
}

M.nodes["ch03_night_usb_out"] = {
    cmds = {
            {
                text = "赵叶从口袋里掏出那个 U 盘，放在矮桌上。",
                type = "narration",
            },
            {
                node = "ch03_night_zy5",
                type = "goto",
            },
        },
    id = "ch03_night_usb_out",
}

M.nodes["ch03_night_zy5"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "宝聚永的人给我的。灵灵三年前最后去过的地方，都在里面。",
                type = "say",
            },
            {
                node = "ch03_night_ya6",
                type = "goto",
            },
        },
    id = "ch03_night_zy5",
}

M.nodes["ch03_night_ya6"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "你不打开看看？",
                type = "say",
            },
            {
                node = "ch03_night_zy6",
                type = "goto",
            },
        },
    id = "ch03_night_ya6",
}

M.nodes["ch03_night_zy6"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "一起看。",
                type = "say",
            },
            {
                node = "ch03_night_usb_open",
                type = "goto",
            },
        },
    id = "ch03_night_zy6",
}

M.nodes["ch03_night_usb_open"] = {
    cmds = {
            {
                text = "赵叶找出一台旧笔记本电脑，插上 U 盘。U 盘里只有一个文件夹，名字是「WL-1225」——王灵灵，12月25日。打开文件夹，里面是一些截图和文本文件，像是宝聚永监视灵灵时记录的活动轨迹。",
                type = "narration",
            },
            {
                node = "ch03_usb_doc1",
                type = "goto",
            },
        },
    id = "ch03_night_usb_open",
}

M.nodes["ch03_usb_doc1"] = {
    cmds = {
            {
                body = "王灵灵，三年前十一月频繁出入市图书馆，借阅《行疆旅社内部符法图鉴》（限制书籍）。借阅记录上有张风霆的名字——是他帮她调的书。",
                docId = "usb_lib_borrow",
                title = "市图书馆_借阅记录.txt",
                type = "show_document",
            },
            {
                node = "ch03_usb_doc1_clue",
                type = "goto",
            },
        },
    id = "ch03_usb_doc1",
}

M.nodes["ch03_usb_doc1_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "lib_borrow",
                title = "灵灵的图书馆借阅记录",
                type = "give_clue",
            },
            {
                node = "ch03_usb_doc2",
                type = "goto",
            },
        },
    id = "ch03_usb_doc1_clue",
}

M.nodes["ch03_usb_doc2"] = {
    cmds = {
            {
                body = "一张景区门票存根的照片，日期是三年前十二月二十五日。门票背面用圆珠笔写着一行字：「山涧左转，第三块石头下面」。",
                docId = "usb_dayan_record",
                title = "大雁山_出入记录.jpg",
                type = "show_document",
            },
            {
                node = "ch03_usb_doc2_clue",
                type = "goto",
            },
        },
    id = "ch03_usb_doc2",
}

M.nodes["ch03_usb_doc2_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "dayan_ticket",
                title = "大雁山门票存根",
                type = "give_clue",
            },
            {
                node = "ch03_usb_doc3",
                type = "goto",
            },
        },
    id = "ch03_usb_doc2_clue",
}

M.nodes["ch03_usb_doc3"] = {
    cmds = {
            {
                body = "三年前十二月二十五日，灵灵进入大雁山后山，未再出来。宝聚永的监视记录到此为止。",
                docId = "usb_last_trace",
                title = "最后行踪.txt",
                type = "show_document",
            },
            {
                node = "ch03_usb_doc3_clue",
                type = "goto",
            },
        },
    id = "ch03_usb_doc3",
}

M.nodes["ch03_usb_doc3_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "last_trace",
                title = "灵灵的最后行踪",
                type = "give_clue",
            },
            {
                node = "ch03_usb_doc4",
                type = "goto",
            },
        },
    id = "ch03_usb_doc3_clue",
}

M.nodes["ch03_usb_doc4"] = {
    cmds = {
            {
                body = "一张手写的符纹分析笔记的照片，字迹是灵灵的。上面写着：「起手式偏左三寸，收笔带钩，转折处有顿笔——不是师父的画法，是叶儿的。」",
                docId = "usb_fuwen",
                title = "符纹分析_截图.png",
                type = "show_document",
            },
            {
                node = "ch03_usb_doc4_clue",
                type = "goto",
            },
        },
    id = "ch03_usb_doc4",
}

M.nodes["ch03_usb_doc4_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "fuwen_analysis",
                title = "灵灵的符纹分析",
                type = "give_clue",
            },
            {
                node = "ch03_usb_fuwen_react",
                type = "goto",
            },
        },
    id = "ch03_usb_doc4_clue",
}

M.nodes["ch03_usb_fuwen_react"] = {
    cmds = {
            {
                text = "赵叶看到最后一张截图的时候，手指停住了。屏幕上，灵灵的字迹工整而清晰，每一个字都像一把刀。「是叶儿的。」他的手在抖，不是因为冷。",
                type = "narration",
            },
            {
                node = "ch03_usb_fuwen_think",
                type = "goto",
            },
        },
    id = "ch03_usb_fuwen_react",
}

M.nodes["ch03_usb_fuwen_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "灵灵姐，你查到了。",
                type = "thought",
            },
            {
                node = "ch03_usb_ya_look",
                type = "goto",
            },
        },
    id = "ch03_usb_fuwen_think",
}

M.nodes["ch03_usb_ya_look"] = {
    cmds = {
            {
                text = "周愿安在旁边看着屏幕，没有说话。但她的眼神很复杂——有恨，有痛，还有一丝赵叶看不透的东西。过了很久，周愿安开口了，声音很轻。",
                type = "narration",
            },
            {
                node = "ch03_usb_ya_ask",
                type = "goto",
            },
        },
    id = "ch03_usb_ya_look",
}

M.nodes["ch03_usb_ya_ask"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我妈最后去的地方是大雁山。我爸半年前也被人看到在大雁山附近出现过。你要去吗？",
                type = "say",
            },
            {
                node = "ch03_usb_zy1",
                type = "goto",
            },
        },
    id = "ch03_usb_ya_ask",
}

M.nodes["ch03_usb_zy1"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你早就知道这些。",
                type = "say",
            },
            {
                node = "ch03_usb_ya2",
                type = "goto",
            },
        },
    id = "ch03_usb_zy1",
}

M.nodes["ch03_usb_ya2"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "我知道我妈去过大雁山。但我不知道她在那儿发生了什么。宝聚永给我的 U 盘里没有这些——他们只给了我他们想让我知道的。但你不一样。宝聚永想拉拢你，所以他们会给你更多信息。我需要你去大雁山，找到我妈留下的东西。",
                type = "say",
            },
            {
                node = "ch03_usb_zy2",
                type = "goto",
            },
        },
    id = "ch03_usb_ya2",
}

M.nodes["ch03_usb_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "如果我不去呢？",
                type = "say",
            },
            {
                node = "ch03_usb_ya3",
                type = "goto",
            },
        },
    id = "ch03_usb_zy2",
}

M.nodes["ch03_usb_ya3"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "那我就自己去。我可能会死在那儿。但至少我试过了。",
                type = "say",
            },
            {
                node = "ch03_usb_zy_agree",
                type = "goto",
            },
        },
    id = "ch03_usb_ya3",
}

M.nodes["ch03_usb_zy_agree"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……我去。但你得跟我一起。我不能把你一个人留在这儿，宝聚永随时可能来。",
                type = "say",
            },
            {
                node = "ch03_usb_ya_deal",
                type = "goto",
            },
        },
    id = "ch03_usb_zy_agree",
}

M.nodes["ch03_usb_ya_deal"] = {
    cmds = {
            {
                text = "周愿安的嘴角微微弯了一下，幅度很小，转瞬即逝。",
                type = "narration",
            },
            {
                node = "ch03_usb_ya_deal_line",
                type = "goto",
            },
        },
    id = "ch03_usb_ya_deal",
}

M.nodes["ch03_usb_ya_deal_line"] = {
    cmds = {
            {
                speaker = "周愿安",
                text = "成交。",
                type = "say",
            },
            {
                node = "ch03_night_deep",
                type = "goto",
            },
        },
    id = "ch03_usb_ya_deal_line",
}

M.nodes["ch03_night_deep"] = {
    cmds = {
            {
                text = "夜深了。赵叶在沙发上打坐恢复灵力，周愿安睡在里屋的床上——赵叶把自己的床让给了她，自己睡沙发。屋子里很安静，只有窗外偶尔传来的风声。",
                type = "narration",
            },
            {
                node = "ch03_night_meditate",
                type = "goto",
            },
        },
    id = "ch03_night_deep",
}

M.nodes["ch03_night_meditate"] = {
    cmds = {
            {
                action = "meditate",
                type = "safehouse",
            },
            {
                node = "ch03_night_phone",
                type = "goto",
            },
        },
    id = "ch03_night_meditate",
}

M.nodes["ch03_night_phone"] = {
    cmds = {
            {
                anonymous = true,
                requireConfirm = true,
                text = "大雁山有我们的人。你去了，就别想走。——宝聚永",
                type = "show_phone",
            },
            {
                node = "ch03_night_zy_think2",
                type = "goto",
            },
        },
    id = "ch03_night_phone",
}

M.nodes["ch03_night_zy_think2"] = {
    cmds = {
            {
                text = "赵叶删掉短信，把手机扣在沙发垫底下。他看着天花板上那道细长的裂缝，思绪慢慢沉了下去。窗外，远处的天边，一道暗红色的光一闪而过——魇祟的气息。",
                type = "narration",
            },
            {
                node = "ch03_night_zy_think2_line",
                type = "goto",
            },
        },
    id = "ch03_night_zy_think2",
}

M.nodes["ch03_night_zy_think2_line"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "是我欠你们的。",
                type = "thought",
            },
            {
                node = "ch03_night_quest_clue",
                type = "goto",
            },
        },
    id = "ch03_night_zy_think2_line",
}

M.nodes["ch03_night_quest_clue"] = {
    cmds = {
            {
                action = "add",
                clue_id = "dayan_quest",
                title = "前往大雁山",
                type = "give_clue",
            },
            {
                node = "ch03_night_quest_toast",
                type = "goto",
            },
        },
    id = "ch03_night_quest_clue",
}

M.nodes["ch03_night_quest_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "第三幕·完 —— 试探与监视记录。当前任务：前往大雁山，寻找灵灵留下的线索。同行人员：赵叶、周愿安。",
                type = "system_message",
            },
            {
                node = "ch03_act3_complete_flag",
                type = "goto",
            },
        },
    id = "ch03_night_quest_toast",
}

M.nodes["ch03_act3_complete_flag"] = {
    cmds = {
            {
                key = "ch03_act3_complete",
                type = "set_flag",
                value = true,
            },
            {
                node = "ch03_act3_complete_cp",
                type = "goto",
            },
        },
    id = "ch03_act3_complete_flag",
}

M.nodes["ch03_act3_complete_cp"] = {
    cmds = {
            {
                type = "checkpoint",
            },
            {
                node = "ch03_act3_banner",
                type = "goto",
            },
        },
    id = "ch03_act3_complete_cp",
}

M.nodes["ch03_act3_banner"] = {
    cmds = {
            {
                mode = "banner",
                text = "第三幕·完 —— 试探与监视记录",
                type = "system_message",
            },
            {
                node = "ch03_act3_end",
                type = "goto",
            },
        },
    id = "ch03_act3_banner",
}

M.nodes["ch03_act3_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch03_act3_end",
}

M.nodes["ch03_night_idle"] = {
    cmds = {
            {
                options = {
                        {
                            ["goto"] = "ch03_night_to_ch04",
                            id = "opt_start_ch04",
                            text = "睡去（第四幕·次日上午）",
                        },
                        {
                            ["goto"] = "ch03_night_look",
                            id = "opt_look_night3",
                            text = "看看桌上的东西",
                        },
                    },
                type = "choice",
            },
        },
    id = "ch03_night_idle",
}

M.nodes["ch03_night_to_ch04"] = {
    cmds = {
            {
                node = "ch04_morning_enter",
                state = "STORY",
                terminal = true,
                type = "enter_state",
            },
        },
    id = "ch03_night_to_ch04",
}

M.nodes["ch03_night_look"] = {
    cmds = {
            {
                text = "矮桌上，那个金属外壳的 U 盘静静躺着，标签「12-25」在月光下泛着冷光。灵灵的符纹分析、大雁山的门票、最后的行踪——每一条，都指向同一个地方。",
                type = "narration",
            },
            {
                node = "ch03_night_idle",
                type = "goto",
            },
        },
    id = "ch03_night_look",
}

return M

