-- ============================================================================
-- Act1InputTest：第一幕「真实输入链路」验收测试（v0.21 真实端验收项）
-- 运行：UrhoXRuntime Test/Act1InputTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 与 OfficialStoryFlowTest / Act1FlowTest 的分工：那两个测试的选项/调查走直接调用
--   （确定性相位机）；本测试验证第一幕关键交互点在「真实指针输入」下可用：
--   R1  主菜单书脊「新游戏」真实点击 → 正式第一幕 STORY 开场（v0.21.1 新接线）
--   R2  出租屋调查物品（沙发）真实点击 → 回待命出选项
--   R3  出租屋真实走入房门 → 楼道（去向选项不再传送）
--   R4  楼道乘电梯→一楼邮箱区调查（邮箱）真实点击 → 线索 → 自动进 STORY 异象段
--   R5  黄符选择真实点击「使用黄符」
--   R6  车棚走入梯子→夹层依次调查铁盒→烧焦纸角→下梯，验证空间路线
--   R7  车棚周大伟 NPC 真实点击 → 五问 topic_menu
--   R8  五问门控：未问完真实点击「结束提问」无效；逐问真实点击；全问完生效
--   R9  安全屋「存档」真实点击 → SAVE_LOAD → 槽位真实点击 → 确认层确定真实点击
--       → 返回按钮真实点击 → 退出确认确定真实点击 → 回安全屋菜单 + 槽 1 已写
--   R10 安全屋「打坐」真实点击 → SP 回满 → 收束衔接次日段
-- 说明：对话逐句推进仍走直接调用（headless 合成点击对话盒会双重推进，属已知
--   差异，见 CLAUDE.md 避雷；真实点击对话推进由 ClickTest2 覆盖）。
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
local lastConsumed_ = nil
local topicAsked_ = 0
local seqIdx_ = 1
---@type string|nil
local gateBeforeNode_ = nil

-- 黄符胜利→周大伟承诺前 的顺序台词（真实点击后的长链逐句推进）
local WIN_SEQ = {
    "最后变成了一个", "不是邻居大爷", "先离开这儿", "青光消退",
    "不存在的墙", "哪儿都出不去", "转头看向", "专门冲我来",
    "不再起伏的皮肤", "对上了", "别装看不见", "挡在他面前",
    "送你一程", "我们的女儿", "灵灵姐？", "你到底是谁",
    "心脏病走了", "照顾愿安", "养不活", "给你写了信",
    "算到这一步", "威胁我", "我给你跪下", "瞒着我",
}

local function check(cond, msg)
    if cond then
        print("[Act1Input] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[Act1Input] FAIL " .. msg)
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

--- 真实鼠标点击（屏幕坐标）
local function clickScreen(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

--- 对话逐句推进（直接调用，headless 确定性）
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

local function confirmOverlay()
    local st = app_:GetStates():GetState("STORY")
    if st then
        st:ConfirmCurrentOverlay()
    end
end

local function choices()
    return story():GetChoices()
end

--- 第 i 个选项的中心屏幕坐标（真实点击用；v0.26 中轴滑动选择器版）。
--- GetItemRect 返回 safe-local 矩形 → 加安全画面偏移 → ×UI.GetScale() 转屏幕坐标。
---@param i integer
---@return number|nil, number|nil
local function choiceCenter(i)
    local host = app_:GetStates():GetState(active())
    local dlg = host and host.dialogue_
    local sel = dlg and dlg.GetSelector and dlg:GetSelector() or nil
    local r = sel and sel:GetItemRect(i)
    if not r then
        return nil, nil
    end
    local safe = app_:GetUI():GetSafeRect()
    local scale = UI.GetScale()
    return (safe.x + r.x + r.w * 0.5) * scale, (safe.y + r.y + r.h * 0.5) * scale
end

--- 真实点击第 i 个选项（中轴吸附语义：先滑到该项成为中心，再点中心项确认）
---@param i integer
---@return boolean
local function clickChoice(i)
    local host = app_:GetStates():GetState(active())
    local dlg = host and host.dialogue_
    local sel = dlg and dlg.GetSelector and dlg:GetSelector() or nil
    if sel and sel:GetSelectedIndex() ~= i then
        sel:SetSelectedIndex(i)
    end
    local x, y = choiceCenter(i)
    if not x then
        return false
    end
    clickScreen(x, y)
    return true
end

---@param id string
---@return boolean
local function clickChoiceById(id)
    local cs = choices() or {}
    for i, c in ipairs(cs) do
        if c.id == id then
            return clickChoice(i)
        end
    end
    return false
end

--- 点击剧情调查物品（世界坐标 → 屏幕坐标，真实鼠标）。
--- v0.26：探索改为「靠近交互」+ 阴阳眼门控。测试先把角色移动到物品附近
--- （模拟玩家走过去），若是阴阳眼专属调查物（reveal/only）则确保阴阳眼开启
--- （模拟玩家开阴阳眼），再按确定性相机公式点击其屏幕位置。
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
    -- 阴阳眼专属调查物（reveal/only）：确保阴阳眼开启（模拟玩家开阴阳眼）
    local Registry = require("Data/StoryRegistry")
    if Registry.RequiresYinYangToInvestigate(itemId) then
        local yy = app_:GetYinYang()
        if yy and not yy:IsActive() then
            yy:TryEnable("TEST")
        end
    end
    local safe = app_:GetUI():GetSafeRect()
    local camX, camY = sv:GetCameraOffset(safe)
    clickScreen(safe.x + (it.x - camX), safe.y + (it.y - camY))
    return true
end

---@param sceneId string|nil
---@return boolean
local function explorationReady(sceneId)
    local st = app_:GetStates():GetState("EXPLORATION")
    local sv = sceneView()
    return active() == "EXPLORATION" and st ~= nil and st:CanUseWorldInteraction()
        and (sceneId == nil or (sv and sv.currentScene_ == sceneId))
end

--- 模拟角色走到自动出口并继续朝配置方向移动。
---@param exitId string
---@param moveX number
---@param moveY number
---@return boolean
local function walkThroughAutoExit(exitId, moveX, moveY)
    local sv = sceneView()
    local exState = app_:GetStates():GetState("EXPLORATION")
    if not (sv and exState and exState.controller_) then return false end
    for _, exit in ipairs(sv:GetExits()) do
        if exit.id == exitId then
            exState.controller_:SetSpawn(exit.x, exit.y)
            exState.controller_:SetJoystickVector(moveX, moveY)
            exState:OnUpdate(0.016)
            exState.controller_:ClearInput()
            return true
        end
    end
    return false
end

--- 靠近并真实点击场景 NPC。
---@param npcId string
---@return boolean
local function clickNpc(npcId)
    local sv = sceneView()
    local exState = app_:GetStates():GetState("EXPLORATION")
    if not (sv and exState and exState.controller_) then return false end
    for _, npc in ipairs(sv:GetNpcs()) do
        if npc.id == npcId then
            exState.controller_:SetSpawn(npc.x, npc.y + 40)
            local safe = app_:GetUI():GetSafeRect()
            local camX, camY = sv:GetCameraOffset(safe)
            clickScreen(safe.x + (npc.x - camX), safe.y + (npc.y - camY))
            return true
        end
    end
    return false
end

--- 指定状态内某 widget 的真实点击（CollectClickable 手动命中链路；
--- 主菜单书脊 / 存读档确认层热区共用）
---@param stateId string
---@param widgetId string
---@return boolean
local function clickStateWidget(stateId, widgetId)
    local state = app_:GetStates():GetState(stateId)
    if not state then
        return false
    end
    UI.Layout() -- headless 无渲染帧：显式布局后 GetAbsoluteLayout 才有值
    state:CollectClickable()
    local zones = state.clickZones_ or {}
    for i = #zones, 1, -1 do
        local z = zones[i]
        local id = z.widget and z.widget.props and z.widget.props.id
        if id == widgetId then
            local l = z.widget:GetAbsoluteLayout()
            if l and l.w > 0 then
                local scale = UI.GetScale()
                clickScreen((l.x + l.w * 0.5) * scale, (l.y + l.h * 0.5) * scale)
                return true
            end
        end
    end
    return false
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frameCount_ = frameCount_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    if phase_ > 200 then
        return
    end

    -- R1：主菜单 → 真实点击「新游戏」→ 正式第一幕开场
    if phase_ == 0 then
        if active() == "MAIN_MENU" then
            check(clickStateWidget("MAIN_MENU", "startMenuNewGame"),
                "R1 主菜单新游戏书脊真实点击")
            phase_ = 1
        end
        return
    end
    if phase_ == 1 then
        if active() == "STORY" and story():GetCurrentLine() then
            check(true, "R1 新游戏进入正式第一幕 STORY 开场")
            phase_ = 2
        end
        return
    end
    if phase_ == 2 then
        -- 开场链逐句推进（不绑定中间文本），到短信提示句后进入短信旁白
        local line = story():GetCurrentLine()
        if line and line.text:find("手机突然震动", 1, true) then
            if tryAdvance("手机突然震动") then phase_ = 4 end
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 3 then
        phase_ = 4
        return
    end
    if phase_ == 4 then
        if tryAdvance("我们一直在看着你") then
            phase_ = 5
        end
        return
    end
    if phase_ == 5 then
        local st = app_:GetStates():GetState("STORY")
        if st and st.overlayActive_ then
            confirmOverlay() -- 灵力教程
            phase_ = 6
        end
        return
    end
    if phase_ == 6 then
        local line = story():GetCurrentLine()
        if line and line.text:find("先下楼看看", 1, true) then
            if tryAdvance("先下楼看看") then phase_ = 7 end
        else
            tryAdvance(nil)
        end
        return
    end

    -- R2：出租屋待命 → 沙发真实点击 → 回待命
    if phase_ == 7 then
        if active() == "EXPLORATION" then
            check(clickStoryItem("room_sofa"), "R2 出租屋沙发调查物真实点击")
            phase_ = 8
        end
        return
    end
    if phase_ == 8 then
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ then
            check(true, "R2 调查后回出租屋待命（选项出现）")
            phase_ = 9
        else
            tryAdvance(nil)
        end
        return
    end

    -- R3：待命选项保持同屏，角色真实走入房门 → 楼道
    if phase_ == 9 then
        if explorationReady("ch01_rental_room") then
            check(walkThroughAutoExit("exit_to_corridor", 0, -1),
                "R3 角色走入出租屋房门")
            phase_ = 10
        end
        return
    end
    if phase_ == 10 then
        if tryAdvance("犬吠") then phase_ = 11 end
        return
    end

    -- R4：楼道乘电梯后，邮箱真实点击 → 7 句 → 线索 → STORY 异象
    if phase_ == 11 then
        if active() == "EXPLORATION" then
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
                check(clickStoryItem("corr_mailbox"), "R4 一楼邮箱调查物真实点击")
                phase_ = 12
            end
        end
        return
    end
    if phase_ == 12 then
        if active() == "STORY" and session():GetFlagValue("clue_zhou_family") == true then
            check(true, "R4 邮箱线索获得并自动进入 STORY 异象段")
            phase_ = 13
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 13 then
        if tryAdvance("彻底熄灭") then phase_ = 14 end
        return
    end
    if phase_ == 14 then
        local st = app_:GetStates():GetState("STORY")
        if st and st.overlayActive_ then
            confirmOverlay() -- 阴阳眼教程
            phase_ = 15
        else
            tryAdvance(nil) -- 异象台词逐句推进到教程模态
        end
        return
    end
    if phase_ == 15 then
        local line = story():GetCurrentLine()
        if line and line.text:find("摆脱这恶心", 1, true) then
            if tryAdvance("摆脱这恶心") then phase_ = 16 end
        else
            tryAdvance(nil)
        end
        return
    end

    -- R5：黄符选择真实点击「使用黄符」
    if phase_ == 16 then
        if choices() then
            check(clickChoiceById("opt_use_talisman"), "R5 黄符选择真实点击使用黄符")
            phase_ = 17
        end
        return
    end
    if phase_ == 17 then
        if tryAdvance("纸灰") then phase_ = 18 end
        return
    end
    -- 黄符胜利长链 → 承诺选择（真实点击沉默）
    if phase_ == 18 then
        if seqIdx_ <= #WIN_SEQ then
            if tryAdvance(WIN_SEQ[seqIdx_]) then
                seqIdx_ = seqIdx_ + 1
            end
            return
        end
        if choices() then
            clickChoice(1) -- 沉默
            phase_ = 19
        end
        return
    end
    if phase_ == 19 then
        if tryAdvance("看懂了他的眼神") then phase_ = 20 end
        return
    end
    if phase_ == 20 then
        if tryAdvance("燃起光") then phase_ = 21 end
        return
    end
    if phase_ == 21 then
        if tryAdvance("那边梯子通向屋顶夹层") then phase_ = 22 end
        return
    end
    if phase_ == 22 then
        if explorationReady("ch01_abandoned_carport") then
            check(sceneView().currentScene_ == "ch01_abandoned_carport",
                "R6 初次交谈后落在废车棚探索")
            check(walkThroughAutoExit("ladder_up", 0, -1),
                "R6 走入梯子自动入口")
            phase_ = 23
        end
        return
    end
    if phase_ == 23 then
        if tryAdvance("爬上夹层") then
            phase_ = 24
        end
        return
    end
    if phase_ == 24 then
        if explorationReady("ch01_carport_loft") then
            check(clickStoryItem("loft_middle"), "R6 夹层中间铁盒真实点击")
            phase_ = 25
        end
        return
    end
    if phase_ == 25 then
        if explorationReady("ch01_carport_loft") then
            check(clickStoryItem("loft_right"), "R6 夹层右边铁盒真实点击")
            phase_ = 26
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 26 then
        if explorationReady("ch01_carport_loft") then
            check(clickStoryItem("loft_left"), "R6 夹层左边正确铁盒真实点击")
            phase_ = 27
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 27 then
        if explorationReady("ch01_carport_loft") and session():GetFlag("ch01_loft_box_open") then
            check(clickStoryItem("shed_scrap"), "R6 夹层烧焦纸角真实点击")
            phase_ = 28
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 28 then
        if explorationReady("ch01_carport_loft") and session():GetFlag("ch01_loft_scrap_taken") then
            check(session():GetFlagValue("clue_burnt_letter") == true, "R6 纸角线索 flag")
            local inv = app_:GetInventory()
            check(inv and inv:HasItem("burned_letter_fragment"), "R6 纸角入背包")
            check(walkThroughAutoExit("ladder_down", 0, 1),
                "R6 取得纸角后走入下梯入口")
            phase_ = 29
        else
            tryAdvance(nil)
        end
        return
    end

    if phase_ == 29 then
        if explorationReady("ch01_abandoned_carport") and session():GetFlag("ch01_ladder_broken") then
            check(sceneView().currentScene_ == "ch01_abandoned_carport",
                "R6 下梯后返回废车棚且梯子断裂")
            check(clickNpc("npc_zhou_dawei"), "R7 周大伟 NPC 真实点击")
            phase_ = 30
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 30 then
        if tryAdvance("点了点头") then phase_ = 31 end
        return
    end

    -- R8：五问门控（真实点击）
    if phase_ == 31 then
        if choices() then
            gateBeforeNode_ = story():GetCurrentNodeId()
            clickChoiceById("finish_topics") -- 未问完：应无效
            phase_ = 32
        end
        return
    end
    if phase_ == 32 then
        check(story():GetCurrentNodeId() == gateBeforeNode_,
            "R8 未问完时真实点击「结束提问」无效（all 门控生效）")
        phase_ = 33
        return
    end
    if phase_ == 33 then
        local cs = choices()
        if cs then
            local idx = nil
            for i, c in ipairs(cs) do
                if c.id ~= "finish_topics" and c.enabled ~= false then
                    idx = i
                    break
                end
            end
            if idx then
                clickChoice(idx)
                topicAsked_ = topicAsked_ + 1
            else
                check(clickChoiceById("finish_topics"),
                    "R8 五问全完后真实点击「结束提问」")
                check(topicAsked_ == 5,
                    "R8 共真实提问 5 次（实际 " .. topicAsked_ .. "）")
                phase_ = 34
            end
            return
        end
        tryAdvance(nil)
        return
    end

    -- 收束推进到安全屋菜单
    if phase_ == 34 then
        if tryAdvance("没有号码显示") then phase_ = 35 end
        return
    end
    if phase_ == 35 then
        if tryAdvance("问完了吗") then
            phase_ = 36
        end
        return
    end
    if phase_ == 36 then
        local line = story():GetCurrentLine()
        if line and line.text:find("抵住门把手", 1, true) then
            if tryAdvance("抵住门把手") then phase_ = 37 end
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 37 then
        local st = app_:GetStates():GetState("STORY")
        if st and st.overlayActive_ then
            confirmOverlay() -- 安全屋解锁教程
            phase_ = 38
        end
        return
    end

    -- R9：安全屋「存档」真实点击 → SAVE_LOAD 全真实点击链
    if phase_ == 38 then
        if choices() then
            check(clickChoiceById("opt_save"), "R9 安全屋存档选项真实点击")
            phase_ = 39
        end
        return
    end
    if phase_ == 39 then
        if active() == "SAVE_LOAD" then
            check(true, "R9 SAVE_LOAD(SAVE) 覆盖层打开")
            UI.Layout() -- headless 显式布局，供 ScrollListView 视口矩形解析
            phase_ = 40
        end
        return
    end
    if phase_ == 40 then
        local st = app_:GetStates():GetState("SAVE_LOAD")
        local view = st and st.view_
        -- 覆盖层挂载后布局需多帧/多次 Layout 才就绪：重试直到视口矩形有效
        UI.Layout()
        local rect = view and view.list_ and view.list_:GetViewportRect()
        if rect and rect.w > 0 and rect.h > 0 then
            -- 4×4 网格：水平中心可能落在列间隙（HitTestCell 拒绝），
            -- 与 SaveSlotTest 同法点第一列左侧区域（槽 1）。
            local scale = UI.GetScale()
            clickScreen((rect.x + 60) * scale, (rect.y + 40) * scale)
            phase_ = 41
        else
            slotRectWait_ = (slotRectWait_ or 0) + 1
            if slotRectWait_ > 30 then
                check(false, "R9 存读档列表视口矩形始终未就绪")
                view:OnBack() -- 兜底退出，避免卡死
                phase_ = 44
            end
        end
        return
    end
    if phase_ == 41 then
        local st = app_:GetStates():GetState("SAVE_LOAD")
        local view = st and st.view_
        if view and view:IsSlotConfirmVisible() then
            check(true, "R9 槽位真实点击弹出确认层")
            check(clickStateWidget("SAVE_LOAD", "saveLoadSlotConfirmOk"),
                "R9 确认层确定热区真实点击")
            phase_ = 42
        end
        return
    end
    if phase_ == 42 then
        -- 存档成功弹窗 autoClose 1.2s；等它消失后再点返回
        local st = app_:GetStates():GetState("SAVE_LOAD")
        local view = st and st.view_
        if view and not (view.dialogLayer_ and view.dialogLayer_:IsVisible()) then
            -- 0005 全屏返回热区真实点击（显式返回按钮已按用户指示删除）
            check(clickStateWidget("SAVE_LOAD", "saveLoadBack"),
                "R9 0005 全屏返回热区真实点击")
            phase_ = 43
        end
        return
    end
    if phase_ == 43 then
        local st = app_:GetStates():GetState("SAVE_LOAD")
        local view = st and st.view_
        if view and view:IsExitConfirmVisible() then
            check(clickStateWidget("SAVE_LOAD", "saveLoadConfirmBack"),
                "R9 退出确认层确定热区真实点击")
            phase_ = 44
        end
        return
    end
    if phase_ == 44 then
        if active() == "STORY" and choices() then
            check(true, "R9 两级返回真实点击后回安全屋菜单（PopState 回剧情）")
            local info = app_:GetSaveSystem():GetSlotInfo(1)
            check(info and info.exists, "R9 槽位 1 存档已写入")
            phase_ = 45
        end
        return
    end

    -- R10：打坐真实点击 → SP 回满 → 收束次日
    if phase_ == 45 then
        session():SetSp(20)
        if choices() and clickChoiceById("opt_meditate") then
            phase_ = 46
        end
        return
    end
    if phase_ == 46 then
        if session().sp == session().maxSp then
            check(true, "R10 打坐真实点击 SP 回满")
            phase_ = 47
        end
        return
    end
    if phase_ == 47 then
        local line = story():GetCurrentLine()
        if line and line.text:find("惨淡的月光", 1, true) then
            if tryAdvance("惨淡的月光") then phase_ = 48 end
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 48 then
        if tryAdvance("在吗，我想找时间跟你聊聊") then
            phase_ = 49
        end
        return
    end
    if phase_ == 49 then
        local line = story():GetCurrentLine()
        if line and line.text:find("睡着了。没有梦", 1, true) then
            if tryAdvance("睡着了。没有梦") then phase_ = 50 end
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 50 then
        if active() == "STORY"
            and session():GetFlagValue("current_scene") == "ch01_rental_room_next_day" then
            check(true, "R10 收束衔接次日段（真实链路全程通过）")
            phase_ = 51
        end
        return
    end

    if phase_ == 51 then
        print(string.format("[Act1Input] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 201
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[Act1Input] 启动第一幕真实输入链路验收")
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
