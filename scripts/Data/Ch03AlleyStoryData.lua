-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch03
-- 生成时间: 2026-09-06 12:03:36
-- ============================================================================

local M = {}

M.chapter = "ch03"
M.source_file = "docs/story_原始文案_UTF8.txt"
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
                text = "他没有回头，但他的阴阳眼已经看到了——身后的阴影里，有两团灰白色的阴气在蠕动。两只爬壁鬼从墙壁上爬下来，四肢反折，脖子拧成一个诡异的角度，朝上的脸正对着赵叶。和市一中车棚里的那些一样——被禁术「定魂」固定的傀儡。",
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
                text = "两只。低阶。有人在控制他们。",
                type = "thought",
            },
            {
                node = "ch03_alley_battle_cp",
                type = "goto",
            },
        },
    id = "ch03_alley_think",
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
                node = "ch03_alley_battle_settle",
                type = "goto",
            },
        },
    id = "ch03_alley_battle_stub",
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
                text = "两只爬壁鬼化为灰白色的灰烬，被巷子里的风吹散。赵叶甩了甩手腕，刚才近身符击的时候被其中一只的爪子擦了一下，胳膊上多了一道浅浅的白痕。",
                type = "narration",
            },
            {
                node = "ch03_alley_win_think",
                type = "goto",
            },
        },
    id = "ch03_alley_win",
}

M.nodes["ch03_alley_win_think"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "两只低阶的，用来试探我的实力。宝聚永在评估我——他们想知道我还有多少战斗力，值不值得拉拢。",
                type = "thought",
            },
            {
                node = "ch03_alley_win_snake",
                type = "goto",
            },
        },
    id = "ch03_alley_win_think",
}

M.nodes["ch03_alley_win_snake"] = {
    cmds = {
            {
                text = "他蹲下来，用阴阳眼查看地面——两只爬壁鬼消失的地方，有淡淡的金蛇纹章残留，和市一中锚点石刻上的纹路一样。赵叶把两片仍在微微蠕动的低阶残片封进符纸，收了起来。",
                type = "narration",
            },
            {
                node = "ch03_alley_win_item",
                type = "goto",
            },
        },
    id = "ch03_alley_win_snake",
}

M.nodes["ch03_alley_win_item"] = {
    cmds = {
            {
                count = 2,
                item_id = "low_wall_climber_fragment",
                type = "give_item",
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

