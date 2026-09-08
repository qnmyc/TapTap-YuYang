-- ============================================================================
-- Act2FlowTest：第二幕「市一中异常事件」全链路 e2e（v0.22 第二幕完整导入）
-- 运行：UrhoXRuntime Test/Act2FlowTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 链路：从次日待命进入第二幕（ch01_nextday opt_go_school → ch02_ride_enter）
--   → 车载对话 + 周愿安档案 document 覆盖层 + 主线线索更新·宝聚永与周愿安
--   → 校门/教务处陈蓉起疑 → 感应阴气 → set_scene 校园 + end→EXPLORATION
--   → 校园待命（ch02_campus_idle）→ 调查物（旧通知栏/报废扫帚锚点石刻）
--   → 校园待命 opt_to_wh → 旧仓库（set_scene wh）→ 旧仓库待命
--   → opt_back_window → 战斗确认 modal → 正式文字战斗（技能/溯魂/推理/超度）
--   → 封存爬壁鬼残片（物品）+ 护身符线索 → 周愿安对话 → 老孙支线（名片+最后行踪）
--   → 走出校门 → set_scene 安全屋当晚 → 第二幕完成 banner + checkpoint
--   → end→EXPLORATION 停在 ch02_night_idle（第三幕入口预留）。
-- 覆盖：跨章节 enter_state、三种文本类型、document/modal 覆盖层、give_clue/unlock_lore/
--   give_item/battle 正式指令、EXPLORATION 调查物 first/repeat、待命节点解析、
--   章节完成收束语义（与第一幕一致，不回主菜单）。
-- ============================================================================

local GameApp = require("GameApp")
local StoryRegistry = require("Data/StoryRegistry")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
local spBeforeAnchor_ = 100 -- 锚点调查前 SP（决策5 sp_cost=10 扣减断言基线）

local function check(cond, msg)
    if cond then
        print("[Act2Test] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[Act2Test] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function story()
    return app_:GetStory()
end

local function session()
    return app_:GetSession()
end

local function activeState()
    return app_:GetStates():GetState(active())
end

--- 线性段逐句推进（每帧一句，受 2 帧冷却约束）；到达含 substr 的句子返回 true。
---@param substr string
---@return boolean
local function drainTo(substr)
    local sr = story()
    local line = sr:GetCurrentLine()
    if not line then
        return false
    end
    if line.text:find(substr, 1, true) then
        return true
    end
    if frameCount_ % 2 == 0 then
        local st = activeState()
        if st and st.OnDialogueClick then
            st:OnDialogueClick()
        end
    end
    return false
end

--- 推进一句（不校验内容）；用于消耗过渡句。
local function stepOne()
    if frameCount_ % 2 == 0 then
        local st = activeState()
        if st and st.OnDialogueClick then
            st:OnDialogueClick()
        end
    end
end

--- STORY 覆盖层确认（document/modal）
local function confirmStoryOverlay()
    local st = app_:GetStates():GetState("STORY")
    if st then
        st:ConfirmCurrentOverlay()
    end
end

---@return string|nil
local function storyOverlayKind()
    local st = app_:GetStates():GetState("STORY")
    if st and st.overlayActive_ then
        return story():GetWaitingFor()
    end
    return nil
end

--- EXPLORATION 内嵌对话：触发调查物节点
local function exploreInvestigate(nodeId)
    local st = app_:GetStates():GetState("EXPLORATION")
    if st and st.BeginDialogue then
        st:BeginDialogue(nodeId)
    end
end

--- EXPLORATION 内嵌对话：选择选项
local function exploreChoice(index)
    local st = app_:GetStates():GetState("EXPLORATION")
    if st and st.OnChoiceSelected then
        st:OnChoiceSelected(index)
    end
end

--- STORY 全屏：选择选项
local function storyChoice(index)
    local st = app_:GetStates():GetState("STORY")
    if st and st.OnChoiceSelected then
        st:OnChoiceSelected(index)
    end
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frameCount_ = frameCount_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    if phase_ > 400 then
        return
    end

    -- B0：验证第一幕→第二幕接线（ch01_nextday opt_go_school → enter_state STORY ch02_ride_enter）
    if phase_ == 0 then
        local sr = story()
        local goNode = sr.GetNode and sr:GetNode("ch01_nextday_go_school")
        local wired = false
        if goNode and goNode.cmds then
            for _, c in ipairs(goNode.cmds) do
                if c.type == "enter_state" and c.state == "STORY" and c.node == "ch02_ride_enter" then
                    wired = true
                    break
                end
            end
        end
        check(wired, "B0 第一幕待命 opt_go_school 接线 ch02_ride_enter")
        phase_ = 1
        return
    end

    -- B1：从第二幕开场入口启动（测试第二幕本体）
    if phase_ == 1 then
        app_:StartStoryTest("ch02_ride_enter")
        check(active() == "STORY", "B1 从 ch02_ride_enter 进入 STORY")
        phase_ = 2
        return
    end

    -- B2：车载对话线性段 → 周愿安档案 document 覆盖层
    if phase_ == 2 then
        if drainTo("周愿安。十七岁") then
            phase_ = 3
        end
        return
    end
    if phase_ == 3 then
        stepOne() -- 推进到 document 指令
        phase_ = 4
        return
    end
    if phase_ == 4 then
        local kind = storyOverlayKind()
        if kind == "document" then
            check(true, "B4 周愿安学生档案 document 覆盖层")
            confirmStoryOverlay()
            phase_ = 5
        end
        return
    end

    -- B5：继续车载 → 主线线索更新·宝聚永与周愿安（give_clue update）
    if phase_ == 5 then
        if session():GetFlagValue("clue_baojuyong_zhou") == true then
            check(true, "B5 主线线索 clue_baojuyong_zhou（flag）")
            phase_ = 6
        else
            stepOne()
        end
        return
    end

    -- B6：到达校门/教务处 → 感应阴气 → set_scene 校园 → tutorial → end EXPLORATION
    if phase_ == 6 then
        if drainTo("教务处主任 陈蓉") then
            phase_ = 7
        else
            stepOne()
        end
        return
    end
    if phase_ == 7 then
        -- 陈蓉起疑对话线性推进到「我去趟洗手间」
        if drainTo("我去趟洗手间") then
            phase_ = 8
        else
            stepOne()
        end
        return
    end
    if phase_ == 8 then
        -- set_scene 校园 + tutorial 自由探索说明（modal 覆盖层）
        local kind = storyOverlayKind()
        if kind == "modal" then
            check(session():GetFlagValue("current_scene") == "ch02_school_campus",
                "B8 set_scene ch02_school_campus 生效")
            confirmStoryOverlay()
            phase_ = 9
        else
            stepOne()
        end
        return
    end
    if phase_ == 9 then
        -- end → EXPLORATION，停在校园待命
        if active() == "EXPLORATION" then
            local st = app_:GetStates():GetState("EXPLORATION")
            if st and st.awaitingChoice_ then
                check(story():GetCurrentNodeId() == "ch02_campus_idle",
                    "B9 校园待命节点 ch02_campus_idle")
                local choices = story():GetChoices()
                check(choices ~= nil and #choices == 2,
                    "B9 校园待命 2 选项（实际 " .. tostring(choices and #choices) .. "）")
                phase_ = 10
            end
        end
        return
    end

    -- B10：调查物·旧通知栏（first）→ 线索 zhou_school → 回待命
    if phase_ == 10 then
        exploreInvestigate("ch02_sch_notice_first")
        phase_ = 11
        return
    end
    if phase_ == 11 then
        if session():GetFlagValue("clue_zhou_school") == true then
            check(true, "B11 调查旧通知栏 → 线索 zhou_school")
            phase_ = 12
        else
            stepOne()
        end
        return
    end
    if phase_ == 12 then
        -- 调查子剧情 end → 回校园待命
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ and story():GetCurrentNodeId() == "ch02_campus_idle" then
            check(true, "B12 调查后回校园待命")
            phase_ = 13
        else
            stepOne()
        end
        return
    end

    -- B13：调查物·报废扫帚（first）→ 世界观 chisha + 锚点线索 + 石刻物品
    if phase_ == 13 then
        spBeforeAnchor_ = session().sp -- 决策5：记录锚点 give_item(sp_cost=10) 前 SP
        exploreInvestigate("ch02_sch_broom_first")
        phase_ = 14
        return
    end
    if phase_ == 14 then
        if session():GetFlagValue("clue_anchor") == true
            and session():GetFlagValue("lore_chisha") == true then
            check(true, "B14 报废扫帚 → 世界观 chisha + 锚点线索")
            phase_ = 15
        else
            stepOne()
        end
        return
    end
    if phase_ == 15 then
        -- 继续推进到调查结束回待命（give_item 在锚点线索之后）
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ and story():GetCurrentNodeId() == "ch02_campus_idle" then
            local inv = app_:GetInventory()
            local has = inv ~= nil and inv:HasItem("anchor_stone_carving")
            check(has == true, "B15 魇祟锚点石刻入背包")
            -- 决策5：取走锚点消耗灵力10（sp_cost=10）→ SP 精确扣减
            check(session().sp == spBeforeAnchor_ - 10,
                string.format("B15 决策5 锚点 sp_cost=10 扣减（%d→%d）",
                    spBeforeAnchor_, session().sp))
            phase_ = 150
        else
            stepOne()
        end
        return
    end

    -- B15x（读表增量抽样）：调查电动车 → 周大伟工单物品化；调查藤蔓 → 老孙字条物品化
    if phase_ == 150 then
        exploreInvestigate("ch02_sch_bike_first")
        phase_ = 151
        return
    end
    if phase_ == 151 then
        if session():GetFlagValue("clue_zhou_workorder") == true then
            check(true, "B15x 电动车 → 线索 zhou_workorder")
            phase_ = 152
        else
            stepOne()
        end
        return
    end
    if phase_ == 152 then
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ and story():GetCurrentNodeId() == "ch02_campus_idle" then
            local inv = app_:GetInventory()
            check(inv ~= nil and inv:HasItem("zhou_dawei_workorder"),
                "B15x 周大伟的工单入背包（读表增量）")
            phase_ = 153
        else
            stepOne()
        end
        return
    end
    if phase_ == 153 then
        exploreInvestigate("ch02_sch_vine_first")
        phase_ = 154
        return
    end
    if phase_ == 154 then
        if session():GetFlagValue("clue_sun_note") == true then
            check(true, "B15x 藤蔓 → 线索 sun_note")
            phase_ = 155
        else
            stepOne()
        end
        return
    end
    if phase_ == 155 then
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ and story():GetCurrentNodeId() == "ch02_campus_idle" then
            local inv = app_:GetInventory()
            check(inv ~= nil and inv:HasItem("old_sun_note"),
                "B15x 老孙的字条入背包（读表增量；与名片不同物品）")
            phase_ = 16
        else
            stepOne()
        end
        return
    end

    -- B16：校园待命 opt_to_wh（option 1）→ enter_state STORY → 旧仓库
    if phase_ == 16 then
        exploreChoice(1)
        phase_ = 17
        return
    end
    if phase_ == 17 then
        if active() == "STORY" then
            check(true, "B17 校园 opt_to_wh → 切入 STORY（旧仓库）")
            phase_ = 18
        end
        return
    end
    if phase_ == 18 then
        -- 旧仓库 set_scene + end → EXPLORATION 待命
        if active() == "EXPLORATION" then
            local st = app_:GetStates():GetState("EXPLORATION")
            if st and st.awaitingChoice_ then
                check(session():GetFlagValue("current_scene") == "ch02_old_warehouse",
                    "B18 set_scene ch02_old_warehouse 生效")
                check(story():GetCurrentNodeId() == "ch02_wh_idle",
                    "B18 旧仓库待命节点 ch02_wh_idle")
                phase_ = 19
            else
                stepOne()
            end
        else
            stepOne()
        end
        return
    end

    -- B19：旧仓库待命 opt_back_window（option 1）→ enter_state STORY → 战斗确认 modal
    if phase_ == 19 then
        exploreChoice(1)
        phase_ = 20
        return
    end
    if phase_ == 20 then
        if active() == "STORY" then
            phase_ = 21
        end
        return
    end
    if phase_ == 21 then
        local kind = storyOverlayKind()
        if kind == "modal" then
            check(true, "B21 战斗确认 tutorial modal 覆盖层")
            confirmStoryOverlay()
            phase_ = 22
        else
            stepOne()
        end
        return
    end
    if phase_ == 22 then
        -- 战斗确认 choice（STORY 全屏）：opt_battle_go = option 1
        local choices = story():GetChoices()
        if choices and #choices >= 2 then
            storyChoice(1)
            phase_ = 23
        end
        return
    end
    if phase_ == 23 then
        -- checkpoint + 战斗场景旁白 → battle 正式阻塞入口
        if active() == "BATTLE" then
            check(true, "B23 正式战斗状态 BATTLE 已进入")
            phase_ = 24
        else
            stepOne()
        end
        return
    end
    if phase_ == 24 then
        -- 自动驱动一条合法的超度路线：防御→封灵→压血→四次溯魂推理→超度。
        local battleState = app_:GetStates():GetState("BATTLE")
        local model = battleState and battleState:GetModel()
        if not model then return end
        local bs = model:GetState()
        if bs.result == "win" then
            check(bs.resolution == "chaodu", "B24 战斗超度路线胜利")
            check(bs.shield_progress == 100, "B24 怨气盾四次推理达到100%")
            battleState:OnContinue()
            phase_ = 25
        elseif bs.phase == "resolution" then
            battleState:OnResolution("chaodu")
        elseif bs.phase == "reasoning" then
            local options = model:GetReasoningOptions()
            for _, option in ipairs(options) do
                if option.correct then
                    battleState:OnReasoning(option.id)
                    break
                end
            end
        elseif bs.phase == "player" then
            if bs.tutorial_stage == 1 then
                battleState:OnUseSkill("skill_yinhunzhen")
            elseif not bs.shield_active and not bs.clues.obs_muttering_child then
                battleState:OnUseSkill("skill_fulingfu")
            elseif not bs.shield_active then
                battleState:OnUseSkill("skill_normal_attack")
            else
                battleState:OnUseSkill("skill_suhun")
            end
        end
        return
    end
    if phase_ == 25 then
        -- 胜利结算旁白 → give_item 残片 + set_flag ch02_battle_won
        if session():GetFlagValue("ch02_battle_won") == true then
            check(true, "B25 战斗胜利 flag ch02_battle_won")
            phase_ = 26
        else
            stepOne()
        end
        return
    end

    -- B26：战后周愿安对话 → 护身符线索 → 走出仓库 → 老孙支线选择
    if phase_ == 26 then
        if session():GetFlagValue("clue_yuanan_talisman") == true then
            check(true, "B26 护身符线索 clue_yuanan_talisman")
            phase_ = 27
        else
            stepOne()
        end
        return
    end
    if phase_ == 27 then
        -- 走到老孙支线选择（STORY choice：opt_go_sun=1 / opt_skip_sun=2）
        local choices = story():GetChoices()
        if choices and #choices >= 2 then
            check(true, "B27 老孙支线选择出现")
            storyChoice(1) -- 去传达室找老孙
            phase_ = 28
        else
            stepOne()
        end
        return
    end
    if phase_ == 28 then
        -- 老孙对话 → 最后行踪线索 + 名片
        if session():GetFlagValue("clue_zhou_last_whereabouts") == true then
            check(true, "B28 老孙支线 → 线索 zhou_last_whereabouts")
            phase_ = 29
        else
            stepOne()
        end
        return
    end

    -- B29：走出校门 → 返回安全屋当晚 → 第二幕完成
    if phase_ == 29 then
        if drainTo("雨下了一路") then
            phase_ = 30
        else
            stepOne()
        end
        return
    end
    if phase_ == 30 then
        -- set_scene 安全屋当晚 + 完成 flag + checkpoint + banner（非阻塞）→ end EXPLORATION
        if session():GetFlagValue("ch02_act2_complete") == true then
            check(true, "B30 第二幕完成 flag ch02_act2_complete")
            phase_ = 31
        else
            stepOne()
        end
        return
    end
    if phase_ == 31 then
        if active() == "EXPLORATION" then
            local st = app_:GetStates():GetState("EXPLORATION")
            if st and st.awaitingChoice_ then
                check(session():GetFlagValue("current_scene") == "ch02_safehouse_night",
                    "B31 set_scene ch02_safehouse_night 生效")
                check(story():GetCurrentNodeId() == "ch02_night_idle",
                    "B31 停在安全屋当晚待命 ch02_night_idle（不回主菜单）")
                phase_ = 32
            else
                stepOne()
            end
        else
            stepOne()
        end
        return
    end

    -- B32：读表数据增量终局校验（名片与字条严格区分 / 执念 / 空白黄符 flag）
    if phase_ == 32 then
        local inv = app_:GetInventory()
        check(inv ~= nil and inv:HasItem("old_sun_card"),
            "B32 老孙的名片在背包（与字条 old_sun_note 严格区分，未合并）")
        check(inv ~= nil and inv:HasItem("old_sun_note"),
            "B32 老孙的字条在背包（与名片不同物品）")
        check(inv ~= nil and inv:HasItem("enslaved_obsession"),
            "B32 一缕被奴役的执念入背包（读表增量）")
        check(session():GetFlagValue("ch02_blank_talisman_given") == true,
            "B32 空白黄符 flag（不入背包，遵守黄符规则）")
        check(inv ~= nil and not inv:HasItem("blank_yellow_talisman"),
            "B32 空白黄符确未入背包")
        -- 正式战斗已接入：8 条观察/溯魂记录必须获得，并向旧式线索列表开放。
        check(StoryRegistry.IsClueVisible("obs_broken_nails") == true
            and StoryRegistry.IsClueVisible("trace_the_fall") == true,
            "B32 战斗观察/溯魂线索已向线索 UI 开放")
        check(StoryRegistry.IsClueVisible("anchor") == true
            and StoryRegistry.IsClueVisible("zhou_workorder") == true,
            "B32 决策3 普通线索可见（IsClueVisible=true）")
        local battleGranted = 0
        for _, id in ipairs({ "obs_broken_nails", "obs_always_climbing",
            "obs_not_aiming_vitals", "obs_muttering_child", "trace_smoking_building",
            "trace_climbing_woman", "trace_heart_rending_cry", "trace_the_fall" }) do
            local def = StoryRegistry.clues[id]
            if def and def.source == "battle" and session():GetFlag("clue_" .. id) then
                battleGranted = battleGranted + 1
            end
        end
        check(battleGranted == 8, "B32 战斗线索共 8 条，均已通过统一接口获得")
        phase_ = 33
        return
    end

    if phase_ == 33 then
        print(string.format("[Act2Test] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 401
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[Act2Test] 启动第二幕全链路测试")
    phase_ = 0
end

---@param eventType string
---@param eventData table
function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
