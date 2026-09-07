-- ============================================================================
-- ExplorationProbeTest：新游戏 → 探索内调查物品 + 对话分支两路生命周期测试
-- 运行：UrhoXRuntime Test/ExplorationProbeTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
--
-- 验证项（端到端，走 StartNewGame 真实链路，v0.15.1 流程）：
--   第一局（分支选项1「继续推进游戏」）：
--   1. 新游戏 → IN_GAME + EXPLORATION 开场对话三句推进 → 出分支选项
--   2. 点击场景中的「测试物品」（真实鼠标链路）→ 弹分支对话 exploration_item_probe
--   3. 分支选项1「继续推进游戏」→ advance 行 → 推进 → enterState STORY
--      → 进入完整剧情流程（v0.15.1 修复：原实现 jump 回 exploration_idle
--      造成「继续推进游戏」无限待命循环，流程无法前进）
--   第二局（分支选项2「结束游戏」）：
--   4. 重新新游戏 → 点物品 → probe → 分支选项2「结束游戏」→ exit 行 → 回主菜单
--
-- 说明：逐句推进/选项选择走直接调用（st:OnDialogueClick / OnChoiceSelected），
--   物品点击走真实鼠标链路（物品无 onClick，headless 仅 StateStack 转发一次）。
-- ============================================================================

local GameApp = require("GameApp")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0
local lastClick_ = 0
local probeScreenX_ = 0
local probeScreenY_ = 0

local function check(cond, msg)
    if cond then
        print("[ProbeTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[ProbeTest] FAIL " .. msg)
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

local function session()
    return app_:GetSession()
end

--- 推进一格对白（与 AutoTest 一致，保证确定性；帧冷却感知）。
--- 返回 true = 已执行点击（行已变化）；false = 冷却中或不可点击，调用方应重试。
---@return boolean
local function advanceDialogue()
    local s = st()
    if s and s.storyActive_ and not s.awaitingChoice_ then
        if frames_ - lastClick_ >= 2 then
            lastClick_ = frames_
            s:OnDialogueClick()
            return true
        end
    end
    return false
end

--- 计算调查物品的屏幕基准坐标（确定性相机公式 + 安全画面）
local function computeProbeScreen()
    local ingame = app_:GetStates():GetState("IN_GAME")
    local scene = ingame:GetSceneView()
    if not scene or not scene.controller_ then
        return false
    end
    local safe = app_:GetUI():GetSafeRect()
    local camX, camY = scene:GetCameraOffset(safe)
    local wx, wy = scene:GetProbeWorld()
    probeScreenX_ = safe.x + (wx - camX)
    probeScreenY_ = safe.y + (wy - camY)
    return true
end

--- 真实鼠标点击（down + up）
local function clickScreen(x, y)
    UI.HandleMouseDown(x, y, MOUSEB_LEFT)
    UI.HandleMouseUp(x, y, MOUSEB_LEFT)
end

--- 真实鼠标点击调查物品
local function clickItem()
    if computeProbeScreen() then
        clickScreen(probeScreenX_, probeScreenY_)
        return true
    end
    return false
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

    if phase_ > 40 then
        return
    end

    local s = st()
    local sr = story()

    -- ================= 第一局：开场 + 物品调查 + 选项1（推进→完整流程） =================
    if phase_ == 0 then
        if active() == "EXPLORATION" and s and s.controller_ then
            check(app_:IsInGame(), "新游戏后 IN_GAME 在栈中")
            check(s.storyActive_, "开场对话已激活（exploration_start）")
            phase_ = 1
        end
        return
    end

    -- 开场三句
    if phase_ == 1 then
        local line = sr:GetCurrentLine()
        if line and line.type == "narration" and advanceDialogue() then phase_ = 2 end
        return
    end
    if phase_ == 2 then
        local line = sr:GetCurrentLine()
        if line and line.type == "dialogue" and advanceDialogue() then phase_ = 3 end
        return
    end
    if phase_ == 3 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" and advanceDialogue() then phase_ = 4 end
        return
    end

    -- 开场播完出分支选项（点对话框出现选项的链路在 DialogueTest 覆盖；这里直接点物品）
    if phase_ == 4 then
        if s.awaitingChoice_ and sr:GetChoices() then
            check(#sr:GetChoices() == 2, "开场播完出现 2 个分支选项")
            if clickItem() then
                phase_ = 5
            end
        end
        return
    end

    -- 第一次物品点击 → probe 分支对话
    if phase_ == 5 then
        if s.storyActive_ and not s.awaitingChoice_ then
            local line = sr:GetCurrentLine()
            if line and line.type == "narration" then
                check(line.text == "你走近查看，角落的旧档案盒半开着，露出一角泛黄的字条。", "分支第1句旁白正确")
                if advanceDialogue() then phase_ = 6 end
            end
        end
        return
    end
    if phase_ == 6 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" then
            check(line.text == "它似乎藏着什么，你打算怎么处理？", "分支第2句系统正确")
            if advanceDialogue() then phase_ = 7 end
        end
        return
    end
    if phase_ == 7 then
        local choices = sr:GetChoices()
        if choices and s.awaitingChoice_ then
            check(#choices == 2, "选项数量 == 2")
            check(choices[1].text == "继续追查线索", "选项1文本=继续追查线索")
            check(choices[2].text == "就此收手离开", "选项2文本=就此收手离开")
            s:OnChoiceSelected(1) -- 分支1：推进
            phase_ = 8
        end
        return
    end

    -- advance 行 → 推进 → enterState STORY 完整流程（v0.15.1 修复循环）
    if phase_ == 8 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" then
            check(line.text == "你决定继续追查——是时候翻开那份真正的卷宗了。", "advance 行文本正确")
            check(session():GetFlag("exploration_item_advance"), "分支1 flag exploration_item_advance 已设置")
            advanceDialogue()
            phase_ = 9
        end
        return
    end
    if phase_ == 9 then
        -- enterState STORY → 完整剧情流程开始（不再回待命循环）
        if active() == "STORY" then
            check(session():GetFlag("exploration_item_probed"), "flag exploration_item_probed 已设置")
            check(session():GetFlag("exploration_intro_done"), "flag exploration_intro_done 已设置")
            local line = sr:GetCurrentLine()
            check(line and line.text == "深夜，档案室的气温比走廊低了许多。", "分支1（推进）后进入 STORY 完整流程（不再循环待命）")
            -- 第一局结束，重启第二局验证分支2
            app_:StartNewGame()
            phase_ = 10
        end
        return
    end

    -- ================= 第二局：物品调查 + 分支选项2（结束→主菜单） =================
    if phase_ == 10 then
        if active() == "EXPLORATION" and s and s.storyActive_ then
            check(app_:IsInGame(), "第二局：新游戏后 IN_GAME 在栈中")
            lastClick_ = 0
            phase_ = 11
        end
        return
    end

    -- 第二局开场三句
    if phase_ == 11 then
        local line = sr:GetCurrentLine()
        if line and line.type == "narration" and advanceDialogue() then phase_ = 12 end
        return
    end
    if phase_ == 12 then
        local line = sr:GetCurrentLine()
        if line and line.type == "dialogue" and advanceDialogue() then phase_ = 13 end
        return
    end
    if phase_ == 13 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" and advanceDialogue() then phase_ = 14 end
        return
    end
    if phase_ == 14 then
        if s.awaitingChoice_ then
            if clickItem() then
                phase_ = 15
            end
        end
        return
    end

    -- 第二局 probe 两行
    if phase_ == 15 then
        if s.storyActive_ and not s.awaitingChoice_ then
            local line = sr:GetCurrentLine()
            if line and line.type == "narration" and advanceDialogue() then phase_ = 16 end
        end
        return
    end
    if phase_ == 16 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" and advanceDialogue() then phase_ = 17 end
        return
    end
    if phase_ == 17 then
        local choices = sr:GetChoices()
        if choices and s.awaitingChoice_ then
            s:OnChoiceSelected(2) -- 分支2：结束
            phase_ = 18
        end
        return
    end

    -- exit 行 → 推进 → MAIN_MENU
    if phase_ == 18 then
        local line = sr:GetCurrentLine()
        if line and line.type == "system" then
            check(line.text == "你合上档案盒，决定今晚的调查先告一段落。", "exit 行文本正确")
            if advanceDialogue() then phase_ = 19 end
        end
        return
    end
    if phase_ == 19 then
        if active() == "MAIN_MENU" then
            check(session():GetFlag("exploration_item_exit"), "分支2 flag exploration_item_exit 已设置")
            check(app_:IsInGame() == false, "分支2（结束）后退出 IN_GAME 回主菜单")
            phase_ = 20
        end
        return
    end

    if phase_ == 20 then
        print(string.format("[ProbeTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 40
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    app_:StartNewGame()
    print("[ProbeTest] 启动探索调查物品 + 对话分支测试（v0.15.1 完整流程）")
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
