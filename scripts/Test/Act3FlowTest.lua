-- ============================================================================
-- Act3FlowTest：第三幕「试探与监视记录」全链路 e2e（v0.23 第三幕完整导入）
-- 运行：UrhoXRuntime Test/Act3FlowTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 链路：验证第二幕→第三幕接线（ch02_night_to_ch03 → ch03_safehouse_enter）
--   → 从 ch03_safehouse_enter 启动 STORY → 安全屋审讯选择（选打坐恢复→SP 回满）
--   → 残片记忆四画面 → 三条审讯线索（定魂/测试标记/远程驱策）
--   → 周愿安试探 → 早知被监视线索 → 出门引跟踪者（跨文件 goto 小巷段）
--   → 巷战 battle_stub + 结算选择（胜利并继续）→ 低阶残片入背包
--   → 巷口街角戴帽男子 → U 盘 give_item + 拉拢线索
--   → 跨文件 goto 返回段 → 周愿安坦白线索 → U 盘四份 document 覆盖层 + 四线索
--   → 深夜打坐 + 匿名短信剧情旁白 → 主线任务线索 + 第三幕完成 flag
--   → end→EXPLORATION 停在 ch03_night_idle（第四幕入口预留）。
-- 覆盖：跨文件 goto（ch03 三 TXT 串联）、跨章节 enter_state 接线、safehouse
--   meditate、battle_stub/auto_reload 占位结算、document 覆盖层、
--   give_item/give_clue、章节完成收束语义（不回主菜单）。
-- ============================================================================

local GameApp = require("GameApp")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
local docCount_ = 0

local function check(cond, msg)
    if cond then
        print("[Act3Test] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[Act3Test] FAIL " .. msg)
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

--- 线性段逐句推进（受 2 帧冷却约束）；到达含 substr 的句子返回 true。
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

    -- C0：验证第二幕→第三幕接线（ch02_night opt_start_ch03 → enter_state STORY ch03_safehouse_enter）
    if phase_ == 0 then
        local sr = story()
        local toCh03 = sr.GetNode and sr:GetNode("ch02_night_to_ch03")
        local wired = false
        if toCh03 and toCh03.cmds then
            for _, c in ipairs(toCh03.cmds) do
                if c.type == "enter_state" and c.state == "STORY"
                    and c.node == "ch03_safehouse_enter" then
                    wired = true
                    break
                end
            end
        end
        check(wired, "C0 第二幕待命 opt_start_ch03 接线 ch03_safehouse_enter")
        phase_ = 1
        return
    end

    -- C1：从第三幕开场入口启动
    if phase_ == 1 then
        app_:StartStoryTest("ch03_safehouse_enter")
        app_:AddItem("sealed_wall_climber_fragment", 1)
        check(active() == "STORY", "C1 从 ch03_safehouse_enter 进入 STORY")
        phase_ = 2
        return
    end

    -- C2：安全屋 set_scene + 残片提示 toast → 审讯选择（2 选项）
    if phase_ == 2 then
        local choices = story():GetChoices()
        if choices and #choices == 2 then
            check(session():GetFlagValue("current_scene") == "ch03_safehouse",
                "C2 set_scene ch03_safehouse 生效")
            check(true, "C2 审讯残片选择出现（审讯/打坐）")
            session():SetSp(10)
            local st = app_:GetStates():GetState("STORY")
            local safehouse = st and st.safehouse_
            check(safehouse and safehouse:IsVisible(),
                "C2 第三幕审讯使用安全屋专用面板")
            check(safehouse and safehouse:IsChoiceEnabled(1, choices[1]) == false,
                "C2 灵力低于 15 时直接审讯不可选")
            phase_ = 3
        else
            stepOne()
        end
        return
    end

    -- C3：选打坐恢复（option 2）→ safehouse meditate SP 回满
    if phase_ == 3 then
        storyChoice(2)
        phase_ = 4
        return
    end
    if phase_ == 4 then
        local s = session()
        if s.sp == s.maxSp then
            check(true, "C3 打坐恢复 SP 回满（" .. tostring(s.sp) .. "）")
            phase_ = 5
        else
            stepOne()
        end
        return
    end

    -- C5：残片记忆四画面 → 三条审讯线索
    if phase_ == 5 then
        local f = session()
        if f:GetFlagValue("clue_bjo_dinghun") == true
            and f:GetFlagValue("clue_bjo_test_mark") == true
            and f:GetFlagValue("clue_bjo_remote") == true then
            check(true, "C5 审讯三线索（定魂/测试标记/远程驱策）")
            check(f.sp == f.maxSp - 15, "C5 审讯按规格扣除 15 点灵力")
            check(not app_:GetInventory():HasItem("sealed_wall_climber_fragment"),
                "C5 审讯后封存残片消散")
            check(f:GetFlagValue("ch03_fragment_interrogated") == true,
                "C5 记录残片已审讯")
            phase_ = 6
        else
            stepOne()
        end
        return
    end

    -- C6：周愿安试探 → 早知被监视线索
    if phase_ == 6 then
        if session():GetFlagValue("clue_yuanan_surveillance") == true then
            check(true, "C6 试探 → 线索 yuanan_surveillance")
            phase_ = 7
        else
            stepOne()
        end
        return
    end

    -- C7：新版老医生巷战 → 观察/溯魂文字 → 推理占位 → 结算选择
    if phase_ == 7 then
        if storyOverlayKind() == "modal" then
            confirmStoryOverlay()
            return
        end
        local choices = story():GetChoices()
        if choices and #choices == 2 then
            check(session():GetFlagValue("current_scene") == "ch03_residential_alley",
                "C7 set_scene ch03_residential_alley 生效（跨文件 goto）")
            check(session():GetFlagValue("battle_ch03_alley_fight") ~= nil,
                "C7 巷战占位 battle_stub 执行（flag）")
            check(session():GetFlagValue("battle_ch03_doctor_reasoning") ~= nil,
                "C7 老医生推理接口仍为 battle_stub")
            check(session():GetFlagValue("clue_doctor_white_coat") == true
                and session():GetFlagValue("clue_doctor_stethoscope") == true
                and session():GetFlagValue("clue_doctor_avoids_vitals") == true
                and session():GetFlagValue("clue_doctor_muttering_patient") == true,
                "C7 新版老医生四条观察线索写入剧情")
            check(session():GetFlagValue("clue_doctor_clinic_light") == true
                and session():GetFlagValue("clue_doctor_midnight_knock") == true
                and session():GetFlagValue("clue_doctor_bloodless_wound") == true
                and session():GetFlagValue("clue_doctor_last_stitch") == true,
                "C7 新版老医生四条溯魂线索写入剧情")
            check(session():GetFlagValue("clue_doctor_truth") == true,
                "C7 新版老医生推理结论写入剧情")
            phase_ = 8
        else
            stepOne()
        end
        return
    end

    -- C8：结算选择「胜利并继续」→ 老医生超度/灭杀选择
    if phase_ == 8 then
        storyChoice(1)
        phase_ = 9
        return
    end
    if phase_ == 9 then
        local choices = story():GetChoices()
        if choices and #choices == 2 then
            check(true, "C9 新版老医生超度/灭杀选择出现")
            storyChoice(1) -- 超度路线
            phase_ = 10
        else
            stepOne()
        end
        return
    end

    -- C10：巷口街角 → 戴帽男子交付 U 盘 + 拉拢线索
    if phase_ == 10 then
        local inv = app_:GetInventory()
        if inv and inv:HasItem("bjo_usb")
            and session():GetFlagValue("clue_hat_recruit") == true then
            check(inv:HasItem("old_stethoscope"),
                "C10 超度路线获得陈旧的听诊器")
            check(session():GetFlagValue("current_scene") == "ch03_street_corner",
                "C10 set_scene ch03_street_corner 生效")
            check(true, "C10 U 盘入背包 + 拉拢线索")
            phase_ = 11
        else
            stepOne()
        end
        return
    end

    -- C11：跨文件 goto 返回段 → 周愿安坦白线索
    if phase_ == 11 then
        if session():GetFlagValue("clue_yuanan_confess") == true then
            check(session():GetFlagValue("current_scene") == "ch03_safehouse_return",
                "C11 set_scene ch03_safehouse_return 生效")
            check(true, "C11 坦白线索 clue_yuanan_confess")
            phase_ = 12
        else
            stepOne()
        end
        return
    end

    -- C12：读取 U 盘四份文件（document 覆盖层 ×4）
    if phase_ == 12 then
        local kind = storyOverlayKind()
        if kind == "document" then
            docCount_ = docCount_ + 1
            confirmStoryOverlay()
            if docCount_ >= 4 then
                check(true, "C12 U 盘四份 document 覆盖层")
                phase_ = 13
            end
        else
            stepOne()
        end
        return
    end

    -- C13：四份文件对应四线索
    if phase_ == 13 then
        local f = session()
        if f:GetFlagValue("clue_lib_borrow") == true
            and f:GetFlagValue("clue_dayan_ticket") == true
            and f:GetFlagValue("clue_last_trace") == true
            and f:GetFlagValue("clue_fuwen_analysis") == true then
            check(true, "C13 U 盘四线索（借阅/门票/最后行踪/符纹分析）")
            phase_ = 14
        else
            stepOne()
        end
        return
    end

    -- C14：赵叶同意去大雁山对话 → 深夜匿名短信剧情旁白
    if phase_ == 14 then
        local line = story():GetCurrentLine()
        if line and line.text:find("大雁山有我们的人", 1, true) then
            check(true, "C14 深夜匿名短信作为普通剧情旁白")
            stepOne()
            phase_ = 15
        else
            stepOne()
        end
        return
    end

    -- C15：主线任务线索 + 第三幕完成 flag
    if phase_ == 15 then
        if session():GetFlagValue("clue_dayan_quest") == true
            and session():GetFlagValue("ch03_act3_complete") == true then
            check(true, "C15 主线任务 dayan_quest + 第三幕完成 flag")
            phase_ = 16
        else
            stepOne()
        end
        return
    end

    -- C16：end→EXPLORATION 停在深夜待命（不回主菜单）
    if phase_ == 16 then
        if active() == "EXPLORATION" then
            local st = app_:GetStates():GetState("EXPLORATION")
            if st and st.awaitingChoice_ then
                check(story():GetCurrentNodeId() == "ch03_night_idle",
                    "C16 停在安全屋深夜待命 ch03_night_idle（第四幕入口预留）")
                phase_ = 17
            else
                stepOne()
            end
        else
            stepOne()
        end
        return
    end

    if phase_ == 17 then
        print(string.format("[Act3Test] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 401
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[Act3Test] 启动第三幕全链路测试")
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
