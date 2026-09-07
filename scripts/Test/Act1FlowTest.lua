-- ============================================================================
-- Act1FlowTest：第一幕「次日下午」收束段全链路 e2e（v0.21 第一幕完整导入）
-- 运行：UrhoXRuntime Test/Act1FlowTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 链路：次日醒来（set_scene ch01_rental_room_next_day）→ 便利店旁白（SHOP 占位）
--   → 花坛偷听（王大妈×卷发女人 → 线索 golden_snake_payer）→ 张风霆搭肩 →
--   回屋合同谈判 → 外聘合同 document 覆盖层 → 线索 zhang_contract →
--   章节完成 flag ch01_act1_complete + checkpoint + banner → end 不回主菜单，
--   停在次日出租屋 EXPLORATION 待命（ch01_nextday_idle，第二幕入口预留）。
-- 覆盖：三种文本类型（zhao_ye/other_character/narration）显示、新 speaker
--   unknown_curly_haired_woman 显示名翻译、document 覆盖层、give_clue 占位 flag、
--   章节完成收束语义（用户决定 #7）、次日待命节点解析。
-- 夜间段（开场→安全屋）由 OfficialStoryFlowTest 覆盖，此处从次日段入口起测。
-- ============================================================================

local GameApp = require("GameApp")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
local lastConsumed_ = nil

local function check(cond, msg)
    if cond then
        print("[Act1Test] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[Act1Test] FAIL " .. msg)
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

--- 推进当前等待句（帧冷却对齐 + 行变化校验）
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

--- 等待覆盖层出现并返回覆盖类型（phone/document/modal）
---@return string|nil
local function overlayKind()
    local st = app_:GetStates():GetState("STORY")
    if st and st.overlayActive_ then
        return story():GetWaitingFor()
    end
    return nil
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frameCount_ = frameCount_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    if phase_ > 100 then
        return
    end

    -- A1：从次日段入口启动剧情（新测试会话）
    if phase_ == 0 then
        app_:StartStoryTest("ch01_nextday_01")
        check(active() == "STORY", "A1 从次日段入口进入 STORY")
        phase_ = 1
        return
    end
    if phase_ == 1 then
        if tryAdvance("被饿醒") then
            check(session():GetFlagValue("current_scene") == "ch01_rental_room_next_day",
                "A1 set_scene ch01_rental_room_next_day 生效")
            phase_ = 2
        end
        return
    end
    if phase_ == 2 then
        if tryAdvance("受潮的挂面") then phase_ = 3 end
        return
    end
    if phase_ == 3 then
        if tryAdvance("平行时空") then phase_ = 4 end
        return
    end
    if phase_ == 4 then
        if tryAdvance("便利店买完东西") then phase_ = 5 end
        return
    end

    -- A2：花坛偷听（王大妈 × 卷发女人）
    if phase_ == 5 then
        if tryAdvance("王大妈") then phase_ = 6 end
        return
    end
    if phase_ == 6 then
        if tryAdvance("泡面桶") then phase_ = 7 end
        return
    end
    if phase_ == 7 then
        local line = story():GetCurrentLine()
        if line and line.text:find("拖了一个月的房租", 1, true) then
            check(line.type == "thought" and line.speaker == "赵叶",
                "A2 zhao_ye(thought) 文本类型与说话人")
            if tryAdvance(nil) then phase_ = 8 end
        end
        return
    end
    if phase_ == 8 then
        if tryAdvance("唠嗑") then phase_ = 9 end
        return
    end
    if phase_ == 9 then
        if tryAdvance("一个名字") then phase_ = 10 end
        return
    end
    if phase_ == 10 then
        local line = story():GetCurrentLine()
        if line and line.text:find("命太苦了", 1, true) then
            check(line.type == "say" and line.speaker == "王大妈",
                "A2 other_character 显示名翻译：王大妈")
            if tryAdvance(nil) then phase_ = 11 end
        end
        return
    end
    if phase_ == 11 then
        if tryAdvance("耳朵竖了起来") then phase_ = 12 end
        return
    end
    if phase_ == 12 then
        if tryAdvance("搬砖") then phase_ = 13 end
        return
    end
    if phase_ == 13 then
        local line = story():GetCurrentLine()
        if line and line.text:find("市里一中", 1, true) then
            check(line.type == "say" and line.speaker == "卷发女人",
                "A2 新 speaker unknown_curly_haired_woman → 显示名「卷发女人」")
            if tryAdvance(nil) then phase_ = 14 end
        end
        return
    end
    if phase_ == 14 then
        if tryAdvance("蒲扇也不摇了") then phase_ = 15 end
        return
    end
    if phase_ == 15 then
        if tryAdvance("心脏病死了吗") then phase_ = 16 end
        return
    end
    if phase_ == 16 then
        if tryAdvance("啊！死了！") then phase_ = 17 end
        return
    end
    if phase_ == 17 then
        if tryAdvance("摆了摆手") then phase_ = 18 end
        return
    end
    if phase_ == 18 then
        if tryAdvance("打生活费") then phase_ = 19 end
        return
    end
    if phase_ == 19 then
        if tryAdvance("纹着金蛇") then phase_ = 20 end
        return
    end
    if phase_ == 20 then
        if tryAdvance("一动不动") then phase_ = 21 end
        return
    end
    if phase_ == 21 then
        if tryAdvance("另有所图") then
            phase_ = 22
        end
        return
    end
    if phase_ == 22 then
        if session():GetFlagValue("clue_golden_snake_payer") == true then
            check(true, "A2 偷听产出线索 golden_snake_payer（flag）")
            phase_ = 23
        elseif tryAdvance(nil) then
            -- give_clue 非阻塞：线索 flag 已随推进设置
        end
        return
    end
    if phase_ == 23 then
        if tryAdvance("靠近的脚步") then phase_ = 24 end
        return
    end

    -- A3：张风霆街头搭肩
    if phase_ == 24 then
        if tryAdvance("笑吟吟的脸") then phase_ = 25 end
        return
    end
    if phase_ == 25 then
        local line = story():GetCurrentLine()
        if line and line.text:find("见不得人的买卖", 1, true) then
            check(line.type == "say" and line.speaker == "张风霆",
                "A3 张风霆 other_character 说话人")
            if tryAdvance(nil) then phase_ = 26 end
        end
        return
    end
    if phase_ == 26 then
        if tryAdvance("扭头就走") then phase_ = 27 end
        return
    end
    if phase_ == 27 then
        if tryAdvance("有事吗") then phase_ = 28 end
        return
    end
    if phase_ == 28 then
        if tryAdvance("真有事") then phase_ = 29 end
        return
    end
    if phase_ == 29 then
        if tryAdvance("念叨") then phase_ = 30 end
        return
    end
    if phase_ == 30 then
        if tryAdvance("寒暄两句") then phase_ = 31 end
        return
    end
    if phase_ == 31 then
        if tryAdvance("咬得很重") then phase_ = 32 end
        return
    end
    if phase_ == 32 then
        if tryAdvance("张队长") then phase_ = 33 end
        return
    end
    if phase_ == 33 then
        if tryAdvance("咽了回去") then phase_ = 34 end
        return
    end
    if phase_ == 34 then
        if tryAdvance("外聘你") then phase_ = 35 end
        return
    end
    if phase_ == 35 then
        if tryAdvance("眼角微微跳了一下") then phase_ = 36 end
        return
    end
    if phase_ == 36 then
        if tryAdvance("你调查我") then phase_ = 37 end
        return
    end
    if phase_ == 37 then
        if tryAdvance("这不是问句") then phase_ = 38 end
        return
    end
    if phase_ == 38 then
        if tryAdvance("进屋说") then phase_ = 39 end
        return
    end
    if phase_ == 39 then
        if tryAdvance("万里无云") then phase_ = 40 end
        return
    end
    if phase_ == 40 then
        if tryAdvance("滚。") then phase_ = 41 end
        return
    end
    if phase_ == 41 then
        if tryAdvance("坐了下来") then phase_ = 42 end
        return
    end

    -- A4：回屋·合同谈判
    if phase_ == 42 then
        if tryAdvance("双手抱胸") then phase_ = 43 end
        return
    end
    if phase_ == 43 then
        if tryAdvance("说吧") then phase_ = 44 end
        return
    end
    if phase_ == 44 then
        if tryAdvance("矮桌边缘") then phase_ = 45 end
        return
    end
    if phase_ == 45 then
        if tryAdvance("外聘合同") then phase_ = 46 end
        return
    end
    if phase_ == 46 then
        if tryAdvance("剩下一大半") then phase_ = 47 end
        return
    end
    if phase_ == 47 then
        if tryAdvance("死水") then phase_ = 48 end
        return
    end
    if phase_ == 48 then
        if tryAdvance("找个人") then phase_ = 49 end
        return
    end
    if phase_ == 49 then
        if tryAdvance("二郎腿") then phase_ = 50 end
        return
    end
    if phase_ == 50 then
        if tryAdvance("地沟里的老鼠") then phase_ = 51 end
        return
    end
    if phase_ == 51 then
        if tryAdvance("周愿安") then phase_ = 52 end
        return
    end
    if phase_ == 52 then
        if tryAdvance("吊儿郎当") then phase_ = 53 end
        return
    end
    if phase_ == 53 then
        if tryAdvance("明天就给你信儿") then phase_ = 54 end
        return
    end
    if phase_ == 54 then
        if tryAdvance("干笑了一声") then phase_ = 55 end
        return
    end
    if phase_ == 55 then
        if tryAdvance("啥要求") then phase_ = 56 end
        return
    end
    if phase_ == 56 then
        if tryAdvance("房租交一下") then phase_ = 57 end
        return
    end
    if phase_ == 57 then
        if tryAdvance("一丝裂痕") then phase_ = 58 end
        return
    end
    if phase_ == 58 then
        if tryAdvance("我就知道") then phase_ = 59 end
        return
    end
    if phase_ == 59 then
        if tryAdvance("抹了一把脸") then phase_ = 60 end
        return
    end
    if phase_ == 60 then
        if tryAdvance("一点亏都不吃") then phase_ = 61 end
        return
    end
    if phase_ == 61 then
        if tryAdvance("划拉了两下") then phase_ = 62 end
        return
    end
    if phase_ == 62 then
        if tryAdvance("摇蒲扇那个") then phase_ = 63 end
        return
    end
    if phase_ == 63 then
        if tryAdvance("挺清楚") then phase_ = 64 end
        return
    end
    if phase_ == 64 then
        if tryAdvance("酬金里直接扣") then phase_ = 65 end
        return
    end
    if phase_ == 65 then
        if tryAdvance("转瞬即逝") then phase_ = 66 end
        return
    end
    if phase_ == 66 then
        if tryAdvance("成交") then phase_ = 67 end
        return
    end
    if phase_ == 67 then
        if tryAdvance("关门声截断") then phase_ = 68 end
        return
    end

    -- A5：合同 document 覆盖层 + 收束
    if phase_ == 68 then
        if tryAdvance("龙飞凤舞的签名") then phase_ = 69 end
        return
    end
    if phase_ == 69 then
        local kind = overlayKind()
        if kind == "document" then
            check(true, "A5 外聘合同 document 覆盖层")
            confirmOverlay()
            phase_ = 70
        end
        return
    end
    if phase_ == 70 then
        if tryAdvance("轻轻敲了敲") then phase_ = 71 end
        return
    end
    if phase_ == 71 then
        if tryAdvance("从来没有真正放过我") then phase_ = 72 end
        return
    end
    if phase_ == 72 then
        if session():GetFlagValue("clue_zhang_contract") == true then
            check(true, "A5 主线线索 zhang_contract（flag）")
            phase_ = 73
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 73 then
        -- set_flag ch01_act1_complete + checkpoint + banner 均非阻塞
        if session():GetFlagValue("ch01_act1_complete") == true then
            check(true, "A5 章节完成 flag ch01_act1_complete")
            phase_ = 74
        else
            tryAdvance(nil)
        end
        return
    end
    if phase_ == 74 then
        -- end → EXPLORATION：停在次日待命（不回主菜单，用户决定 #7）
        if active() == "EXPLORATION" then
            check(true, "A5 第一幕 end → 停在 EXPLORATION（不回主菜单）")
            local autoInfo = app_:GetSaveSystem():GetSlotInfo("auto")
            check(autoInfo and autoInfo.exists, "A5 第一幕完成 checkpoint 已落 auto 槽")
            phase_ = 75
        end
        return
    end
    if phase_ == 75 then
        -- 待命节点解析：ch01_nextday_idle（对话盒常驻，出 2 选项）
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ then
            check(story():GetCurrentNodeId() == "ch01_nextday_idle",
                "A5 次日待命节点 ch01_nextday_idle（第二幕入口）")
            local choices = story():GetChoices()
            check(choices ~= nil and #choices == 2,
                "A5 次日待命 2 选项（实际 " .. tostring(choices and #choices) .. "）")
            phase_ = 76
        end
        return
    end
    if phase_ == 76 then
        -- 选「环顾这间出租屋」（option 2，留在第一幕待命；option 1 进入第二幕由 Act2FlowTest 覆盖）
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.OnChoiceSelected then
            st:OnChoiceSelected(2)
            phase_ = 77
        end
        return
    end
    if phase_ == 77 then
        if tryAdvance("沙发、矮桌") then phase_ = 78 end
        return
    end
    if phase_ == 78 then
        local st = app_:GetStates():GetState("EXPLORATION")
        if st and st.awaitingChoice_ then
            check(story():GetCurrentNodeId() == "ch01_nextday_idle",
                "A5 待命选项回流 ch01_nextday_idle（常驻待命）")
            phase_ = 79
        end
        return
    end

    if phase_ == 79 then
        print(string.format("[Act1Test] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 101
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[Act1Test] 启动第一幕次日段全链路测试")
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
