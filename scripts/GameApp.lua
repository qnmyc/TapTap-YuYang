-- ============================================================================
-- GameApp：游戏应用核心
-- 职责：游戏启动 / 核心模块初始化 / 显示比例初始化 / 初始状态切换 /
--       整体生命周期调度 / 新游戏、读档、自动存档检查点等流程控制。
-- ============================================================================

local UI = require("urhox-libs/UI")
local UIController = require("Core/UIController")
local StateStack = require("Core/StateStack")
local GameSession = require("Core/GameSession")
local SaveSystem = require("Core/SaveSystem")
local SettingsManager = require("Core/SettingsManager")
local StoryRunner = require("Core/StoryRunner")
local InvestigationController = require("Core/InvestigationController")
local YinYangSystem = require("Core/YinYangSystem")
local InventoryModel = require("Core/InventoryModel")
local StoryData = require("Data/TestStoryData")
local BACKGROUND_MUSIC = "audio/music/行疆——日常.mp3"
-- 测试物品定义注册（只注册元数据，不向正式流程注入任何物品实体）
local TestItemData = require("Data/TestItemData")
-- 阴阳眼剧情命令注册（必须在 StoryRunner.New 之前 require，
-- 静态注册表会在 runner 创建时合并）
require("Data/YinYangStoryCommands")
-- 正式剧情占位指令（线索/世界观/安全屋/战斗占位；同一机制）
require("Data/FormalStoryCommands")
-- 正式剧情数据源挂载（规范化剧情 TXT 生成的章节数据；同一机制，
-- 章节缺失只告警不报错，按章节渐进导入）
require("Data/OfficialStoryData")

local GameApp = {}
GameApp.__index = GameApp

---@class GameApp
---@field session_ GameSession|nil
---@field ui_ table|nil
---@field states_ table|nil
---@field save_ table|nil
---@field settings_ table|nil
---@field story_ table|nil
---@field investigation_ table|nil
---@field yinyang_ table|nil
---@field inventory_ InventoryModel|nil
---@field musicScene_ Scene|nil
---@field musicSource_ SoundSource|nil
---@field musicSound_ Sound|nil
---@field musicRetryTimer_ number
---@field started_ boolean

function GameApp.New()
    local self = setmetatable({}, GameApp)
    self.session_ = nil
    self.ui_ = nil
    self.states_ = nil
    self.save_ = nil
    self.settings_ = nil
    self.story_ = nil
    self.investigation_ = nil
    self.yinyang_ = nil
    self.inventory_ = nil
    self.musicScene_ = nil
    self.musicSource_ = nil
    self.musicSound_ = nil
    self.musicRetryTimer_ = 0
    self.autoTest_ = nil
    self.updateHooks_ = {}
    self.started_ = false
    return self
end

-- ---------------------------------------------------------------------------
-- 生命周期
-- ---------------------------------------------------------------------------

function GameApp:Start()
    -- 1. 显示初始化（UI 系统 + 16:9 安全画面 + 纯黑留边）
    self.ui_ = UIController.New(self)
    self.ui_:Init()

    -- 2. 核心模块
    self.save_ = SaveSystem.New(self)
    self.settings_ = SettingsManager.New(self)
    self:StartBackgroundMusic()
    -- 阴阳眼能力系统（数据/规则；剧情命令已在 require 时静态注册）
    self.yinyang_ = YinYangSystem.New(self)
    -- 阴阳眼状态变化 → 刷新场景滤色层（UI 层只做视觉，逻辑在 YinYangSystem）
    self.yinyang_:AddChangeListener(function(active)
        self.ui_:SetYinYangTint(active)
    end)
    self.story_ = StoryRunner.New(self)
    self.investigation_ = InvestigationController.New(self)
    -- 背包数据模型（纯功能框架；物品定义在 require TestItemData 时注册，
    -- 物品实体只由测试入口显式注入，正式新游戏背包为空）
    TestItemData.RegisterAll()
    self.inventory_ = InventoryModel.New()

    -- 3. 状态栈与状态注册
    self.states_ = StateStack.New(self)
    self:RegisterStates()

    -- 4. 引擎事件（处理器定义在入口 main.lua）
    SubscribeToEvent("Update", "HandleUpdate")
    SubscribeToEvent("KeyDown", "HandleKeyDown")

    -- 5. 初始状态
    self.states_:PushState("BOOT")
    self.started_ = true

    -- 6. 自动化测试（仅 -autotest 启动参数启用，不影响正式游戏）
    if self:IsAutotestEnabled() then
        self.autoTest_ = require("Test/AutoTest").Run(self)
    end
    print("=== GameApp 启动完成 ===")
end

--- 检测 -autotest 启动参数
---@return boolean
function GameApp:IsAutotestEnabled()
    local ok, args = pcall(GetArguments)
    if not ok or type(args) ~= "table" then
        return false
    end
    for _, arg in ipairs(args) do
        if arg == "-autotest" then
            return true
        end
    end
    return false
end

function GameApp:Stop()
    self:StopBackgroundMusic()
    if self.states_ then
        self.states_:Shutdown()
        self.states_ = nil
    end
    if self.ui_ then
        self.ui_:Shutdown()
        self.ui_ = nil
    end
    self.session_ = nil
    self.save_ = nil
    self.settings_ = nil
    self.story_ = nil
    self.investigation_ = nil
    self.yinyang_ = nil
    self.inventory_ = nil
    self.autoTest_ = nil
    self.started_ = false
    print("=== GameApp 已停止 ===")
end

-- ---------------------------------------------------------------------------
-- 全局背景音乐
-- ---------------------------------------------------------------------------

--- 启动贯穿整个游戏生命周期的背景音乐；使用 SOUND_MUSIC，受设置页音乐音量控制。
function GameApp:StartBackgroundMusic()
    if self.musicSource_ then
        return
    end
    local sound = cache:GetResource("Sound", BACKGROUND_MUSIC) --[[@as Sound?]]
    if not sound then
        print("[GameApp][WARN] 背景音乐加载失败: " .. BACKGROUND_MUSIC)
        return
    end

    -- Scene 必须由 GameApp 强引用持有，否则局部 Scene 可能被 Lua GC 回收。
    local musicScene = Scene()
    local musicNode = musicScene:CreateChild("BackgroundMusic")
    local musicSource = musicNode:CreateComponent("SoundSource") --[[@as SoundSource?]]
    if not musicSource then
        print("[GameApp][WARN] 无法创建背景音乐播放实例")
        return
    end

    sound:SetLooped(true)
    musicSource:SetSoundType(SOUND_MUSIC)
    musicSource:Play(sound, 0, 1.0)
    self.musicScene_ = musicScene
    self.musicSource_ = musicSource
    self.musicSound_ = sound
    self.musicRetryTimer_ = 1.0
    print("[GameApp] 背景音乐开始循环播放: " .. BACKGROUND_MUSIC)
end

--- 浏览器首次自动播放受限时低频重试；正常循环期间 IsPlaying 始终为 true。
---@param dt number
function GameApp:EnsureBackgroundMusic(dt)
    local source = self.musicSource_
    local sound = self.musicSound_
    if not source or not sound or source:IsPlaying() then
        return
    end
    local remaining = self.musicRetryTimer_ - dt
    self.musicRetryTimer_ = remaining
    if remaining <= 0 then
        source:Play(sound, 0, 1.0)
        self.musicRetryTimer_ = 1.0
    end
end

function GameApp:StopBackgroundMusic()
    if self.musicSource_ then
        self.musicSource_:Stop()
    end
    self.musicSource_ = nil
    self.musicSound_ = nil
    self.musicScene_ = nil
    self.musicRetryTimer_ = 0
end

function GameApp:RegisterStates()
    self.states_:RegisterState("BOOT", require("States/BootState"))
    self.states_:RegisterState("MAIN_MENU", require("States/MainMenuState"))
    self.states_:RegisterState("TO_BE_CONTINUED", require("States/ToBeContinuedState"))
    self.states_:RegisterState("SETTINGS", require("States/SettingsState"))
    self.states_:RegisterState("IN_GAME", require("States/InGameState"))
    self.states_:RegisterState("STORY", require("States/StoryState"))
    self.states_:RegisterState("INVESTIGATION", require("States/InvestigationState"))
    self.states_:RegisterState("EXPLORATION", require("States/ExplorationState"))
    self.states_:RegisterState("BATTLE", require("States/BattleState"))
    self.states_:RegisterState("REASONING", require("States/ReasoningState"))
    self.states_:RegisterState("LORE", require("States/LoreState"))
    self.states_:RegisterState("PAUSE", require("States/PauseState"))
    self.states_:RegisterState("SAVE_LOAD", require("States/SaveLoadState"))
    self.states_:RegisterState("PLACEHOLDER", require("States/PlaceholderState"))
    self.states_:RegisterState("INVENTORY", require("States/InventoryState"))
end

---@param dt number
function GameApp:OnUpdate(dt)
    if not self.started_ then
        return
    end
    self:EnsureBackgroundMusic(dt)
    self.ui_:UpdateSafeRect()
    if self.autoTest_ then
        self.autoTest_:OnUpdate(dt)
    end
    -- 玩法子状态真正活动时累计时长（暂停/存读档覆盖层不计）
    if self.session_ then
        local top = self.states_:GetActiveState()
        if top and StateStack.GAMEPLAY_STATES[top.stateId] then
            self.session_.playTime = self.session_.playTime + dt
        end
    end
    self.states_:Update(dt)
    -- 状态级 Update 钩子（IN_GAME 场景投影/状态条刷新等常驻驱动）
    for _, hook in ipairs(self.updateHooks_) do
        local ok, err = pcall(hook, dt)
        if not ok then
            print("[GameApp][ERROR] Update 钩子失败: " .. tostring(err))
        end
    end
end

--- 注册每帧 Update 钩子（避免直接订阅引擎 Update 事件破坏入口 HandleUpdate 约定）
---@param fn function|nil 接收 dt
function GameApp:AddUpdateHook(fn)
    if not fn then
        return
    end
    self.updateHooks_[#self.updateHooks_ + 1] = fn
end

--- 移除 Update 钩子
---@param fn function
function GameApp:RemoveUpdateHook(fn)
    for i, h in ipairs(self.updateHooks_) do
        if h == fn then
            table.remove(self.updateHooks_, i)
            return
        end
    end
end

---@param key number
function GameApp:OnGlobalKeyDown(key)
    if self.started_ and self.states_ then
        self.states_:OnGlobalKeyDown(key)
    end
end

-- ---------------------------------------------------------------------------
-- 模块访问器
-- ---------------------------------------------------------------------------

---@return GameSession|nil
function GameApp:GetSession()
    return self.session_
end

---@param session GameSession|nil
function GameApp:SetSession(session)
    self.session_ = session
end

function GameApp:GetUI()
    return self.ui_
end

function GameApp:GetStates()
    return self.states_
end

function GameApp:GetSaveSystem()
    return self.save_
end

function GameApp:GetSettings()
    return self.settings_
end

function GameApp:GetStory()
    return self.story_
end

function GameApp:GetInvestigation()
    return self.investigation_
end

---@return table|nil YinYangSystem（阴阳眼能力系统）
function GameApp:GetYinYang()
    return self.yinyang_
end

---@return InventoryModel|nil 背包数据模型
function GameApp:GetInventory()
    return self.inventory_
end

--- 注入式添加物品统一入口（拾取物 / 剧情奖励 / 交互系统桩共用）。
--- 经 InventoryModel 修改（写回会话存档数据源）+ 结果 Toast 反馈。
--- 正式获得物品的玩法（拾取/剧情指令）统一调用本方法，不直接碰模型。
---@param itemId string 已注册的物品 ID
---@param count number|nil 默认 1
---@return boolean ok
function GameApp:AddItem(itemId, count)
    if not self.inventory_ then
        print("[GameApp][ERROR] AddItem：背包模型未初始化")
        return false
    end
    local ok, err, code = self.inventory_:AddItem(itemId, count)
    return InventoryModel.ReportAddResult(ok, err, code)
end

--- 统一线索写入入口。剧情调查、战斗观察与溯魂都只调用这里，避免各系统
--- 各自拼 flag；线索簿继续以 clue_<id> 作为稳定存档协议。
---@param clueId string
---@param options table|nil { title?, silent?, source? }
---@return boolean newlyGranted
function GameApp:GrantClue(clueId, options)
    local session = self.session_
    if not (session and type(clueId) == "string" and clueId ~= "") then
        return false
    end
    local registry = require("Data/StoryRegistry")
    local def = registry.clues and registry.clues[clueId]
    if not def then
        print("[GameApp][WARN] GrantClue 未登记线索: " .. tostring(clueId))
        return false
    end
    local key = "clue_" .. clueId
    local existed = session:GetFlag(key)
    session:SetFlag(key, true)
    if not existed then
        local title = options and options.title or def.title or clueId
        print("[GameApp] 获得线索 " .. clueId .. "（" .. tostring(title) .. "）"
            .. (options and options.source and (" source=" .. tostring(options.source)) or ""))
        if not (options and options.silent) then
            UI.Toast.Show("获得线索：" .. tostring(title), { duration = 2.5, variant = "info" })
        end
    end
    return not existed
end

---@param clueId string
---@return boolean
function GameApp:HasClue(clueId)
    local session = self.session_ --[[@as GameSession?]]
    return session ~= nil and session:GetFlag("clue_" .. tostring(clueId))
end

--- 游戏是否正在进行（IN_GAME 在栈中）
---@return boolean
function GameApp:IsInGame()
    return self.states_ ~= nil and self.states_:IsInGame()
end

-- ---------------------------------------------------------------------------
-- 流程控制
-- ---------------------------------------------------------------------------

--- 开始新游戏：重建 GameSession 并进入当前阶段的玩法状态。
--- 本阶段（HUD 纯功能原型）：新游戏进入 EXPLORATION 测试场景，
--- 探索场景 / HUD / 摇杆 / 开场对话同屏出现。剧情流程仍可通过
--- 读档（存档 currentState=STORY）或 StartStoryTest 进入。
function GameApp:StartNewGame()
    print("[GameApp] StartNewGame 步骤1：创建 GameSession")
    local session = GameSession.New()
    session:NewGame()
    session.currentState = "EXPLORATION" -- 本阶段新游戏内容 = 探索测试场景
    session.currentStoryNode = "exploration_start"
    self.session_ = session
    -- 阴阳眼是瞬时状态：新游戏默认关闭（不随存档恢复）
    self.yinyang_:ResetForSession(YinYangSystem.REASON.NEW_GAME)
    -- 新游戏建立空背包（正式流程不注入任何测试物品）
    self.inventory_:AdoptFromSession(session)
    print("[GameApp] 新游戏开始 → EXPLORATION 测试场景（探索 + 开场对话）")
    self.states_:ReplaceState("EXPLORATION")
    print("[GameApp] StartNewGame 完成")
end

--- 启动数据驱动测试剧情树（v0.14 剧情系统验证入口）。
--- 总是创建新的测试会话，从 TestStoryData.TEST_TREE_START_NODE 开始。
function GameApp:StartStoryTreeTest()
    local StoryData = require("Data/TestStoryData")
    self:StartStoryTest(StoryData.TEST_TREE_START_NODE or "test_opening")
end

--- 启动一段测试剧情（主菜单调试入口，总是创建新的测试会话）
---@param nodeId string
function GameApp:StartStoryTest(nodeId)
    local session = GameSession.New()
    session:NewGame()
    session.currentState = "STORY"
    session.currentStoryNode = nodeId
    self.session_ = session
    self.story_:Reset()
    self.yinyang_:ResetForSession(YinYangSystem.REASON.NEW_GAME)
    self.inventory_:AdoptFromSession(session)
    print("[GameApp] 测试剧情 node=" .. nodeId)
    self.states_:ReplaceState("STORY", { node = nodeId })
end

--- 启动正式剧情章节（规范化剧情 TXT 管线生成的章节数据）。
--- 创建新会话，从章节入口节点开始播放（总是创建新的会话）。
---@param chapter string|nil 默认 "ch01"
---@return boolean ok 章节未导入时返回 false
function GameApp:StartOfficialStory(chapter)
    local OfficialStory = require("Data/OfficialStoryData")
    chapter = chapter or "ch01"
    local entryNode = OfficialStory.GetEntryNode(chapter)
    if not entryNode then
        print("[GameApp][WARN] 正式剧情章节未导入: " .. tostring(chapter))
        return false
    end
    local session = GameSession.New()
    session:NewGame()
    session.currentState = "STORY"
    session.currentStoryNode = entryNode
    self.session_ = session
    self.story_:Reset()
    self.yinyang_:ResetForSession(YinYangSystem.REASON.NEW_GAME)
    self.inventory_:AdoptFromSession(session)
    print("[GameApp] 正式剧情开始 chapter=" .. chapter .. " entry=" .. entryNode)
    self.states_:ReplaceState("STORY", { node = entryNode })
    return true
end

--- 启动 EXPLORATION 空白测试场景（开发验证用，总是创建新的测试会话）
--- 用途：手动/自动化验证探索 + 开场对话 + HUD 状态条与双模式。
function GameApp:StartExplorationTest()
    local session = GameSession.New()
    session:NewGame()
    session.currentState = "EXPLORATION"
    session.currentStoryNode = "exploration_start"
    self.session_ = session
    self.story_:Reset()
    self.yinyang_:ResetForSession(YinYangSystem.REASON.NEW_GAME)
    self.inventory_:AdoptFromSession(session)
    print("[GameApp] 启动 EXPLORATION 测试场景")
    self.states_:ReplaceState("EXPLORATION")
end

--- 从指定槽位读取存档并恢复到对应游戏状态。
--- 剧情运行时从存档收养（节点/指令位置/调用栈/暂停标记），
--- 由宿主状态决定继续播放还是等待玩家重新触发。
---@param slotId string|number
---@return boolean ok, string|nil err
function GameApp:LoadGame(slotId)
    local session, err = self.save_:Load(slotId)
    if not session then
        return false, err
    end
    self.session_ = session
    -- 阴阳眼是瞬时状态：读档默认关闭，不恢复「正在开启」
    self.yinyang_:ResetForSession(YinYangSystem.REASON.LOAD_GAME)
    self.story_:AdoptFromSession()
    -- 背包从存档收养（旧存档无 inventory 字段 → 空背包；校验在模型内）
    self.inventory_:AdoptFromSession(session)
    self:EnterSessionState(session)
    print("[GameApp] 读取存档完成 state=" .. session.currentState .. " node=" .. tostring(session.currentStoryNode))
    return true, nil
end

--- 根据存档中的状态进入对应游戏状态
---@param session GameSession
function GameApp:EnterSessionState(session)
    if require("Data/ChapterOneRelease").IsEndingSession(session) then
        self.states_:ResetTo("TO_BE_CONTINUED")
        return
    end
    local stateId = session.currentState
    if not StateStack.GAMEPLAY_STATES[stateId] and stateId ~= "MAIN_MENU" then
        stateId = "MAIN_MENU"
    end
    local params = {}
    if stateId == "STORY" then
        params.node = session.currentStoryNode or StoryData.START_NODE
    end
    self.states_:ResetTo(stateId, params)
end

--- 退出到主菜单（清空状态栈，保留内存中的 GameSession）
function GameApp:ExitToMainMenu()
    print("[GameApp] 退出到主菜单")
    self.states_:ResetTo("MAIN_MENU")
end

--- 退出游戏（宿主环境终止运行）
function GameApp:ExitGame()
    print("[GameApp] 退出游戏")
    if engine then
        engine:Exit()
    else
        print("[GameApp] 退出游戏失败：engine 不可用")
    end
end

--- 自动存档检查点（剧情指令 checkpoint 调用）
function GameApp:CreateCheckpoint()
    local ok, err = self.save_:SaveAutosave()
    if ok then
        print("[GameApp] 自动存档检查点已创建")
    else
        print("[GameApp] 自动存档失败: " .. tostring(err))
    end
end

return GameApp
