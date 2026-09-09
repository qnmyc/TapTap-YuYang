-- ============================================================================
-- OfficialStoryFlowTest：ch01 正式剧情三场景全链路 e2e（v0.19 剧情导入第二轮）
-- 运行：UrhoXRuntime Test/OfficialStoryFlowTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 链路：开场→出租屋（调查沙发/笔记本）→楼道→乘电梯→一楼邮箱区（调查邮箱→获线索）→
--   进主线 STORY（异象/教程/游魂）→黄符选择先选死亡→auto_reload 回检查点→
--   再选使用黄符（flag ch01_talisman_used）→车棚→夹层三铁盒→纸角→下梯→
--   五问 topic_menu（全部问完才解锁「结束提问」）→收束（匿名短信/回安全屋/
--   存档=SAVE_LOAD 覆盖层/打坐=SP 回满/张风霆短信）→睡着→衔接次日段。
-- 覆盖：多场景 set_scene 显隐（统一规格全名）、调查物品 first/repeat、待命节点
--   场景解析、enter_state terminal 切 STORY、死亡回退（auto_reload）、
--   topic_menu 自由顺序+完成门控、safehouse save/meditate、短信剧情旁白/document 覆盖层、
--   give_item 关键物品入背包。次日段全链路由 Test/Act1FlowTest 覆盖。
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")
local HudLayout = require("UI/HudLayout")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
local lastConsumed_ = nil
local autoWait_ = 0
-- topic_menu 门控验证状态（P10）
local topicFirstSeen_ = false
local topicAsked_ = 0

local function check(cond, msg)
    if cond then
        print("[FlowTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[FlowTest] FAIL " .. msg)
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

local function sceneView()
    local ingame = app_:GetStates():GetState("IN_GAME")
    return ingame and ingame:GetSceneView() or nil
end

---@param sceneId string
---@return boolean
local function explorationReady(sceneId)
    local st = app_:GetStates():GetState("EXPLORATION")
    local sv = sceneView()
    return active() == "EXPLORATION" and st ~= nil and st:CanUseWorldInteraction()
        and sv ~= nil and sv.currentScene_ == sceneId
end

---@param exitId string
---@return boolean
local function triggerSceneExit(exitId)
    local st = app_:GetStates():GetState("EXPLORATION")
    local sv = sceneView()
    if not (st and sv) then return false end
    for _, exit in ipairs(sv:GetExits()) do
        if exit.id == exitId then
            st:TriggerExit(exit)
            return true
        end
    end
    return false
end

---@param npcId string
---@return boolean
local function talkToNpc(npcId)
    local st = app_:GetStates():GetState("EXPLORATION")
    local sv = sceneView()
    if not (st and sv) then return false end
    for _, npc in ipairs(sv:GetNpcs()) do
        if npc.id == npcId then
            st:TalkNpc(npc)
            return true
        end
    end
    return false
end

--- 推进当前等待句（STORY/EXPLORATION 共用，帧冷却对齐）
---@param expectedFind string|nil
---@return boolean
local function tryAdvance(expectedFind)
    local sr = story()
    local line = sr:GetCurrentLine()
    if not line then
        return false
    end
    if line.text == lastConsumed_ then
        return false
    end
    if expectedFind and not line.text:find(expectedFind, 1, true) then
        return false
    end
    if frameCount_ % 2 ~= 0 then
        return false
    end
    local st = app_:GetStates():GetState(active())
    if st and st.OnDialogueClick then
        st:OnDialogueClick()
    end
    local lineAfter = sr:GetCurrentLine()
    if lineAfter and lineAfter.text == line.text then
        return false
    end
    lastConsumed_ = line.text
    return true
end

--- 真实鼠标点击屏幕坐标（与 ProbeTest 同机制）
local function clickScreen(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

--- 点击某剧情调查物品（世界坐标 → 屏幕坐标）。
--- v0.26：探索改为「靠近交互」——调查物需在交互半径内才可点。测试先把角色
--- 移动到物品附近（模拟玩家走过去），再按确定性相机公式点击其屏幕位置。
---@param itemId string
---@return boolean
local function clickStoryItem(itemId)
    local sv = sceneView()
    if not sv then
        return false
    end
    local it = nil
    for _, item in ipairs(sv.storyItems_) do
        if item.id == itemId then
            it = item
            break
        end
    end
    if not it then
        return false
    end
    -- 模拟玩家走到调查物附近（靠近交互门控）
    local ex = app_:GetStates():GetState("EXPLORATION")
    if ex and ex.controller_ then
        ex.controller_.x = it.x
        ex.controller_.y = it.y + 60
    end
    local safe = app_:GetUI():GetSafeRect()
    local view = HudLayout.ResolveRect(safe, HudLayout.SCENE_VIEW)
    local camX, camY = sv:GetCameraOffset(safe)
    local x = safe.x + view.x + (it.x - camX)
    local y = safe.y + view.y + (it.y - camY)
    clickScreen(x, y)
    return true
end

local function confirmOverlay()
    local st = app_:GetStates():GetState("STORY")
    if st then
        st:ConfirmCurrentOverlay()
    end
end

local function selectChoice(index)
    local st = app_:GetStates():GetState(active())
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
    if phase_ > 120 then
        return
    end

    -- P1：启动正式第一章 → 推进开场到探索
    if phase_ == 0 then
        local ok = app_:StartOfficialStory("ch01")
        check(ok, "P1 启动正式第一章")
        phase_ = 1
        return
    end
    if phase_ == 1 then
        if tryAdvance("两双手") then phase_ = 2 end
        return
    end
    if phase_ == 2 then
        if tryAdvance("积善之家") then phase_ = 3 end
        return
    end
    if phase_ == 3 then
        if tryAdvance("莲花般翻卷") then phase_ = 4 end
        return
    end
    if phase_ == 4 then
        if tryAdvance("猛然从梦中惊醒") then phase_ = 5 end
        return
    end
    if phase_ == 5 then
        if tryAdvance("记不清第几次") then phase_ = 6 end
        return
    end
    if phase_ == 6 then
        if tryAdvance("手机突然震动") then phase_ = 7 end
        return
    end
    if phase_ == 7 then
        if tryAdvance("我们一直在看着你") then
            check(true, "P1 匿名短信作为普通剧情旁白")
            phase_ = 8
        end
        return
    end
    if phase_ == 8 then
        local st = app_:GetStates():GetState("STORY")
        if st and st.overlayActive_ then
            confirmOverlay() -- 灵力教程模态
            phase_ = 9
        end
        return
    end
    if phase_ == 9 then
        if tryAdvance("太阳穴") then phase_ = 10 end
        return
    end
    if phase_ == 10 then
        if tryAdvance("先下楼看看") then phase_ = 11 end
        return
    end
    if phase_ == 11 then
        if active() == "EXPLORATION" then
            check(session():GetFlagValue("current_scene") == "ch01_rental_room",
                "P2 set_scene ch01_rental_room 生效")
            local sv = sceneView()
            check(sv and sv:GetStoryItemCount() == 3, "P2 出租屋 3 个调查物品可见")
            check(sv and sv.testProbeVisible_ == false, "P2 测试旧档案盒已隐藏")
            phase_ = 12
        end
        return
    end

    -- P3：点击沙发（首次）→ 2 句 → 自动回待命
    if phase_ == 12 then
        clickStoryItem("room_sofa")
        phase_ = 13
        return
    end
    if phase_ == 13 then
        local line = story():GetCurrentLine()
        if line and line.text:find("睡得腰疼", 1, true) then
            check(true, "P3 沙发首次调查文本")
            if tryAdvance(nil) then phase_ = 14 end
        end
        return
    end
    if phase_ == 14 then
        -- finished → 自动 BeginDialogue(ch01_room_idle) 出选项
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ then
            check(story():GetCurrentNodeId() == "ch01_room_idle",
                "P3 调查后自动回出租屋待命节点")
            phase_ = 15
        end
        return
    end

    -- P4：角色通过真实房门进入 STORY 楼道开场 → 探索楼道
    if phase_ == 15 then
        if triggerSceneExit("exit_to_corridor") then
            phase_ = 16
        end
        return
    end
    if phase_ == 16 then
        if tryAdvance("犬吠") then phase_ = 17 end
        return
    end
    if phase_ == 17 then
        if active() == "EXPLORATION"
            and session():GetFlagValue("current_scene") == "ch01_apartment_corridor" then
            local sv = sceneView()
            check(sv and sv:GetStoryItemCount() == 2, "P4 楼道 2 个剧情调查物可用（邻居的门 + 传单）")
            phase_ = 18
        end
        return
    end

    -- P5：乘电梯到一楼邮箱区，再点击邮箱 → 5 句 + 线索 → 回待命
    if phase_ == 18 then
        local sv = sceneView()
        if sv and sv.currentScene_ == "ch01_apartment_corridor" then
            local st = app_:GetStates():GetState("EXPLORATION")
            for _, exit in ipairs(sv:GetExits()) do
                if exit.id == "exit_to_mailbox_landing" then
                    st:TriggerExit(exit)
                    return
                end
            end
        elseif sv and sv.currentScene_ == "ch01_mailbox_landing" then
            clickStoryItem("corr_mailbox")
            phase_ = 19
        end
        return
    end
    if phase_ == 19 then
        if tryAdvance("锁早就坏了") then phase_ = 20 end
        return
    end
    if phase_ == 20 then
        if tryAdvance("塞着什么东西") then phase_ = 21 end
        return
    end
    if phase_ == 21 then
        if tryAdvance("鸿雁剪影") then phase_ = 22 end
        return
    end
    if phase_ == 22 then
        if tryAdvance("也是当天发的") then phase_ = 23 end
        return
    end
    if phase_ == 23 then
        if tryAdvance("后面模糊不清") then phase_ = 24 end
        return
    end
    if phase_ == 24 then
        if tryAdvance("看不清了") then phase_ = 25 end
        return
    end
    if phase_ == 25 then
        if tryAdvance("到底想干什么") then phase_ = 26 end
        return
    end
    if phase_ == 26 then
        -- 邮箱链末尾 give_clue 后自动 enter_state STORY 异象段（设计如此）
        if active() == "STORY" and session():GetFlagValue("clue_zhou_family") == true then
            check(true, "P5 获得主线线索 zhou_family（flag）")
            check(true, "P5 邮箱链自动进入 STORY 异象段")
            -- 读表数据增量：邮箱两封信物品化（give_item 非阻塞，早于 give_clue）
            local inv = app_:GetInventory()
            check(inv ~= nil and inv:HasItem("xingjiang_promotion_letter"),
                "P5 信一·行疆旅社擢升信入背包（读表增量）")
            check(inv ~= nil and inv:HasItem("anonymous_note_zhou"),
                "P5 信二·匿名纸条（周家父女）入背包（读表增量）")
            -- 决策6：擢升信「关键物品 + 线索」双轨（clue_promotion_letter flag）
            check(session():GetFlagValue("clue_promotion_letter") == true,
                "P5 决策6 擢升信线索 promotion_letter（双轨：物品+线索）")
            phase_ = 27
        end
        return
    end
    if phase_ == 27 then
        if tryAdvance("彻底熄灭") then phase_ = 28 end
        return
    end
    if phase_ == 28 then
        if tryAdvance("太黑了") then phase_ = 29 end
        return
    end
    if phase_ == 29 then
        local st = app_:GetStates():GetState("STORY")
        if st and st.overlayActive_ then
            check(story():GetWaitingFor() == "modal", "P6 阴阳眼教程模态")
            confirmOverlay()
            phase_ = 30
        end
        return
    end
    if phase_ == 30 then
        if tryAdvance("剥了皮的蛇") then phase_ = 31 end
        return
    end
    if phase_ == 31 then
        if tryAdvance("好恶心") then phase_ = 32 end
        return
    end
    if phase_ == 32 then
        if tryAdvance("车棚…………我") then phase_ = 33 end
        return
    end
    if phase_ == 33 then
        if tryAdvance("怎么过去") then phase_ = 34 end
        return
    end
    if phase_ == 34 then
        if tryAdvance("贴上他的喉咙") then phase_ = 35 end
        return
    end
    if phase_ == 35 then
        if tryAdvance("摆脱这恶心") then phase_ = 36 end
        return
    end

    -- P7：黄符选择先选「不使用」→ 死亡 → auto_reload 回检查点
    if phase_ == 36 then
        local sr = story()
        if sr:GetChoices() then
            check(#sr:GetChoices() == 2, "P7 黄符选择 2 个选项")
            autoWait_ = 0
            selectChoice(2) -- 不使用黄符 → 死亡
            phase_ = 37
        end
        return
    end
    if phase_ == 37 then
        if tryAdvance("勒住了") then phase_ = 38 end
        return
    end
    if phase_ == 38 then
        -- auto_reload：读 auto → STORY 恢复到选择点（等 choices）
        local sr = story()
        if active() == "STORY" and sr:GetChoices() then
            check(sr:GetCurrentNodeId() == "ch01_talisman_choice",
                "P7 死亡回退：恢复到黄符选择点（checkpoint 后安全完成位置）")
            check(#sr:GetChoices() == 2, "P7 回退后黄符选择重现")
            phase_ = 39
        elseif active() == "STORY" then
            -- 恢复后可能先显示当前句（checkpoint 非阻塞会直接到 choice；兜底推进）
            local st = app_:GetStates():GetState("STORY")
            if st and st.OnDialogueClick then
                st:OnDialogueClick()
            end
        end
        return
    end

    -- P8：这次选「使用黄符」→ 击杀 → 车棚场景
    if phase_ == 39 then
        selectChoice(1)
        phase_ = 40
        return
    end
    if phase_ == 40 then
        if tryAdvance("纸灰") then phase_ = 41 end
        return
    end
    if phase_ == 41 then
        if tryAdvance("最后变成了一个") then phase_ = 42 end
        return
    end
    if phase_ == 42 then
        if tryAdvance("不是邻居大爷") then phase_ = 43 end
        return
    end
    if phase_ == 43 then
        if tryAdvance("先离开这儿") then phase_ = 44 end
        return
    end
    if phase_ == 44 then
        if tryAdvance("青光消退") then phase_ = 45 end
        return
    end
    if phase_ == 45 then
        if tryAdvance("不存在的墙") then phase_ = 46 end
        return
    end
    if phase_ == 46 then
        if tryAdvance("哪儿都出不去") then phase_ = 47 end
        return
    end
    if phase_ == 47 then
        if tryAdvance("转头看向") then phase_ = 48 end
        return
    end
    if phase_ == 48 then
        if tryAdvance("专门冲我来") then phase_ = 49 end
        return
    end
    if phase_ == 49 then
        if tryAdvance("不再起伏的皮肤") then phase_ = 50 end
        return
    end
    if phase_ == 50 then
        if tryAdvance("对上了") then phase_ = 51 end
        return
    end
    if phase_ == 51 then
        if tryAdvance("别装看不见") then phase_ = 52 end
        return
    end
    if phase_ == 52 then
        if tryAdvance("挡在他面前") then phase_ = 53 end
        return
    end
    if phase_ == 53 then
        if tryAdvance("送你一程") then phase_ = 54 end
        return
    end
    if phase_ == 54 then
        if tryAdvance("我们的女儿") then phase_ = 55 end
        return
    end
    if phase_ == 55 then
        if tryAdvance("灵灵姐？") then phase_ = 56 end
        return
    end
    if phase_ == 56 then
        if tryAdvance("你到底是谁") then phase_ = 57 end
        return
    end
    if phase_ == 57 then
        if tryAdvance("心脏病走的") then phase_ = 58 end
        return
    end
    if phase_ == 58 then
        if tryAdvance("照顾愿安") then phase_ = 59 end
        return
    end
    if phase_ == 59 then
        if tryAdvance("养不活") then phase_ = 60 end
        return
    end
    if phase_ == 60 then
        if tryAdvance("给你写了信") then phase_ = 61 end
        return
    end
    if phase_ == 61 then
        if tryAdvance("算到这一步") then phase_ = 62 end
        return
    end
    if phase_ == 62 then
        if tryAdvance("威胁我") then phase_ = 63 end
        return
    end
    if phase_ == 63 then
        if tryAdvance("我给你跪下") then phase_ = 64 end
        return
    end
    if phase_ == 64 then
        if tryAdvance("瞒着我") then phase_ = 65 end
        return
    end
    -- promise_choice：选沉默
    if phase_ == 65 then
        local sr = story()
        if sr:GetChoices() then
            check(#sr:GetChoices() == 2, "P8 沉默/拒绝 2 选项")
            selectChoice(1)
            phase_ = 66
        end
        return
    end
    if phase_ == 66 then
        if tryAdvance("看懂了他的眼神") then phase_ = 67 end
        return
    end
    if phase_ == 67 then
        if tryAdvance("燃起光") then phase_ = 68 end
        return
    end
    if phase_ == 68 then
        if tryAdvance("那边梯子通向屋顶夹层") then phase_ = 103 end
        return
    end
    if phase_ == 103 then
        if explorationReady("ch01_abandoned_carport") then
            check(triggerSceneExit("ladder_up"), "P8 从废车棚进入夹层")
            phase_ = 69
        end
        return
    end
    if phase_ == 69 then
        if tryAdvance("爬上夹层") then
            phase_ = 70
        end
        return
    end
    if phase_ == 70 then
        if explorationReady("ch01_carport_loft") then
            check(clickStoryItem("loft_middle"), "P8 调查中间铁盒")
            phase_ = 71
        end
        return
    end
    if phase_ == 71 then
        if explorationReady("ch01_carport_loft") then
            check(clickStoryItem("loft_right"), "P8 调查右边铁盒")
            phase_ = 72
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 72 then
        if explorationReady("ch01_carport_loft") then
            check(clickStoryItem("loft_left"), "P8 调查左边正确铁盒")
            phase_ = 73
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 73 then
        if explorationReady("ch01_carport_loft") and session():GetFlag("ch01_loft_box_open") then
            check(clickStoryItem("shed_scrap"), "P9 调查夹层烧焦纸角")
            phase_ = 74
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 74 then
        if explorationReady("ch01_carport_loft") and session():GetFlag("ch01_loft_scrap_taken") then
            check(session():GetFlagValue("clue_burnt_letter") == true,
                "P9 获得线索 burnt_letter")
            local inv = app_:GetInventory()
            check(inv and inv:HasItem("burned_letter_fragment"),
                "P9 烧焦纸角入背包")
            check(triggerSceneExit("ladder_down"), "P9 取得纸角后下梯")
            phase_ = 75
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 75 then
        if explorationReady("ch01_abandoned_carport") and session():GetFlag("ch01_ladder_broken") then
            local sv = sceneView()
            check(sv and sv:GetStoryItemCount() == 7, "P8 车棚 7 个调查物品可见")
            check(session():GetFlagValue("ch01_talisman_used") == true,
                "P8 黄符 flag ch01_talisman_used（不入背包不扣 SP）")
            check(talkToNpc("npc_zhou_dawei"), "P10 与周大伟交谈进入五问")
            phase_ = 76
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 76 then
        if tryAdvance("点了点头") then phase_ = 82 end
        return
    end
    if phase_ == 82 then
        local sr = story()
        local choices = sr:GetChoices()
        if choices then
            if not topicFirstSeen_ then
                topicFirstSeen_ = true
                check(#choices == 6, "P10 topic_menu 6 选项（5 问题 + 结束提问）")
                ---@type any
                local fin = nil
                for _, c in ipairs(choices) do
                    if c.id == "finish_topics" then
                        fin = c
                    end
                end
                check(fin ~= nil and fin.enabled == false,
                    "P10 未问完时「结束提问」禁用（all 条件门控）")
            end
            -- 依序选第一个可见且可用的问题；全部问完后选「结束提问」
            local idx = nil
            for i, c in ipairs(choices) do
                if c.id ~= "finish_topics" and c.enabled ~= false then
                    idx = i
                    break
                end
            end
            if idx then
                selectChoice(idx)
                topicAsked_ = topicAsked_ + 1
            else
                for i, c in ipairs(choices) do
                    if c.id == "finish_topics" then
                        check(c.enabled ~= false, "P10 五问全部完成后「结束提问」解锁")
                        check(topicAsked_ == 5, "P10 共提问 5 次（实际 " .. topicAsked_ .. "）")
                        local allFlags = true
                        for q = 1, 5 do
                            if session():GetFlagValue("asked_q" .. q) ~= true then
                                allFlags = false
                            end
                        end
                        check(allFlags, "P10 asked_q1..q5 全部标记")
                        idx = i
                    end
                end
                if idx then
                    selectChoice(idx)
                    phase_ = 87
                end
            end
            return
        end
        -- 话题子剧情行：任意推进（不绑定具体问题文本，覆盖自由顺序）
        tryAdvance(nil)
        return
    end

    -- P11：收束（匿名短信旁白→回安全屋→存档/打坐→张风霆短信旁白→睡着→衔接次日段）
    if phase_ == 87 then
        if tryAdvance("没有号码显示") then phase_ = 88 end
        return
    end
    if phase_ == 88 then
        if tryAdvance("问完了吗") then
            check(true, "P11 收束匿名短信作为普通剧情旁白")
            phase_ = 89
        end
        return
    end
    if phase_ == 89 then
        if tryAdvance("没有消失过") then phase_ = 90 end
        return
    end
    if phase_ == 90 then
        if tryAdvance("抵住门把手") then phase_ = 91 end
        return
    end
    if phase_ == 91 then
        local st = app_:GetStates():GetState("STORY")
        if st and st.overlayActive_ then
            confirmOverlay() -- 安全屋解锁教程模态
            check(session():GetFlagValue("current_scene") == "ch01_safehouse",
                "P11 回家 → current_scene=ch01_safehouse（安全屋模式）")
            phase_ = 92
        end
        return
    end
    -- 安全屋四选一：先「存档」→ SAVE_LOAD 覆盖层 → 关闭回菜单 → 再「打坐」
    if phase_ == 92 then
        local sr = story()
        if sr:GetChoices() then
            check(#sr:GetChoices() == 4, "P11 安全屋 4 个行动选项")
            local safe = app_:GetUI():GetSafePanel()
            local panel = safe and safe:FindById("safehousePanel")
            check(panel ~= nil and panel.props.width == 720 and panel.props.height == 500,
                "P11 安全屋使用小于游戏画面的剧情专用面板")
            selectChoice(3) -- 存档 → PushState SAVE_LOAD(mode=SAVE)
            phase_ = 93
        end
        return
    end
    if phase_ == 93 then
        if active() == "SAVE_LOAD" then
            check(true, "P11 安全屋·存档 → 打开现有 SAVE_LOAD(SAVE) 界面")
            local st = app_:GetStates():GetState("SAVE_LOAD")
            if st and st.view_ then
                st.view_:OnBack() -- 关闭 → PopState 回剧情
            end
            phase_ = 94
        end
        return
    end
    if phase_ == 94 then
        -- PopState 后回到 STORY，安全屋菜单重现（存档不消耗夜间行动）
        local sr = story()
        if active() == "STORY" and sr:GetChoices() then
            check(#sr:GetChoices() == 4, "P11 关闭存档界面后回到安全屋菜单")
            session():SetSp(20) -- 先压低 SP 验证打坐回满
            selectChoice(1) -- 打坐恢复
            phase_ = 95
        end
        return
    end
    if phase_ == 95 then
        if session().sp == session().maxSp then
            check(true, "P11 打坐恢复：SP 回满（instant_full 配置）")
            phase_ = 96
        end
        return
    end
    if phase_ == 96 then
        if tryAdvance("惨淡的月光") then phase_ = 97 end
        return
    end
    if phase_ == 97 then
        if tryAdvance("那四个字") then phase_ = 98 end
        return
    end
    if phase_ == 98 then
        if tryAdvance("别来烦我了") then phase_ = 99 end
        return
    end
    if phase_ == 99 then
        if tryAdvance("在吗，我想找时间跟你聊聊") then
            check(true, "P11 张风霆短信作为普通剧情旁白")
            phase_ = 100
        end
        return
    end
    if phase_ == 100 then
        if tryAdvance("眼睛都没眨一下") then phase_ = 101 end
        return
    end
    if phase_ == 101 then
        if tryAdvance("给我留了什么") then phase_ = 104 end
        return
    end
    -- P12：睡着 → 跨文件衔接次日段（不回主菜单；次日全链路由 Act1FlowTest 覆盖）
    if phase_ == 104 then
        if tryAdvance("睡着了。没有梦") then phase_ = 105 end
        return
    end
    if phase_ == 105 then
        if active() == "STORY"
            and session():GetFlagValue("current_scene") == "ch01_rental_room_next_day" then
            check(true, "P12 第一幕衔接次日段（scene=ch01_rental_room_next_day）")
            phase_ = 102
        end
        return
    end

    if phase_ == 102 then
        print(string.format("[FlowTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 121
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[FlowTest] 启动 ch01 三场景全链路测试")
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
