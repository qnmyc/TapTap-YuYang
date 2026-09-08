-- ============================================================================
-- LoreBookData：第一至四幕世界观词条。
-- entries 按玩家第一次接触概念的剧情顺序排列；每两个条目组成一个跨页。
-- 未解锁条目只保留占位页，UI 不显示标题或正文，避免提前泄露。
-- ============================================================================

local M = {}

M.entries = {
    {
        id = "lingli",
        chapter = 1,
        title = "灵力（蓝条）",
        content = "精神力量与生命能量的混合体，用于开启阴阳眼、绘制符纸、布置符阵和抵抗精神侵蚀。遭遇恐怖场景或使用禁术时会额外消耗；灵力越低，对精神侵蚀的抵抗能力越弱。在安全屋打坐可以完全恢复。",
        defaultUnlocked = true,
    },
    {
        id = "yinyang",
        chapter = 1,
        title = "阴阳眼",
        content = "赵叶天生具备的能力。开启后可以看见鬼物的真实形态和残留阴气痕迹。战斗中被动开启时，每回合消耗 2 点灵力，所有攻击的暴击率提高 20%，暴击伤害为 1.5 倍。修为高深者也能强行为他人开启，但会损伤受术者的眼睛。",
        defaultUnlocked = true,
    },
    {
        id = "xingjiang",
        chapter = 1,
        title = "行疆旅社",
        content = "以展翅鸿雁剪影为公章的除鬼组织，内部有队长等等级体系，并收藏《行疆旅社内部符法图鉴》一类限制书籍。旅社与大雁山蚩煞相互依存：蚩煞以灵气滋养旅社，旅社则为蚩煞提供香火。其成员以保护生者为第一要务。",
        unlockAnyFlags = { "clue_promotion_letter" },
    },
    {
        id = "baojuyong",
        chapter = 1,
        title = "宝聚永",
        content = "活跃在涉川市及周边的神秘组织，与行疆旅社对立。成员以金蛇纹身为标识，在旅社档案中被标记为“乙级威胁”。他们掌握驱策亡魂的禁术，会在特定地点布设邪祀锚点，并试图抬高魇祟与蚩煞匹敌；同时又会替死者抚养遗孤，真实动机仍不明确。",
        unlockAnyFlags = { "lore_baojuyong" },
    },
    {
        id = "safehouse",
        chapter = 1,
        title = "安全屋",
        content = "赵叶的出租屋，也是不会触发敌袭的休整地点。可以在这里打坐完全恢复灵力、使用恢复道具、存档，以及消耗灵力审讯已经收服的鬼物残片。",
        unlockAnyFlags = { "ch01_act1_complete" },
        unlockAnyScenes = {
            "ch01_safehouse", "ch01_rental_room_next_day", "ch02_safehouse_night",
            "ch03_safehouse", "ch03_safehouse_return", "ch04_safehouse_morning",
            "ch04_safehouse_evening",
        },
    },
    {
        id = "chisha",
        chapter = 2,
        title = "大雁山蚩煞",
        content = "流传于涉川市大雁山地区的民间神祀。传说上古蚩尤死后，一缕煞气落入大雁山，化为蛇身人面的神。崇拜者相信它能够实现活人的愿望、驱策亡魂；它与行疆旅社之间维持着相互依存的关系。",
        unlockAnyFlags = { "lore_chisha" },
    },
    {
        id = "yansui",
        chapter = 2,
        title = "魇祟",
        content = "宝聚永供奉、企图用来匹敌蚩煞的邪祀。石刻呈蛇身人面，缠绕藤蔓纹，底部刻有蛇咬尾图案，蛇身五个节点对应五处锚点。锚点以血喂养，会吸引附近游魂并将其转化为可驱策的鬼物，还会标记活人，使鬼物主动锁定目标。",
        unlockAnyFlags = { "clue_anchor", "lore_chisha" },
    },
    {
        id = "resentment_shield",
        chapter = 2,
        title = "怨气护盾",
        content = "高级鬼怪被极强执念笼罩时形成的护盾，打破前所有攻击伤害都被强制归零。必须通过溯魂读取生前记忆、收集现场线索并完成推理关联，查清执念与死因，才能打破对未知的恐惧并造成有效伤害。化解怨气有时还会带来意外收获。",
        unlockAnyFlags = {
            "clue_obs_broken_nails", "clue_trace_smoking_building",
            "notebook_reasoning_ch02_reasoning_shield_step",
        },
    },
}

M.byId = {}
for index, entry in ipairs(M.entries) do
    entry.storyOrder = index
    M.byId[entry.id] = entry
end

return M
