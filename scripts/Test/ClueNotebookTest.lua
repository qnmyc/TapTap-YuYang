-- ============================================================================
-- ClueNotebookTest：四幕线索簿数据、推理、存档与覆盖层集成测试。
-- 运行：UrhoXRuntime Test/ClueNotebookTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
-- ============================================================================

local GameApp = require("GameApp")
local GameSession = require("Core/GameSession")
local Model = require("Core/ClueNotebookModel")
local Data = require("Data/ClueNotebookData")
local Registry = require("Data/StoryRegistry")
local StateStack = require("Core/StateStack")

local app_ = nil
local phase_ = 0
local pass_, fail_ = 0, 0

local function check(cond, msg)
    if cond then pass_ = pass_ + 1; print("[ClueNotebookTest] PASS " .. msg)
    else fail_ = fail_ + 1; print("[ClueNotebookTest] FAIL " .. msg) end
end

local function unlock(session, ids)
    for _, id in ipairs(ids) do session:SetFlag("clue_" .. id, true) end
end

local function selectAndSubmit(model, members)
    for _, id in ipairs(members) do
        local ok = model:ToggleSelection(id)
        check(ok, "选择端点 " .. id)
    end
    return model:Submit()
end

local function RunDataAndModelTests()
    check(#Data.entries == 67, "完整登记 67 条记录")
    local seen, soulCount, clueCount, lastChapter = {}, 0, 0, 0
    for i, entry in ipairs(Data.entries) do
        check(entry.storyOrder == i, "剧情序号连续 #" .. tostring(i))
        check(not seen[entry.id], "ID 唯一 " .. entry.id)
        seen[entry.id] = true
        check(Registry.clues[entry.id] ~= nil, "全局注册存在 " .. entry.id)
        check(entry.chapter >= lastChapter, "幕次不倒序 " .. entry.id)
        lastChapter = entry.chapter
        if entry.kind == "soul" then soulCount = soulCount + 1 else clueCount = clueCount + 1 end
    end
    check(clueCount == 55 and soulCount == 12, "55 条普通线索 + 12 段溯魂")
    for id, clueDef in pairs(Registry.clues) do
        if not clueDef.legacy_only then
            check(seen[id] == true, "注册表条目进入线索簿 " .. id)
        end
    end

    ---@type any
    local session = GameSession.New()
    local model = Model.New(session)
    local unlocked, total = model:GetUnlockedCounts()
    check(unlocked == 0 and total == 67, "新档全部记录锁定")
    local first = model:GetEntries("clue")[1]
    check(first.id == "notebook_words" and first.title == nil and first.summary == nil,
        "锁定条目不泄露标题与摘要")
    session:MarkTargetInvestigated("room_notebook")
    check(model:IsUnlocked("notebook_words"), "旧稿笔记本调查进度可解锁线索")

    model:SetChapter(2)
    local act2Clues, act2Soul = model:GetEntries("clue"), model:GetEntries("soul")
    check(#act2Clues == 17 and #act2Soul == 4, "第二幕筛选数量正确")
    check(act2Soul[1].id == "trace_smoking_building" and act2Soul[4].id == "trace_the_fall",
        "第二幕溯魂严格按四次施放顺序")

    local case2 = Data.caseById.ch02_reasoning_shield
    unlock(session, case2.required)
    model:SetCaseIndex(1)
    check(model:IsCaseAvailable(), "第二幕必要线索齐全后开放")
    model:ToggleSelection("anchor"); model:ToggleSelection("zhou_workorder")
    local wrong = model:Submit()
    check(not wrong.ok and model:GetProgress() == 0 and #model:GetSelectedIds() == 0,
        "错误组合不推进并清空端点")
    for i, step in ipairs(case2.steps) do
        local result = selectAndSubmit(model, step.members)
        check(result.ok and model:GetProgress() == i, "第二幕正确连线推进 " .. tostring(i) .. "/4")
    end
    check(model:IsComplete(), "第二幕推理完成写入状态")

    model:SetCaseIndex(3)
    ---@type any
    local case4 = Data.caseById.ch04_reasoning_informant
    check(not model:IsCaseAvailable(), "第四幕未收齐时保持锁定")
    unlock(session, case4.required)
    check(model:IsCaseAvailable(), "第四幕必要观察、图书馆与溯魂线索收齐后开放")
    for i, step in ipairs(case4.steps) do
        local result = selectAndSubmit(model, step.members)
        check(result.ok and model:GetProgress() == i, "第四幕正确连线推进 " .. tostring(i) .. "/4")
    end
    ---@type any
    local finalStep = case4.steps[4]
    check(finalStep ~= nil and #finalStep.members == 3 and model:IsComplete(), "终局保持三点关联")
    check(not session:GetFlag("clue_li_truth"), "整理推理不会提前发放剧情结论")

    local saved = session:ToSaveData()
    ---@type any
    local restored = GameSession.New()
    local ok = restored:RestoreFromSaveData(saved)
    local restoredModel = Model.New(restored)
    restoredModel:SetCaseIndex(3)
    check(ok and restoredModel:IsComplete(), "推理进度随存档恢复")
    check(rawget(StateStack.GAMEPLAY_STATES, "REASONING") == nil, "REASONING 不覆盖剧情当前状态")
end

function Start()
    RunDataAndModelTests()
    app_ = GameApp.New()
    app_:Start()
    app_:StartExplorationTest()
    local before = app_:GetSession().currentState
    app_:GetStates():PushState("REASONING", { source="test" })
    local top = app_:GetStates():GetActiveState()
    check(top and top.stateId == "REASONING" and top.isOverlay == true, "功能入口打开真实覆盖层")
    check(app_:GetSession().currentState == before, "打开页面不改写探索恢复点")
    phase_ = 1
end

function HandleUpdate(eventType, eventData)
    if phase_ == 1 then
        local safe = app_:GetUI():GetSafePanel()
        check(safe:FindById("reasoningBook") ~= nil, "双页笔记本已挂载")
        check(safe:FindById("reasoningSubmit") ~= nil, "底部关联线索按钮已挂载")
        local state = app_:GetStates():GetState("REASONING")
        -- 第一条是锁定笔记本记录；第二条解锁后第一次点击为单击、第二次为详情。
        app_:GetSession():SetFlag("clue_promotion_letter", true)
        state.view_:RefreshAll()
        state.view_:OnItemTap("clue", 2)
        state.view_:OnItemTap("clue", 2)
        check(state.view_:IsDetailOpen(), "同一线索双击打开独立详情页")
        check(state:OnKeyDown(KEY_ESCAPE) == true and not state.view_:IsDetailOpen(), "ESC 优先关闭详情页")
        check(state:OnKeyDown(KEY_ESCAPE) == true, "ESC 关闭线索簿")
        phase_ = 2
    elseif phase_ == 2 then
        local top = app_:GetStates():GetActiveState()
        check(top and top.stateId == "EXPLORATION", "关闭后返回原探索状态")
        print(string.format("[ClueNotebookTest] 结果：%d 项通过，%d 项失败", pass_, fail_))
        if engine then engine:Exit() end
        phase_ = 3
    end
end

function HandleKeyDown(eventType, eventData) end

function Stop()
    if app_ then app_:Stop(); app_ = nil end
end
