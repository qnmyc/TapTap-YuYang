-- ============================================================================
-- ExplorationDialogueTest：新游戏 → IN_GAME + EXPLORATION 探索对话完整生命周期测试
-- 运行：UrhoXRuntime Test/ExplorationDialogueTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
--
-- 验证项（端到端，走 StartNewGame 真实链路，v0.13.0 新流程）：
--   1. 新游戏 → IN_GAME + EXPLORATION（场景/HUD/摇杆与对话同屏）
--   2. 开场对话 exploration_start 自动激活，三句逐条推进
--      - 第1句旁白：speaker=旁白
--      - 第2句对白：speaker=测试角色A
--      - 第3句系统：speaker=系统提示
--   3. 对话播放期间同屏探索移动可用（摇杆输入 → 角色位置改变）
--   4. 三句播完后再点对话框 → 出现分支选项（2 项：推进/结束）【新功能】
--   5. 选选项1（继续推进）→ advance 行 → onComplete setFlag×2 + enterState STORY
--      → 进入完整剧情流程（test_opening，v0.15.1 修复：原实现 jump 回
--      exploration_idle 造成「继续推进游戏」无限待命循环）
--   6. STORY 完整流程继续工作（旁白/对白/独白/3 选项出现）
--
-- 说明：逐句推进/选项选择走直接调用（st:OnDialogueClick / OnChoiceSelected）保证确定性，
--   真实点击链路由 ClickTest2 / ProbeTest 覆盖。
-- ============================================================================

local GameApp = require("GameApp")
local HudView = require("UI/HudView")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0
local x0_ = 0
local y0_ = 0

local function check(cond, msg)
    if cond then
        print("[DlgTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[DlgTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function st()
    return app_:GetStates():GetState("EXPLORATION")
end

local function story()
    return app_:GetStory()
end

--- 模拟摇杆拖动（走真实摇杆 → HudView → PlayerController 链路）
local function drag(vx, vy)
    local hud = HudView.Get()
    hud.bottomMode_:GetMovementView().onMove(vx, vy)
end

--- 推进一格（对白/系统/旁白点击继续；不处理选择态）
--- 探索对话在 EXPLORATION 播放；完整流程（test_opening）在 STORY 播放，
--- 两者都直接驱动对应状态的 OnDialogueClick（确定性调用，不用合成点击）。
local function advanceDialogue()
    if active() == "STORY" then
        local ss = app_:GetStates():GetState("STORY")
        if ss and not ss.awaitingChoice_ and not ss.overlayActive_ then
            ss:OnDialogueClick()
        end
    else
        local s = st()
        if s and s.storyActive_ and not s.awaitingChoice_ then
            s:OnDialogueClick()
        end
    end
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    local dt = eventData["TimeStep"]:GetFloat()
    frames_ = frames_ + 1
    app_:OnUpdate(dt)

    if phase_ > 30 then
        return
    end

    local s = st()
    local sr = story()
    local hud = HudView.Get()

    if phase_ == 0 then
        if active() == "EXPLORATION" and s.controller_ then
            check(app_:IsInGame(), "新游戏后 IN_GAME 在栈中")
            check(s.storyActive_, "开场对话已激活（exploration_start 自动播放）")
            check(s.dialogue_:IsVisible(), "对话盒可见（与场景/HUD 同屏）")
            check(hud.bottomMode_:GetRoot():IsVisible(), "摇杆/入口 BottomMode 可见")
            x0_ = s.controller_.x
            y0_ = s.controller_.y
            phase_ = 1
        end
        return
    end

    -- 第1句：旁白
    if phase_ == 1 then
        local line = sr:GetCurrentLine()
        if line and line.type == "narration" then
            check(s.dialogue_.speakerLabel_:GetText() == "旁白", "第1句旁白 speaker=旁白")
            check(line.text == "雨夜，你推门走进存放旧卷宗的地下档案室。", "第1句旁白文本正确")
            advanceDialogue()
            phase_ = 2
        end
        return
    end

    -- 第2句：对白 + 同屏移动
    if phase_ == 2 then
        local line = sr:GetCurrentLine()
        if line and line.type == "dialogue" then
            check(s.dialogue_.speakerLabel_:GetText() == "陈默", "第2句对白 speaker=陈默")
            check(line.text == "先熟悉一下环境——拖动左下摇杆，或用键盘 WASD 四处看看。", "第2句对白文本正确")
            drag(0.8, 0)
            phase_ = 3
        end
        return
    end
    if phase_ == 3 then
        if frames_ % 15 == 0 then
            local dx = s.controller_.x - x0_
            if math.abs(dx) > 5 then
                check(true, string.format("对话播放期间摇杆移动可用（dx=%.1f）", dx))
                drag(0, 0)
                advanceDialogue()
                phase_ = 4
            end
        end
        return
    end

    -- 第3句：系统
    if phase_ == 4 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" then
            check(s.dialogue_.speakerLabel_:GetText() == "系统提示", "第3句系统 speaker=系统提示")
            check(line.text == "点击菜单可暂停，底部「功能」页签藏有线索入口。", "第3句系统文本正确")
            advanceDialogue() -- 三句播完 → 出现分支选项
            phase_ = 5
        end
        return
    end

    -- 点对话框后出现分支选项（新功能）
    if phase_ == 5 then
        local choices = sr:GetChoices()
        if choices and s.awaitingChoice_ then
            check(#choices == 2, "点对话框后出现 2 个分支选项")
            check(choices[1].text == "继续追查线索", "选项1=继续追查线索")
            check(choices[2].text == "就此收手离开", "选项2=就此收手离开")
            s:OnChoiceSelected(1) -- 选推进
            phase_ = 6
        end
        return
    end

    -- advance 行 → 点继续触发 onComplete（setFlag×2 + enterState STORY 完整流程）
    if phase_ == 6 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" then
            check(line.text == "你决定继续追查——是时候翻开那份真正的卷宗了。", "advance 行文本正确")
            check(app_:GetSession():GetFlag("exploration_item_advance"), "选项1 flag exploration_item_advance 已设置")
            advanceDialogue()
            phase_ = 7
        end
        return
    end

    -- 推进后进入 STORY 完整剧情流程（不再循环回待命，v0.15.1 修复）
    if phase_ == 7 then
        if active() == "STORY" then
            check(app_:GetSession():GetFlag("exploration_intro_done"), "flag exploration_intro_done 已设置")
            check(app_:GetSession():GetFlag("exploration_item_probed"), "flag exploration_item_probed 已设置")
            local line = sr:GetCurrentLine()
            check(line and line.text == "深夜，档案室的气温比走廊低了许多。", "进入 STORY 完整流程（test_opening 第一句）")
            advanceDialogue()
            phase_ = 8
        end
        return
    end

    -- 完整流程推进几句 → 出现 3 选项（跨状态剧情继续工作）
    if phase_ == 8 then
        local line = sr:GetCurrentLine()
        if line then
            if line.text == "我在雾桥失踪案的卷宗上待了三年，它从没有像今晚这么干净。" then
                advanceDialogue()
            elseif line.text == "干净得反常，像有人赶在我之前，抽走了最关键的一页。" then
                advanceDialogue()
            end
        end
        local choices = sr:GetChoices()
        if choices and #choices == 3 then
            check(#choices == 3, "STORY 完整流程出现 3 个选项")
            phase_ = 9
        end
        return
    end

    if phase_ == 9 then
        print(string.format("[DlgTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 30
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartNewGame()
    print("[DlgTest] 启动探索对话完整生命周期测试")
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
