-- ============================================================================
-- BattleData：第一、二幕正式战斗数值。
-- 来源：策划最新《行疆1_第一二幕_战斗与数值.json》（2026-09-06）。
--
-- 文档中的旧 id「battle_ch1_climbing_ghost」和“第一幕（原第二幕）”属于旧章节
-- 标记；当前正式剧情把市一中旧仓库车棚放在第二幕，因此继续使用稳定运行时 id
-- ch02_wall_climber。除章节标记外，技能、敌人数值、线索、推理和奖励均按最新表。
-- ============================================================================

local M = {}

M.battles = {
    ch02_wall_climber = {
        battle_id = "ch02_wall_climber",
        chapter = 2,
        location = "市一中旧仓库车棚",
        display_name = "爬壁鬼 · 怨气护盾",
        next_node = "ch02_wh_battle_win_item",
        checkpoint_id = "auto",
        death_message = "你被爬壁鬼的怨念击溃",
        reload_point = "仓库后窗入口（战斗开始前）",

        player = {
            hp_max = 100,
            mp_max = 100,
            hp_init = 100,
            mp_init = 100,
            critical_rate = 0.20,
            critical_multiplier = 1.5,
            passive_mp_cost = 2,
        },

        skills = {
            {
                id = "skill_yinhunzhen",
                name = "引魂阵",
                type = "shield",
                mp_cost = 15,
                shield_value = 40,
                shield_duration = 3,
                mp_regen_per_turn = 5,
                description = "获得40点护盾，持续3回合；护盾存在时每回合恢复5点灵力。",
            },
            {
                id = "skill_fulingfu",
                name = "封灵符",
                type = "damage_debuff",
                mp_cost = 10,
                damage = 35,
                attack_reduction = 0.30,
                debuff_duration = 2,
                description = "造成35点伤害，目标攻击力降低30%，持续2回合。",
            },
            {
                id = "skill_suhun",
                name = "溯魂",
                type = "soul_trace",
                mp_cost = 15,
                clue_count = 1,
                description = "读取生前记忆，获得1条溯魂线索并进入战斗推理。",
            },
            {
                id = "skill_zhenhun",
                name = "镇魂",
                type = "control",
                mp_cost = 20,
                attack_reduction = 0.50,
                debuff_duration = 2,
                next_suhun_clue_count = 2,
                next_reasoning_fail_safe = true,
                description = "目标攻击力降低50%两回合；下次溯魂获得2条线索，且推理失败不扣生命。",
            },
            {
                id = "skill_normal_attack",
                name = "普通攻击",
                type = "damage",
                mp_cost = 0,
                damage = 15,
                description = "造成15点伤害。",
            },
        },

        enemy = {
            enemy_id = "enemy_climbing_ghost",
            name = "爬壁鬼",
            hp_max = 100,
            hp_init = 100,
            attack = 14,
            description = "三年前为救困在四楼火场中的孩子，沿外墙攀爬时坠亡的母亲。",
            skills = {
                normal = { id = "ghost_skill_1", name = "利爪挥击", damage = 14 },
                special = {
                    id = "ghost_skill_2", name = "壁面突袭", damage = 20,
                    cooldown = 3, status = "bleeding", status_chance = 0.30,
                    status_damage = 4, status_duration = 2,
                },
                ultimate = {
                    id = "ghost_skill_3", name = "怨念攀爬", damage = 30,
                    cooldown = 2, status = "fear", status_chance = 0.30,
                    status_duration = 1,
                },
            },
        },

        resentment_shield = {
            trigger_hp = 50,
            progress_per_success = 25,
            fail_hp_loss = 15,
            successes_required = 4,
        },

        observation_clues = {
            { id = "obs_broken_nails", title = "断裂的指甲", trigger = "battle_start" },
            { id = "obs_always_climbing", title = "总是向上爬", trigger = "first_enemy_action" },
            { id = "obs_not_aiming_vitals", title = "不瞄准要害", trigger = "first_enemy_hit" },
            { id = "obs_muttering_child", title = "念叨「孩子」", trigger = "skill_fulingfu" },
        },

        soul_trace_clues = {
            { id = "trace_smoking_building", title = "冒烟的旧楼", order = 1 },
            { id = "trace_climbing_woman", title = "攀爬的女人", order = 2 },
            { id = "trace_heart_rending_cry", title = "撕心裂肺的喊声", order = 3 },
            { id = "trace_the_fall", title = "坠落", order = 4 },
        },

        reasoning_connections = {
            {
                id = "line_1",
                members = { "obs_broken_nails", "trace_climbing_woman" },
                label = "断裂的指甲 + 攀爬的女人",
                result = "她用手攀爬粗糙外墙，指甲磨断了仍没有停下。",
            },
            {
                id = "line_2",
                members = { "obs_always_climbing", "trace_smoking_building" },
                label = "总是向上爬 + 冒烟的旧楼",
                result = "她不是在追击，而是在反复向冒烟旧楼的四楼攀爬。",
            },
            {
                id = "line_3",
                members = { "obs_muttering_child", "trace_heart_rending_cry" },
                label = "念叨「孩子」 + 撕心裂肺的喊声",
                result = "她的孩子被困在四楼；执念始终停在救人的那一刻。",
            },
            {
                id = "line_4",
                members = {
                    "obs_not_aiming_vitals", "obs_broken_nails", "obs_always_climbing",
                    "obs_muttering_child", "trace_smoking_building", "trace_climbing_woman",
                    "trace_heart_rending_cry", "trace_the_fall",
                },
                requires = { "line_1", "line_2", "line_3" },
                label = "整合全部观察与四段残忆",
                result = "她不是恶鬼，只是一个在火灾中爬墙救子、坠亡后仍重复救人动作的母亲。",
            },
        },

        reasoning_decoys = {
            { id = "decoy_1", members = { "obs_broken_nails", "trace_smoking_building" }, label = "断裂的指甲 + 冒烟的旧楼" },
            { id = "decoy_2", members = { "obs_not_aiming_vitals", "trace_climbing_woman" }, label = "不瞄准要害 + 攀爬的女人" },
        },

        resolutions = {
            chaodu = {
                label = "超度",
                mp_reward = 15,
                story_closed = true,
                text = "赵叶收起杀意，以灵力安抚那段被困在火场中的执念。女人终于看见孩子已被救下，灰白身影在一声轻叹中散去。",
            },
            miesha = {
                label = "灭杀",
                mp_reward = 25,
                story_closed = false,
                persistent_penalty = {
                    id = "resentment_backlash",
                    name = "怨念反噬",
                    max_mp_loss_percent = 0.20,
                    max_hp_loss_percent = 0.10,
                    clear_on = "safe_house_full_rest",
                },
                text = "赵叶选择以符法强行灭杀。爬壁鬼怨念爆发，怨念攀爬解锁；必须继续战斗至生命归零。",
            },
        },

        rewards = {
            items = { "sealed_wall_climber_fragment", "enslaved_obsession" },
        },
    },
}

function M.Get(battleId)
    return M.battles[battleId]
end

return M
