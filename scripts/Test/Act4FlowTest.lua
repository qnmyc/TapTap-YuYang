-- ============================================================================
-- Act4FlowTest：第四幕「图书馆与知情人」全链路 e2e（v0.24 第四幕完整导入）
-- 运行：UrhoXRuntime Test/Act4FlowTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 链路：验证第三幕→第四幕接线（ch03_night_to_ch04 → ch04_morning_enter）
--   → 从 ch04_morning_enter 启动 STORY → 张风霆来访 → 借阅记录 document 覆盖层
--   + give_item 打印件 → 图书馆 set_scene + tutorial modal → end→EXPLORATION
--   → 阅览室待命（ch04_lib_idle）→ 离开门控（未集齐被弹回）→ 5 调查物线索 A-E
--   → 门控放行 enter_state STORY → 小花园坦白（两线索）→ 归途小巷 tutorial +
--   set_yinyang on + 知情人身份线索 → battle_stub×2（战斗+推理占位）+ 真相线索
--   → 结算选择（胜利并继续）→ 溯魂记忆线索 → 超度/灭杀选择（超度路线）
--   → 临终遗言线索 + mercy flag → 战后第三块石头对话 → set_yinyang off
--   → 跨文件 goto 整理线索段 → 深夜收束（dayan_stronghold + ch04_act4_complete）
--   → end→EXPLORATION 停在 ch04_night_idle（第五幕入口预留）。
-- 覆盖：跨章节 enter_state、document/modal 覆盖层、condition 链门控（线索 A-E）、
--   EXPLORATION 调查物 first、give_clue/give_item/battle_stub/checkpoint、
--   set_yinyang on/off、分支两路选择（超度/灭杀，本测走超度）+ condition 汇合、
--   章节完成收束语义（不回主菜单）。
-- ============================================================================

local GameApp = require("GameApp")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0

local function check(cond, msg)
    if cond then
        print("[Act4Test] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[Act4Test] FAIL " .. msg)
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

--- 推进一句（不校验内容）；用于消耗过渡句/非阻塞指令。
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

--- STORY 全屏：选择选项
local function storyChoice(index)
    local st = app_:GetStates():GetState("STORY")
    if st and st.OnChoiceSelected then
        st:OnChoiceSelected(index)
    end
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

--- EXPLORATION 待命中（awaitingChoice_ + 指定待命节点）
---@param idleNode string
---@return boolean
local function atExploreIdle(idleNode)
    local st = app_:GetStates():GetState("EXPLORATION")
    return st ~= nil and st.awaitingChoice_ == true
        and story():GetCurrentNodeId() == idleNode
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

    -- D0：验证第三幕→第四幕接线（ch03_night opt_start_ch04 → enter_state STORY ch04_morning_enter）
    if phase_ == 0 then
        local sr = story()
        local toCh04 = sr.GetNode and sr:GetNode("ch03_night_to_ch04")
        local wired = false
        if toCh04 and toCh04.cmds then
            for _, c in ipairs(toCh04.cmds) do
                if c.type == "enter_state" and c.state == "STORY"
                    and c.node == "ch04_morning_enter" then
                    wired = true
                    break
                end
            end
        end
        check(wired, "D0 第三幕待命 opt_start_ch04 接线 ch04_morning_enter")
        phase_ = 1
        return
    end

    -- D1：从第四幕开场入口启动
    if phase_ == 1 then
        app_:StartStoryTest("ch04_morning_enter")
        check(active() == "STORY", "D1 从 ch04_morning_enter 进入 STORY")
        phase_ = 2
        return
    end

    -- D2：借阅记录 document 覆盖层（张风霆交付打印件）
    if phase_ == 2 then
        local kind = storyOverlayKind()
        if kind == "document" then
            check(session():GetFlagValue("current_scene") == "ch04_safehouse_morning",
                "D2 set_scene ch04_safehouse_morning 生效")
            check(true, "D2 借阅记录 document 覆盖层")
            confirmStoryOverlay()
            phase_ = 3
        else
            stepOne()
        end
        return
    end

    -- D3：借阅记录打印件入背包
    if phase_ == 3 then
        local inv = app_:GetInventory()
        if inv and inv:HasItem("borrow_record_paper") then
            check(true, "D3 灵灵借阅记录（纸质）入背包")
            phase_ = 4
        else
            stepOne()
        end
        return
    end

    -- D4：图书馆自由探索说明 tutorial modal → 确认后 set_scene 阅览室
    if phase_ == 4 then
        local kind = storyOverlayKind()
        if kind == "modal" then
            check(true, "D4 自由探索说明 tutorial modal 覆盖层")
            confirmStoryOverlay()
            phase_ = 5
        else
            stepOne()
        end
        return
    end

    -- D5：end→EXPLORATION 停在阅览室待命
    if phase_ == 5 then
        if active() == "EXPLORATION" then
            if atExploreIdle("ch04_lib_idle") then
                check(session():GetFlagValue("current_scene") == "ch04_library_archive_room",
                    "D5 set_scene ch04_library_archive_room 生效")
                check(true, "D5 停在阅览室待命 ch04_lib_idle")
                phase_ = 6
            else
                stepOne()
            end
        else
            stepOne()
        end
        return
    end

    -- D6：离开门控（未集齐线索 → locked 提示弹回待命）
    if phase_ == 6 then
        exploreChoice(1)
        phase_ = 7
        return
    end
    if phase_ == 7 then
        if atExploreIdle("ch04_lib_idle") then
            check(session():GetFlagValue("clue_ch04_clue_a") == nil,
                "D6 门控放行前无线索（condition 链未通过 → 弹回待命）")
            phase_ = 8
        else
            stepOne()
        end
        return
    end

    -- D7：调查物·借阅登记册（first）→ 线索A
    if phase_ == 8 then
        exploreInvestigate("ch04_lib_register_first")
        phase_ = 9
        return
    end
    if phase_ == 9 then
        if session():GetFlagValue("clue_ch04_clue_a") == true then
            check(true, "D7 借阅登记册 → 线索A ch04_clue_a")
            phase_ = 10
        else
            stepOne()
        end
        return
    end
    if phase_ == 10 then
        if atExploreIdle("ch04_lib_idle") then
            phase_ = 11
        else
            stepOne()
        end
        return
    end

    -- D8：调查物·旧报纸合订本 → 线索B
    if phase_ == 11 then
        exploreInvestigate("ch04_lib_newspaper_first")
        phase_ = 12
        return
    end
    if phase_ == 12 then
        if session():GetFlagValue("clue_ch04_clue_b") == true then
            check(true, "D8 旧报纸合订本 → 线索B ch04_clue_b")
            phase_ = 13
        else
            stepOne()
        end
        return
    end
    if phase_ == 13 then
        if atExploreIdle("ch04_lib_idle") then
            phase_ = 14
        else
            stepOne()
        end
        return
    end

    -- D9：调查物·失踪人口档案 → 线索C
    if phase_ == 14 then
        exploreInvestigate("ch04_lib_archive_first")
        phase_ = 15
        return
    end
    if phase_ == 15 then
        if session():GetFlagValue("clue_ch04_clue_c") == true then
            check(true, "D9 失踪人口档案 → 线索C ch04_clue_c")
            phase_ = 16
        else
            stepOne()
        end
        return
    end
    if phase_ == 16 then
        if atExploreIdle("ch04_lib_idle") then
            phase_ = 17
        else
            stepOne()
        end
        return
    end

    -- D10：调查物·储物柜 → 线索D
    if phase_ == 17 then
        exploreInvestigate("ch04_lib_locker_first")
        phase_ = 18
        return
    end
    if phase_ == 18 then
        if session():GetFlagValue("clue_ch04_clue_d") == true then
            check(true, "D10 储物柜 → 线索D ch04_clue_d")
            phase_ = 19
        else
            stepOne()
        end
        return
    end
    if phase_ == 19 then
        if atExploreIdle("ch04_lib_idle") then
            phase_ = 20
        else
            stepOne()
        end
        return
    end

    -- D11：调查物·灵灵的座位 → 线索E
    if phase_ == 20 then
        exploreInvestigate("ch04_lib_seat_first")
        phase_ = 21
        return
    end
    if phase_ == 21 then
        if session():GetFlagValue("clue_ch04_clue_e") == true then
            check(true, "D11 灵灵的座位 → 线索E ch04_clue_e")
            phase_ = 22
        else
            stepOne()
        end
        return
    end
    if phase_ == 22 then
        if atExploreIdle("ch04_lib_idle") then
            phase_ = 23
        else
            stepOne()
        end
        return
    end

    -- D12：门控放行 → 「出去说」→ enter_state STORY（跨文件小花园段）
    if phase_ == 23 then
        exploreChoice(1)
        phase_ = 24
        return
    end
    if phase_ == 24 then
        if active() == "STORY" then
            check(true, "D12 线索集齐门控放行 → enter_state STORY 小花园段")
            phase_ = 25
        else
            stepOne()
        end
        return
    end

    -- D13：小花园坦白 → 灵灵的怀疑线索
    if phase_ == 25 then
        if session():GetFlagValue("clue_lingling_doubt") == true then
            check(session():GetFlagValue("current_scene") == "ch04_library_garden",
                "D13 set_scene ch04_library_garden 生效")
            check(true, "D13 坦白 → 线索 lingling_doubt")
            phase_ = 26
        else
            stepOne()
        end
        return
    end

    -- D14：张风霆质问/赵叶回避 → 大雁山坦白线索 + 归途小巷 set_scene
    if phase_ == 26 then
        if session():GetFlagValue("clue_zhang_confess") == true then
            check(true, "D14 坦白线索 zhang_confess")
            phase_ = 27
        else
            stepOne()
        end
        return
    end

    -- D15：归途小巷阴阳眼提示 tutorial modal
    if phase_ == 27 then
        local kind = storyOverlayKind()
        if kind == "modal" then
            check(session():GetFlagValue("current_scene") == "ch04_return_alley",
                "D15 set_scene ch04_return_alley 生效")
            check(true, "D15 阴阳眼提示 tutorial modal")
            confirmStoryOverlay()
            phase_ = 28
        else
            stepOne()
        end
        return
    end

    -- D16：set_yinyang on → 知情人身份线索
    if phase_ == 28 then
        if session():GetFlagValue("clue_informed_identity") == true then
            check(session():GetFlagValue("yinyang_active") == true,
                "D16 剧情强制开启阴阳眼（yinyang_active）")
            check(true, "D16 知情人身份线索 informed_identity")
            phase_ = 29
        else
            stepOne()
        end
        return
    end

    -- D17：新版李建国战 + 观察/溯魂文字 + 推理占位 → 结算选择
    if phase_ == 29 then
        if storyOverlayKind() == "modal" then
            confirmStoryOverlay()
            return
        end
        local choices = story():GetChoices()
        if choices and #choices == 2 then
            check(session():GetFlagValue("battle_ch04_informed_fight") ~= nil,
                "D17 知情人战占位 battle_stub（flag）")
            check(session():GetFlagValue("battle_ch04_reasoning_shield") ~= nil,
                "D17 怨气盾推理占位 battle_stub（flag）")
            check(session():GetFlagValue("clue_li_truth") == true,
                "D17 推理连线4结论 → 线索 li_truth")
            check(session():GetFlagValue("clue_li_obs_old_coat") == true
                and session():GetFlagValue("clue_li_obs_clenched_hand") == true
                and session():GetFlagValue("clue_li_obs_camera_recorder") == true
                and session():GetFlagValue("clue_li_obs_muttering_not_enough") == true,
                "D17 新版李建国四条观察线索写入剧情")
            check(session():GetFlagValue("clue_li_trace_hospital_bench") == true
                and session():GetFlagValue("clue_li_trace_lingling_commission") == true
                and session():GetFlagValue("clue_li_trace_hat_deal") == true
                and session():GetFlagValue("clue_li_trace_mountain_trap") == true,
                "D17 新版李建国四条溯魂线索写入剧情")
            phase_ = 30
        else
            stepOne()
        end
        return
    end

    -- D18：结算选择「胜利并继续」→ 最后交流 → 超度/灭杀选择
    if phase_ == 30 then
        storyChoice(1)
        phase_ = 31
        return
    end
    if phase_ == 31 then
        local choices = story():GetChoices()
        if choices and #choices == 2 then
            check(session():GetFlagValue("ch04_li_memories_complete") == true,
                "D18 新版李建国溯魂记忆展示完成")
            check(true, "D18 超度/灭杀选择出现")
            phase_ = 32
        else
            stepOne()
        end
        return
    end

    -- D19：超度路线（option 1）→ 临终遗言线索 + mercy flag
    if phase_ == 32 then
        storyChoice(1)
        phase_ = 33
        return
    end
    if phase_ == 33 then
        if session():GetFlagValue("clue_informed_dying") == true
            and session():GetFlagValue("ch04_informed_mercy") == true then
            check(true, "D19 超度 → 临终遗言线索 + ch04_informed_mercy flag")
            phase_ = 34
        else
            stepOne()
        end
        return
    end

    -- D20：战后第三块石头对话（mercy 分支）→ set_yinyang off → 跨文件 goto 整理线索段
    if phase_ == 34 then
        if session():GetFlagValue("current_scene") == "ch04_safehouse_evening" then
            check(session():GetFlagValue("yinyang_active") == false,
                "D20 战斗结束关闭剧情阴阳眼（yinyang_active=false）")
            check(true, "D20 跨文件 goto → 安全屋整理线索段（set_scene evening）")
            phase_ = 35
        else
            stepOne()
        end
        return
    end

    -- D21：深夜收束 → 主线任务线索 + 第四幕完成 flag
    if phase_ == 35 then
        if session():GetFlagValue("clue_dayan_stronghold") == true
            and session():GetFlagValue("ch04_act4_complete") == true then
            check(true, "D21 主线任务 dayan_stronghold + 第四幕完成 flag")
            phase_ = 36
        else
            stepOne()
        end
        return
    end

    -- D22：end→EXPLORATION 停在深夜待命（不回主菜单）
    if phase_ == 36 then
        if active() == "EXPLORATION" then
            if atExploreIdle("ch04_night_idle") then
                check(true, "D22 停在安全屋深夜待命 ch04_night_idle（第五幕入口预留）")
                phase_ = 37
            else
                stepOne()
            end
        else
            stepOne()
        end
        return
    end

    if phase_ == 37 then
        print(string.format("[Act4Test] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 401
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[Act4Test] 启动第四幕全链路测试")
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
