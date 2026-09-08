-- 场景六衔接的玩法适配层：在生成的楼道剧情注册前应用，避免重生成 TXT 丢失空间交互。
local M = {}

function M.Apply(data)
    local nodes = data.nodes
    local function node(id, cmds)
        nodes[id] = { id = id, cmds = cmds }
    end
    local function finish()
        return { type = "end", mode = "state", state = "EXPLORATION" }
    end
    node("ch01_shed_box_info", {
        { type = "say", speaker = "周大伟", text = "信……和我给女儿攒的钱，放一起了。我怕楼房不安全，就藏到了这个废弃车棚里。那边梯子通向屋顶夹层，左边那个旧铁盒就是。" },
        { type = "set_flag", key = "ch01_ladder_unlocked", value = true },
        { type = "narration", text = "走到梯子前，向前推摇杆就能爬上夹层；在上方入口向下推摇杆可以返回。" },
        finish(),
    })
    node("ch01_shed_wait_ladder", { finish() })
    node("ch01_loft_idle", { finish() })
    node("ch01_ladder_search", {
        { type = "set_scene", scene = "ch01_carport_loft" },
        { type = "narration", text = "赵叶踩着吱呀作响的梯子爬上夹层。覆满灰尘的木板上，并排放着三个旧铁盒。身后平台中央是下梯的入口，向下推摇杆即可返回。" },
        finish(),
    })
    node("ch01_ladder_choice", { finish() })
    node("ch01_ladder_p1", {
        { type = "narration", text = "他试着掀动中间的铁盒。一窝灰老鼠从后面的缝隙里吱吱尖叫着四散奔逃，带起一股腐臭的暖风。赵叶连忙缩回手。" },
        finish(),
    })
    node("ch01_ladder_p2", {
        { type = "narration", text = "他碰了碰右边的铁盒。几只油亮的蟑螂从缝隙里涌出来，擦着他的手腕爬过。他强忍着恶心，收回手。" },
        finish(),
    })
    node("ch01_ladder_p3", {
        { type = "set_flag", key = "ch01_loft_box_open", value = true },
        { type = "narration", text = "他深吸一口气，掀开左边铁盒的盖子。盒子里空空如也，信和钱都不见了。盒旁的缝隙里，露出一片烧焦的纸角。" },
        { type = "thought", speaker = "赵叶", text = "被别人拿走了？那片纸角……用阴阳眼看看。" },
        finish(),
    })
    node("ch01_loft_box_repeat", {
        { type = "narration", text = "铁盒已经打开，里面什么也没有。" }, finish(),
    })
    node("ch01_ladder_p3_02", { finish() })
    node("ch01_loft_descend", {
        { type = "condition", flag = "ch01_loft_scrap_taken", op = "is_true",
          then_goto = "ch01_ladder_break", else_goto = "ch01_loft_return" },
    })
    node("ch01_loft_return", {
        { type = "set_scene", scene = "ch01_abandoned_carport" }, finish(),
    })
    node("ch01_ladder_break", {
        { type = "set_scene", scene = "ch01_abandoned_carport" },
        { type = "set_flag", key = "ch01_ladder_broken", value = true },
        { type = "narration", text = "赵叶收好纸角，沿梯子往下爬。刚踩实地面，身后的梯子发出一声垂死的呻吟，紧接着「咔嚓」一声脆响，从中间断成了两截，砸在地上扬起一片灰尘。" },
        { type = "goto", node = "ch01_shed_idle_enter" },
    })
    -- 奖励发放完成后才标记取走；提前下去不会折梯，仍可回来完成调查。
    local cmds = nodes.ch01_shed_scrap_item.cmds
    table.insert(cmds, #cmds, { type = "set_flag", key = "ch01_loft_scrap_taken", value = true })
    nodes.ch01_shed_scrap_first.cmds[1].text = "铁盒旁的缝隙里，夹着一片烧焦的纸角，边缘蜷曲发黑。在阴阳眼的视野里，烧焦的纤维慢慢浮现出轮廓。残片上只剩下一个字。「死」。"
end

return M
