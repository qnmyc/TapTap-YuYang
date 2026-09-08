-- ============================================================================
-- BattleSystemTest：第一、二幕战斗纯规则回归。
-- 运行：UrhoXRuntime Test/BattleSystemTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
-- ============================================================================

local BattleData = require("Data/BattleData")
local BattleModel = require("Core/BattleModel")
local GameSession = require("Core/GameSession")

local PASS_ = 0
local FAIL_ = 0

local function check(condition, message)
    if condition then
        PASS_ = PASS_ + 1
        print("[BattleTest] PASS " .. message)
    else
        FAIL_ = FAIL_ + 1
        print("[BattleTest] FAIL " .. message)
    end
end

local function noProcRandom()
    return 0.99 -- 不暴击、不附加随机异常，保证回归稳定。
end

local function createModel()
    local granted = {}
    local model = BattleModel.New(BattleData.Get("ch02_wall_climber"), nil, {
        onClue = function(id) granted[id] = true end,
    }, noProcRandom)
    model:Start()
    return model, granted
end

local function enterShield(model)
    check(model:UseSkill("skill_yinhunzhen"), "引魂阵可用")
    check(model:UseSkill("skill_fulingfu"), "封灵符可用")
    check(model:UseSkill("skill_normal_attack"), "普通攻击将敌人压至锁血线")
    check(model:GetState().shield_active == true, "爬壁鬼50HP触发怨气盾")
end

local function pickCorrect(model)
    for _, option in ipairs(model:GetReasoningOptions()) do
        if option.correct then
            return model:SubmitReasoning(option.id)
        end
    end
    return false, "没有可用正确关联"
end

local function solveShield(model)
    for _ = 1, 4 do
        check(model:UseSkill("skill_suhun"), "溯魂读取下一段残忆")
        check(pickCorrect(model), "提交当前可用的正确关联")
    end
    check(model:GetState().shield_progress == 100, "四次关联后推理进度100%")
    check(model:GetState().phase == "resolution", "破盾后进入超度/灭杀选择")
end

local function runChaoduRoute()
    local model, granted = createModel()
    enterShield(model)
    solveShield(model)
    check(model:SelectResolution("chaodu"), "选择超度")
    local state = model:GetState()
    check(state.result == "win", "超度立即结束战斗")
    check(state.reward_mp == 15, "超度恢复15点灵力")
    local clueCount = 0
    for _ in pairs(granted) do clueCount = clueCount + 1 end
    check(clueCount == 8, "战斗观察4条与溯魂4段全部经线索接口发放")

    local restored = BattleModel.New(BattleData.Get("ch02_wall_climber"), state, nil, noProcRandom)
    check(restored:WasResumed() == false and restored:GetState().result == "win",
        "已完成战斗读档恢复结算页而不重开战斗")
end

local function runMieshaRoute()
    local model = createModel()
    enterShield(model)
    solveShield(model)
    check(model:SelectResolution("miesha"), "选择灭杀后继续战斗")
    while not model:GetState().result do
        check(model:UseSkill("skill_normal_attack"), "灭杀路线继续造成伤害")
    end
    local state = model:GetState()
    check(state.result == "win", "灭杀路线击败敌人")
    check(state.reward_mp == 25, "灭杀胜利恢复25点灵力")
end

local function runFailureAndResume()
    local model = createModel()
    enterShield(model)
    check(model:UseSkill("skill_suhun"), "失败测试进入推理")
    local hpBefore = model:GetState().player.hp
    check(model:SubmitReasoning("decoy_1") == false, "错误关联被拒绝")
    check(model:GetState().player.hp < hpBefore, "错误关联触发反噬/敌人行动")
    local snapshot = model:GetState()
    local restored = BattleModel.New(BattleData.Get("ch02_wall_climber"), snapshot, nil, noProcRandom)
    check(restored:WasResumed() == true, "未完成战斗可从纯数据快照恢复")
end

local function runPersistentPenalty()
    local penalty = BattleData.Get("ch02_wall_climber").resolutions.miesha.persistent_penalty
    local session = GameSession.New()
    check(session:ApplyTemporaryMaxPenalty(penalty.id,
        penalty.max_hp_loss_percent, penalty.max_mp_loss_percent), "灭杀后施加怨念反噬")
    check(session.maxHp == 90 and session.maxSp == 80,
        "怨念反噬使生命上限-10%、灵力上限-20%")
    check(not session:ApplyTemporaryMaxPenalty(penalty.id,
        penalty.max_hp_loss_percent, penalty.max_mp_loss_percent), "同一临时惩罚不会重复叠加")
    local saved = session:ToSaveData()
    local restored = GameSession.New()
    check(restored:RestoreFromSaveData(saved), "怨念反噬可随存档恢复")
    check(restored.maxHp == 90 and restored.maxSp == 80
        and restored:GetFlag("temporary_max_penalty_resentment_backlash_active"),
        "恢复后保留临时上限与解除标记")
    check(restored:ClearTemporaryMaxPenalties() == 1
        and restored.maxHp == 100 and restored.maxSp == 100,
        "安全屋完整休息接口解除怨念反噬")
end

function Start()
    runChaoduRoute()
    runMieshaRoute()
    runFailureAndResume()
    runPersistentPenalty()
    print(string.format("[BattleTest] 结果：%d 项通过，%d 项失败", PASS_, FAIL_))
    if engine then engine:Exit() end
end
