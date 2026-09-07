-- ============================================================================
-- StoryRunner：统一数据驱动剧情执行器
-- 职责：读取剧情节点数据（Data/TestStoryData），按节点内的指令顺序执行；
--       不存放具体台词/分支/条件内容（全部来自数据层），不负责 UI 渲染。
--
-- 结构关系：
--   NarrativeData（Data/TestStoryData）
--       ↓
--   StoryRunner（本文件：执行 / 跳转 / 调用 / 暂停 / 存档同步）
--       ↓
--   DialogueView / 选项 / 手机 / 文档 / 系统提示等表现界面（宿主状态持有）
--       ↓
--   修改 GameSession（Flag / 进度）或通过事件请求 StateStack 切换状态
--
-- 两代节点格式（自动识别）：
--   旧格式（lines/choices/onComplete）→ 编译为等价指令流，行为保持不变；
--   新格式（cmds 指令列表）→ 直接执行。
--
-- 第一阶段指令：
--   say / thought / narration        玩家文本（对白/内心/旁白，逐字显示）
--   choice                           玩家选项（可见/可用条件 + 效果）
--   set_flag                         修改 GameSession Flag
--   condition                        按 Flag 条件跳转（不执行任意 Lua）
--   goto / call / return             跳转 / 子节点调用 / 子节点返回
--   system_message                   toast / modal / banner
--   show_phone / show_document       占位手机消息 / 单页文档
--   checkpoint                       调用现有存档系统创建检查点
--   enter_state                      暂停剧情并进入指定状态
--   end                              结束（必须显式指定去向：source / state / node）
--
-- 预留演出指令（本轮未实现，执行到时清晰报错，不静默跳过）：
--   set_background / show_portrait / hide_portrait / play_sfx / play_bgm /
--   screen_effect —— 可通过 RegisterCommand 扩展。玩家文本与制作指令分离。
--
-- 事件（Begin/Advance/SelectChoice/ConfirmOverlay/Resume* 返回值）：
--   { type = "line" }                        等待玩家推进的台词（GetCurrentLine）
--   { type = "choices" }                     等待玩家选择（GetChoices）
--   { type = "system_message", mode, text }  modal 需要确认；toast/banner 走 transients
--   { type = "phone", data }                 等待手机消息确认
--   { type = "document", data }              等待文档关闭
--   { type = "enterState", state }           请求切换状态（剧情暂停于该状态）
--   { type = "finished", mode, state?, node? } 剧情结束（去向由数据显式指定）
--   { type = "error", message }              数据错误（节点/指令/跳转目标不存在等）
--   阻塞事件可携带 .transients = { {kind="toast"|"banner"|"checkpoint", text?} }
--
-- 存档语义（与 GameSession 同步）：
--   session.currentCommandIndex = 「当前正在等待玩家的指令」下标；读档后从该
--   指令重新完整显示当前句。非阻塞指令执行前下标已前进，因此 set_flag /
--   checkpoint 等一次性效果读档后不会重复结算。
--   call/return 调用栈持久化在 session.storyCallStack。
--   enter_state 跨状态暂停：外层剧情恢复点（下一条指令）持久化在
--   session.storyOuterNode / storyOuterIndex + storyOuterReturnPending。
-- ============================================================================

local StoryRunner = {}
StoryRunner.__index = StoryRunner
---@class StoryRunner

-- 非阻塞指令连续执行步数上限（防数据死循环）
local MAX_RUN_STEPS = 300
-- call/return 调用栈深度上限
local InputDebug = require("Core/InputDebug")

local MAX_STACK_DEPTH = 32

-- 预留演出指令：已登记但本轮未实现（执行到时报错，不静默跳过）
local RESERVED_COMMANDS = {
    set_background = true,
    show_portrait = true,
    hide_portrait = true,
    play_sfx = true,
    play_bgm = true,
    screen_effect = true,
}

-- 等待中的剧情界面类型（写入 session.pendingStoryUI）
local WAIT_UI = {
    line = "dialogue",
    choices = "choice",
    phone = "phone",
    document = "document",
    modal = "system_modal",
}

---@param app table
---@return StoryRunner
function StoryRunner.New(app)
    local self = setmetatable({}, StoryRunner)
    self.app = app
    self.data_ = require("Data/TestStoryData")
    -- 扩展指令注册表（未来演出系统通过 RegisterCommand 追加）
    self.customCommands_ = {}
    -- 附加剧情数据源（规范化剧情 TXT 生成的正式章节数据；RegisterDataSource 挂载）
    ---@type table[]
    self.extraSources_ = {}
    self:ApplyPendingCustom()
    self:ApplyPendingDataSources()
    self:Reset()
    return self
end

function StoryRunner:Reset()
    self.active_ = false
    self.finished_ = true
    self.paused_ = false
    ---@type string|nil
    self.currentNodeId_ = nil
    ---@type table|nil
    self.currentNode_ = nil
    ---@type table[]
    self.cmds_ = {}
    ---@type integer 下一条待执行指令下标（1-based；阻塞时指向等待中的指令）
    self.cmdIndex_ = 1
    ---@type table[] call/return 调用栈 { { node, index }, ... }
    self.frames_ = {}
    ---@type string|nil 剧情开始前的来源状态（end source 返回用，不写死）
    self.sourceState_ = nil
    ---@type string|nil 等待中的输入类型 line/choices/phone/document/modal
    self.waitingFor_ = nil
    ---@type table|nil
    self.currentLine_ = nil
    ---@type table[]|nil
    self.processedChoices_ = nil
    ---@type table|nil
    self.pendingChoiceCmd_ = nil
    ---@type table|nil
    self.lastEvent_ = nil
    ---@type table[] 本轮运行积累的瞬时事件（toast/banner/checkpoint）
    self.transients_ = {}
    -- auto_reload 替换会话期间屏蔽 SyncToSession；Begin/Adopt（Reset）后恢复正常
    self.suppressSync_ = false
end

-- ---------------------------------------------------------------------------
-- 数据访问
-- ---------------------------------------------------------------------------

--- 新游戏起始剧情节点 id（旧格式主流程）
---@return string
function StoryRunner:GetStartNode()
    return self.data_.START_NODE
end

---@param nodeId string
---@return table|nil
function StoryRunner:GetNode(nodeId)
    local node = self.data_.nodes and self.data_.nodes[nodeId]
    if node then
        return node
    end
    -- 附加数据源（正式章节数据；节点 ID 稳定唯一，主数据优先）
    for _, src in ipairs(self.extraSources_) do
        node = src.nodes and src.nodes[nodeId]
        if node then
            return node
        end
    end
    return nil
end

--- 根据背景 id 获取占位纯色
---@param bgId string|nil
---@return table color
function StoryRunner:GetBackgroundColor(bgId)
    local color = self.data_.backgrounds and self.data_.backgrounds[bgId]
    if not color then
        color = (self.data_.backgrounds and self.data_.backgrounds["bg0"]) or { 30, 34, 46, 255 }
    end
    return color
end

-- ---------------------------------------------------------------------------
-- 扩展指令注册（预留：未来演出指令在此挂载，无需改动执行循环）
-- ---------------------------------------------------------------------------

--- 注册自定义指令处理器（可在创建 runner 前调用，New 时自动合并）
---@param name string
---@param handler fun(runner: StoryRunner, cmd: table): table|nil 返回阻塞事件则等待玩家
function StoryRunner.RegisterCommand(name, handler)
    StoryRunner.pendingCustom_ = StoryRunner.pendingCustom_ or {}
    StoryRunner.pendingCustom_[name] = handler
end

function StoryRunner:ApplyPendingCustom()
    if StoryRunner.pendingCustom_ then
        for name, handler in pairs(StoryRunner.pendingCustom_) do
            self.customCommands_[name] = handler
        end
        StoryRunner.pendingCustom_ = nil
    end
end

-- ---------------------------------------------------------------------------
-- 附加数据源挂载（正式剧情：规范化 TXT 生成的章节数据）
-- 与 RegisterCommand 同一机制：静态注册，New 时自动合并；
-- 只扩展节点查找，不改执行循环。
-- ---------------------------------------------------------------------------

--- 注册附加剧情数据源 { nodes = { [id] = node } }（可在 New 前调用）
---@param dataModule table
function StoryRunner.RegisterDataSource(dataModule)
    if type(dataModule) ~= "table" or type(dataModule.nodes) ~= "table" then
        print("[StoryRunner][WARN] RegisterDataSource: 数据模块缺少 nodes 表，忽略")
        return
    end
    StoryRunner.pendingDataSources_ = StoryRunner.pendingDataSources_ or {}
    StoryRunner.pendingDataSources_[#StoryRunner.pendingDataSources_ + 1] = dataModule
end

function StoryRunner:ApplyPendingDataSources()
    if StoryRunner.pendingDataSources_ then
        for _, src in ipairs(StoryRunner.pendingDataSources_) do
            self.extraSources_[#self.extraSources_ + 1] = src
        end
        StoryRunner.pendingDataSources_ = nil
    end
end

--- 当前挂载的附加数据源数量（诊断/测试用）
---@return integer
function StoryRunner:GetDataSourceCount()
    return #self.extraSources_
end

-- ---------------------------------------------------------------------------
-- 旧格式兼容：lines/choices/onComplete 编译为指令流
-- ---------------------------------------------------------------------------

--- 编译节点为统一指令流（旧格式自动适配；新格式原样使用）
---@param node table
---@return table[] cmds
---@return string|nil err
function StoryRunner:CompileNode(node)
    if type(node) ~= "table" then
        return {}, "剧情节点数据不是 table"
    end
    if type(node.cmds) == "table" then
        return node.cmds, nil
    end

    local cmds = {}
    for _, line in ipairs(node.lines or {}) do
        cmds[#cmds + 1] = {
            type = "display_line",
            lineType = line.type or "narration",
            speaker = line.speaker,
            text = line.text or "",
            background = line.background,
        }
    end
    if type(node.choices) == "table" and #node.choices > 0 then
        local options = {}
        for i, c in ipairs(node.choices) do
            local effects = nil
            if c.flag then
                effects = { { type = "set_flag", key = c.flag.key, value = c.flag.value ~= false } }
            end
            options[#options + 1] = {
                id = "legacy_" .. tostring(i),
                text = c.text or ("选项 " .. tostring(i)),
                ["goto"] = c.jump,
                effects = effects,
            }
        end
        cmds[#cmds + 1] = { type = "choice", options = options }
    end
    for _, action in ipairs(node.onComplete or {}) do
        local at = action.type
        if at == "setFlag" then
            cmds[#cmds + 1] = { type = "set_flag", key = action.key, value = action.value ~= false }
        elseif at == "jump" then
            cmds[#cmds + 1] = { type = "goto", node = action.node }
        elseif at == "checkpoint" then
            cmds[#cmds + 1] = { type = "checkpoint" }
        elseif at == "startInvestigation" then
            -- 旧格式：结束并返回宿主状态（调查剧情回调查状态，不写死）
            cmds[#cmds + 1] = { type = "return_to_host", state = "INVESTIGATION" }
        elseif at == "enterState" then
            -- 旧格式 enterState 语义 = 结束剧情并切换状态（终态，不暂停）。
            -- action.node 可选：指定进入目标状态后要播放的剧情节点
            --（探索「继续追查线索」→ STORY 完整流程入口用）。
            cmds[#cmds + 1] = {
                type = "enter_state",
                state = action.state,
                terminal = true,
                node = action.node,
            }
        else
            return cmds, "未知旧格式动作: " .. tostring(at)
        end
    end
    -- 旧格式隐式结束：返回主菜单（与 v0.13 行为一致）
    cmds[#cmds + 1] = { type = "end", mode = "state", state = "MAIN_MENU" }
    return cmds, nil
end

-- ---------------------------------------------------------------------------
-- 启动 / 结束
-- ---------------------------------------------------------------------------

--- 开始播放剧情节点。
--- 记录来源状态（普通调查剧情结束后据此返回，不写死具体状态）。
---@param nodeId string
---@param opts table|nil { source?: string, force?: boolean }
---@return boolean ok, string|nil err
function StoryRunner:Begin(nodeId, opts)
    opts = opts or {}
    self:ApplyPendingCustom()

    local node = self:GetNode(nodeId)
    if not node then
        local msg = "剧情节点不存在: " .. tostring(nodeId)
        print("[StoryRunner][ERROR] " .. msg)
        return false, msg
    end

    -- 防止同一剧情节点重复启动：已在播放同一节点且非显式重开 → 拒绝
    if self.active_ and not opts.force and self.currentNodeId_ == nodeId then
        local msg = "剧情节点已在播放，忽略重复启动: " .. tostring(nodeId)
        print("[StoryRunner][WARN] " .. msg)
        return false, msg
    end

    local session = self.app:GetSession()
    self:Reset()
    self.active_ = true
    self.finished_ = false
    self.paused_ = false
    -- 开始新播放即重置「当前播放位置」相关的暂停标记；
    -- 外层剧情恢复点（storyOuter*）保留——调查子剧情期间仍然有效。
    if session then
        session.storyPausedAfterEnter = false
        session.storyPausedInState = nil
    end

    -- 来源状态：显式参数优先；否则取当前 GameSession 的玩法子状态。
    local source = opts.source
    if source == nil and session then
        local cs = session.currentState
        if cs ~= "MAIN_MENU" and cs ~= "STORY" then
            source = cs
        end
    end
    self.sourceState_ = source

    local ok, err = self:LoadNode(nodeId, 1)
    if not ok then
        return false, err
    end
    if session then
        session.storySourceState = self.sourceState_
        session:MarkDialogueRead(nodeId)
    end
    print("[StoryRunner] Begin node=" .. nodeId .. " source=" .. tostring(self.sourceState_))
    self.lastEvent_ = self:RunUntilBlock()
    return true, nil
end

--- 结束剧情并清理会话中的剧情运行时字段
---@param keepNode boolean|nil 保留 currentStoryNode（排查用）
function StoryRunner:FinishStory(keepNode)
    self.active_ = false
    self.finished_ = true
    self.waitingFor_ = nil
    self.paused_ = false
    local session = self.app:GetSession()
    if session then
        session.currentCommandIndex = nil
        session.storyCallStack = nil
        session.pendingStoryUI = nil
        session.storyPausedAfterEnter = false
        session.storyPausedInState = nil
        if not keepNode then
            session.currentStoryNode = nil
        end
    end
end

-- ---------------------------------------------------------------------------
-- 读档收养 / 恢复
-- ---------------------------------------------------------------------------

--- 从 GameSession 收养剧情运行时状态（读档 / 新会话后调用）。
--- 不启动播放，只恢复调用栈与元数据，供宿主状态决定如何继续。
---@return boolean restored
function StoryRunner:AdoptFromSession()
    local session = self.app:GetSession()
    if not session then
        return false
    end
    self:Reset()
    self.frames_ = {}
    for _, f in ipairs(session.storyCallStack or {}) do
        self.frames_[#self.frames_ + 1] = { node = f.node, index = f.index }
    end
    self.sourceState_ = session.storySourceState
    self.paused_ = session.storyPausedAfterEnter == true
    return #self.frames_ > 0 or self.paused_
end

--- 从 GameSession 恢复剧情播放（读档后由 STORY 状态调用）：
--- 恢复到保存的节点/指令位置/调用栈，重新显示当前等待中的内容。
---@return table|nil event, string|nil err
function StoryRunner:ResumeFromSession()
    self:ApplyPendingCustom()
    local session = self.app:GetSession()
    if not session then
        return nil, "没有游戏会话"
    end
    local nodeId = session.currentStoryNode
    if not nodeId or not self:GetNode(nodeId) then
        return nil, "存档剧情节点不存在: " .. tostring(nodeId)
    end
    self:Reset()
    self.active_ = true
    self.finished_ = false
    for _, f in ipairs(session.storyCallStack or {}) do
        self.frames_[#self.frames_ + 1] = { node = f.node, index = f.index }
    end
    self.sourceState_ = session.storySourceState
    ---@type integer
    local index = session.currentCommandIndex or 1
    local ok, err = self:LoadNode(nodeId, index)
    if not ok then
        return nil, err
    end
    -- enter_state 已消费（存档时正在目标状态内）：跳过该指令，等待宿主触发恢复
    if session.storyPausedAfterEnter and self:IsAtStatePause() then
        self.paused_ = true
    end
    print(string.format("[StoryRunner] Resume node=%s index=%d frames=%d paused=%s",
        nodeId, index, #self.frames_, tostring(self.paused_)))
    if self.paused_ then
        self.lastEvent_ = { type = "enterState", state = session.storyPausedInState or "INVESTIGATION" }
        return self.lastEvent_, nil
    end
    self.lastEvent_ = self:RunUntilBlock()
    return self.lastEvent_, nil
end

-- ---------------------------------------------------------------------------
-- 跨状态暂停 / 外层剧情恢复（enter_state 机制）
-- ---------------------------------------------------------------------------

--- enter_state 暂停时，把「外层剧情恢复点」持久化到 GameSession。
--- 恢复点 = enter_state 的下一条指令（通常由数据在该处放 goto/继续指令）。
--- 同时快照外层剧情自己的来源状态与 call 调用栈，
--- 避免调查子剧情（Begin）覆盖这些运行时字段后丢失恢复信息。
function StoryRunner:ParkOuterStory()
    local session = self.app:GetSession()
    if not session then
        return
    end
    session.storyOuterReturnPending = true
    session.storyOuterNode = self.currentNodeId_
    session.storyOuterIndex = self.cmdIndex_ + 1
    session.storyOuterSource = self.sourceState_
    if #self.frames_ > 0 then
        local frames = {}
        for _, f in ipairs(self.frames_) do
            frames[#frames + 1] = { node = f.node, index = f.index }
        end
        session.storyOuterFrames = frames
    else
        session.storyOuterFrames = nil
    end
end

--- 是否有等待恢复的外层剧情
---@return boolean
function StoryRunner:HasPendingOuterStory()
    local session = self.app:GetSession()
    return session ~= nil and session.storyOuterReturnPending == true
        and type(session.storyOuterNode) == "string"
end

--- 恢复外层剧情（调查/探索等状态完成后，由宿主调用）。
--- 从 session.storyOuterNode/storyOuterIndex 继续播放（恢复来源状态与调用栈快照）。
---@return table|nil event, string|nil err
function StoryRunner:ResumeOuterStory()
    local session = self.app:GetSession()
    if not (session and session.storyOuterReturnPending) then
        return nil, "没有等待恢复的外层剧情"
    end
    local nodeId = session.storyOuterNode
    ---@type integer
    local index = session.storyOuterIndex or 1
    if not self:GetNode(nodeId) then
        return nil, "外层剧情节点不存在: " .. tostring(nodeId)
    end
    -- 快照恢复所需的字段（清标记前先读取）
    local outerSource = session.storyOuterSource
    local outerFrames = session.storyOuterFrames

    -- 清掉外层待恢复标记（恢复动作只执行一次）
    session.storyOuterReturnPending = false
    session.storyOuterNode = nil
    session.storyOuterIndex = nil
    session.storyOuterSource = nil
    session.storyOuterFrames = nil
    session.storyPausedAfterEnter = false
    session.storyPausedInState = nil

    self:Reset()
    self.active_ = true
    self.finished_ = false
    self.sourceState_ = outerSource
    for _, f in ipairs(outerFrames or {}) do
        self.frames_[#self.frames_ + 1] = { node = f.node, index = f.index }
    end
    local ok, err = self:LoadNode(nodeId, index)
    if not ok then
        return nil, err
    end
    print(string.format("[StoryRunner] ResumeOuterStory node=%s index=%d frames=%d",
        nodeId, index, #self.frames_))
    self.lastEvent_ = self:RunUntilBlock()
    return self.lastEvent_, nil
end

--- 清除外层剧情待恢复标记（退出到主菜单等场景）
function StoryRunner:ClearOuterStory()
    local session = self.app:GetSession()
    if session then
        session.storyOuterReturnPending = false
        session.storyOuterNode = nil
        session.storyOuterIndex = nil
        session.storyOuterSource = nil
        session.storyOuterFrames = nil
        session.storyPausedAfterEnter = false
        session.storyPausedInState = nil
    end
end

-- ---------------------------------------------------------------------------
-- 节点加载 / 错误处理
-- ---------------------------------------------------------------------------

--- 加载节点并设置指令下标（编译失败 → error 事件）
---@param nodeId string
---@param index integer
---@return boolean ok, string|nil err
function StoryRunner:LoadNode(nodeId, index)
    local node = self:GetNode(nodeId)
    if not node then
        return self:FailStory("跳转目标节点不存在: " .. tostring(nodeId))
    end
    local cmds, cerr = self:CompileNode(node)
    if cerr then
        return self:FailStory("节点 " .. tostring(nodeId) .. " 编译失败: " .. cerr)
    end
    self.currentNodeId_ = nodeId
    self.currentNode_ = node
    self.cmds_ = cmds
    self.cmdIndex_ = math.max(1, index)
    self.waitingFor_ = nil
    self.currentLine_ = nil
    self.processedChoices_ = nil
    self.pendingChoiceCmd_ = nil
    local session = self.app:GetSession()
    if session then
        session.currentStoryNode = nodeId
        session:MarkDialogueRead(nodeId)
        if node.background then
            session.currentBackgroundId = node.background
        end
    end
    return true, nil
end

--- 数据错误：清晰报告并终止剧情（不静默跳过）
---@param message string
---@return boolean always false
function StoryRunner:FailStory(message)
    print("[StoryRunner][ERROR] " .. message)
    if log and log.Write then
        log:Write(LOG_ERROR, "StoryRunner: " .. message)
    end
    self.active_ = false
    self.finished_ = true
    self.waitingFor_ = nil
    self.lastEvent_ = self:MakeEvent({ type = "error", message = message })
    self:SyncToSession()
    return false, message
end

-- ---------------------------------------------------------------------------
-- 状态查询
-- ---------------------------------------------------------------------------

---@return boolean
function StoryRunner:IsFinished()
    return self.finished_
end

---@return boolean
function StoryRunner:IsActive()
    return self.active_
end

---@return boolean
function StoryRunner:IsPaused()
    return self.paused_
end

---@return string|nil
function StoryRunner:GetCurrentNodeId()
    return self.currentNodeId_
end

---@return string|nil
function StoryRunner:GetSourceState()
    return self.sourceState_
end

---@return integer
function StoryRunner:GetCallStackDepth()
    return #self.frames_
end

---@return string|nil line/choices/phone/document/modal
function StoryRunner:GetWaitingFor()
    return self.waitingFor_
end

--- 当前等待显示的台词（say/thought/narration/旧格式行）
---@return table|nil { type, speaker?, text }
function StoryRunner:GetCurrentLine()
    return self.currentLine_
end

--- 当前处理后的选项列表（已过滤可见性、已计算可用性）
---@return table[]|nil { id, text, enabled, goto, effects }
function StoryRunner:GetChoices()
    return self.processedChoices_
end

--- 最近一次事件
---@return table|nil
function StoryRunner:GetEvent()
    return self.lastEvent_
end

--- 当前暂停位置是否为状态跳转暂停指令（enter_state / return_to_host）
---@return boolean
function StoryRunner:IsAtStatePause()
    if not self.active_ then
        return false
    end
    local cmd = self.cmds_[self.cmdIndex_]
    return cmd ~= nil and (cmd.type == "enter_state" or cmd.type == "return_to_host")
end

-- ---------------------------------------------------------------------------
-- 执行循环
-- ---------------------------------------------------------------------------

--- 连续执行非阻塞指令，直到遇到需要玩家输入的指令或剧情结束。
---@return table|nil event
function StoryRunner:RunUntilBlock()
    local steps = 0
    while true do
        steps = steps + 1
        if steps > MAX_RUN_STEPS then
            self:FailStory("指令执行超过步数上限（疑似数据死循环），节点: "
                .. tostring(self.currentNodeId_))
            return self.lastEvent_
        end
        if not self.active_ then
            -- end / 错误指令已生成最终事件时直接返回，不要覆盖
            if self.lastEvent_ then
                return self.lastEvent_
            end
            self.lastEvent_ = self:MakeEvent({ type = "finished", mode = "state", state = "MAIN_MENU" })
            return self.lastEvent_
        end

        -- 当前节点指令耗尽：弹出调用栈返回调用位置，或结束剧情
        if self.cmdIndex_ > #self.cmds_ then
            if #self.frames_ > 0 then
                self:PopCallFrame()
            else
                -- 节点自然结束且无显式 end：返回来源状态（给出提示）
                print("[StoryRunner][WARN] 节点缺少显式 end 指令: " .. tostring(self.currentNodeId_))
                self:FinishStory(true)
                self.lastEvent_ = self:MakeEvent({
                    type = "finished", mode = "source",
                    state = self.sourceState_ or "MAIN_MENU",
                })
                return self.lastEvent_
            end
        else
            local cmd = self.cmds_[self.cmdIndex_]
            self.cmdIndex_ = self.cmdIndex_ + 1
            local blockEvent = self:ExecCommand(cmd)
            if blockEvent then
                self.lastEvent_ = self:MakeEvent(blockEvent)
                self:SyncToSession()
                return self.lastEvent_
            end
            if not self.active_ then
                -- FailStory / end / return_to_host 已产生事件
                return self.lastEvent_
            end
        end
    end
end

--- 弹出 call 帧，返回调用位置
function StoryRunner:PopCallFrame()
    local frame = table.remove(self.frames_)
    if not frame then
        return
    end
    print("[StoryRunner] return → " .. tostring(frame.node) .. " @" .. tostring(frame.index))
    self:LoadNode(frame.node, frame.index)
end

--- 为事件附加本轮积累的瞬时事件（toast/banner/checkpoint）
---@param event table
---@return table
function StoryRunner:MakeEvent(event)
    if #self.transients_ > 0 then
        event.transients = self.transients_
        self.transients_ = {}
    end
    return event
end

function StoryRunner:AddTransient(kind, text)
    self.transients_[#self.transients_ + 1] = { kind = kind, text = text }
end

--- 执行单条指令。返回阻塞事件 = 需要等待玩家；返回 nil = 立即继续。
---@param cmd table
---@return table|nil
function StoryRunner:ExecCommand(cmd)
    if type(cmd) ~= "table" or type(cmd.type) ~= "string" then
        self:FailStory("剧情指令格式错误（缺少 type）")
        return nil
    end
    local t = cmd.type

    if t == "say" or t == "thought" or t == "narration" or t == "display_line" then
        return self:ExecDisplayLine(cmd)
    elseif t == "choice" then
        return self:ExecChoice(cmd)
    elseif t == "set_flag" then
        return self:ExecSetFlag(cmd)
    elseif t == "condition" then
        return self:ExecCondition(cmd)
    elseif t == "goto" then
        return self:ExecGoto(cmd)
    elseif t == "call" then
        return self:ExecCall(cmd)
    elseif t == "return" then
        return self:ExecReturn()
    elseif t == "system_message" then
        return self:ExecSystemMessage(cmd)
    elseif t == "show_phone" then
        self.cmdIndex_ = self.cmdIndex_ - 1
        self.waitingFor_ = "phone"
        return { type = "phone", data = cmd }
    elseif t == "show_document" then
        self.cmdIndex_ = self.cmdIndex_ - 1
        self.waitingFor_ = "document"
        return { type = "document", data = cmd }
    elseif t == "checkpoint" then
        -- 检查点：此时下标已越过 checkpoint 指令 → 存档恢复后不会重复创建检查点
        self:SyncToSession()
        self.app:CreateCheckpoint()
        self:AddTransient("checkpoint")
        return nil
    elseif t == "enter_state" then
        return self:ExecEnterState(cmd)
    elseif t == "return_to_host" then
        return self:ExecReturnToHost(cmd)
    elseif t == "end" then
        return self:ExecEnd(cmd)
    else
        local custom = self.customCommands_[t]
        if custom then
            return custom(self, cmd)
        end
        if RESERVED_COMMANDS[t] then
            self:FailStory("预留演出指令尚未实现: " .. t
                .. "（制作指令与玩家文本分离，待演出系统接入）")
        else
            self:FailStory("未知剧情指令: " .. tostring(t))
        end
        return nil
    end
end

--- 显示一行玩家文本（阻塞等待推进）。
--- 阻塞时把下标回退到等待指令本身 → 存档保存的是「当前句的开始位置」。
---@param cmd table
---@return table
function StoryRunner:ExecDisplayLine(cmd)
    self.cmdIndex_ = self.cmdIndex_ - 1
    local lineType = cmd.lineType or cmd.type
    local line = {
        type = lineType,
        speaker = cmd.speaker,
        text = cmd.text or "",
    }
    if cmd.background then
        local session = self.app:GetSession()
        if session then
            session.currentBackgroundId = cmd.background
        end
    end
    -- 记入对话历史（只记录旁白/对白/内心独白；系统提示与内部指令不记录）
    local session = self.app:GetSession()
    if session and (lineType == "say" or lineType == "thought" or lineType == "narration"
        or lineType == "dialogue" or lineType == "monologue") then
        session:PushDialogueHistory(lineType, line.speaker, line.text)
    end
    self.currentLine_ = line
    self.waitingFor_ = "line"
    return { type = "line" }
end

--- 选项指令：按可见/可用条件处理后阻塞等待选择。
--- 下标保持在 choice 指令处 → 存档保存选项开始位置；提交后越过。
---@param cmd table
---@return table|nil
function StoryRunner:ExecChoice(cmd)
    self.cmdIndex_ = self.cmdIndex_ - 1
    local session = self.app:GetSession()
    local options = {}
    for _, opt in ipairs(cmd.options or {}) do
        if not opt.visibleIf or self:EvalCondition(opt.visibleIf, session) then
            local enabled = true
            if opt.enabledIf then
                enabled = self:EvalCondition(opt.enabledIf, session)
            end
            options[#options + 1] = {
                id = opt.id,
                text = opt.text or "选项",
                enabled = enabled,
                ["goto"] = opt["goto"],
                effects = opt.effects,
            }
        end
    end
    if #options == 0 then
        print("[StoryRunner][WARN] choice 指令没有可见选项，跳过")
        self.cmdIndex_ = self.cmdIndex_ + 1
        return nil
    end
    self.processedChoices_ = options
    self.pendingChoiceCmd_ = cmd
    self.waitingFor_ = "choices"
    return { type = "choices" }
end

---@param cmd table
---@return nil
function StoryRunner:ExecSetFlag(cmd)
    local session = self.app:GetSession()
    if session and cmd.key then
        local value = cmd.value
        if value == nil then
            value = true
        end
        session:SetFlagValue(cmd.key, value)
        print("[StoryRunner] set_flag " .. tostring(cmd.key) .. " = " .. tostring(value))
    end
    return nil
end

---@param cmd table
---@return nil
function StoryRunner:ExecCondition(cmd)
    local session = self.app:GetSession()
    local spec = {
        flag = cmd.flag,
        op = cmd.op or "exists",
        value = cmd.value,
    }
    local result = self:EvalCondition(spec, session)
    local target = result and cmd.then_goto or cmd.else_goto
    if result or cmd.else_goto then
        if not target then
            self:FailStory("condition 指令缺少跳转目标")
            return nil
        end
        print("[StoryRunner] condition " .. tostring(cmd.flag) .. " " .. tostring(cmd.op)
            .. " → " .. tostring(result) .. " → " .. tostring(target))
        self:LoadNode(target, 1)
    end
    return nil
end

---@param cmd table
---@return nil
function StoryRunner:ExecGoto(cmd)
    if not cmd.node then
        self:FailStory("goto 指令缺少 node 字段")
        return nil
    end
    print("[StoryRunner] goto → " .. tostring(cmd.node))
    self:LoadNode(cmd.node, 1)
    return nil
end

---@param cmd table
---@return nil
function StoryRunner:ExecCall(cmd)
    if not cmd.node then
        self:FailStory("call 指令缺少 node 字段")
        return nil
    end
    if not self:GetNode(cmd.node) then
        self:FailStory("call 目标节点不存在: " .. tostring(cmd.node))
        return nil
    end
    if #self.frames_ >= MAX_STACK_DEPTH then
        self:FailStory("call 调用栈超过深度上限（疑似递归）")
        return nil
    end
    -- 防止同一节点在调用栈中重复出现（无限递归）
    for _, frame in ipairs(self.frames_) do
        if frame.node == cmd.node then
            self:FailStory("call 递归检测到重复节点: " .. tostring(cmd.node))
            return nil
        end
    end
    -- 记录返回位置 = 当前节点的下一条指令
    self.frames_[#self.frames_ + 1] = {
        node = self.currentNodeId_,
        index = self.cmdIndex_,
    }
    print("[StoryRunner] call → " .. tostring(cmd.node) .. "（深度 " .. #self.frames_ .. "）")
    self:LoadNode(cmd.node, 1)
    return nil
end

---@return nil
function StoryRunner:ExecReturn()
    if #self.frames_ == 0 then
        print("[StoryRunner][WARN] return 指令但没有调用栈，按结束处理")
        self:FinishStory(true)
        self.lastEvent_ = self:MakeEvent({
            type = "finished", mode = "source",
            state = self.sourceState_ or "MAIN_MENU",
        })
        self.active_ = false
        return nil
    end
    -- 交还给 RunUntilBlock 的节点耗尽分支统一弹栈
    self.cmdIndex_ = #self.cmds_ + 1
    return nil
end

---@param cmd table
---@return table|nil
function StoryRunner:ExecSystemMessage(cmd)
    local mode = cmd.mode or "toast"
    if mode == "toast" then
        self:AddTransient("toast", cmd.text or "")
        return nil
    elseif mode == "banner" then
        self:AddTransient("banner", cmd.text or "")
        return nil
    elseif mode == "modal" then
        self.cmdIndex_ = self.cmdIndex_ - 1
        self.waitingFor_ = "modal"
        return { type = "system_message", mode = "modal", text = cmd.text or "" }
    end
    self:FailStory("system_message 未知 mode: " .. tostring(mode))
    return nil
end

---@param cmd table
---@return table|nil
function StoryRunner:ExecEnterState(cmd)
    if not cmd.state then
        self:FailStory("enter_state 指令缺少 state 字段")
        return nil
    end
    -- terminal = true（旧格式 enterState 语义）：结束剧情并切换状态，不暂停。
    -- cmd.node 可选：进入目标状态后要播放的剧情节点（探索→STORY 完整流程）。
    if cmd.terminal then
        self:FinishStory(true)
        self.lastEvent_ = self:MakeEvent({
            type = "enterState",
            state = cmd.state,
            terminal = true,
            node = cmd.node,
        })
        return nil
    end
    -- 下标回退到 enter_state 指令处：外层恢复点 = 下一条指令
    self.cmdIndex_ = self.cmdIndex_ - 1
    local session = self.app:GetSession()
    if session then
        session.storyPausedAfterEnter = true
        session.storyPausedInState = cmd.state
    end
    -- 持久化外层剧情恢复点（enter_state 的下一条指令）
    self:ParkOuterStory()
    self:SyncToSession()
    self.paused_ = true
    self.waitingFor_ = nil
    print("[StoryRunner] enter_state → " .. tostring(cmd.state) .. "（剧情暂停，外层恢复点已记录）")
    return { type = "enterState", state = cmd.state }
end

--- return_to_host：旧格式 startInvestigation 的编译产物（不在新数据中使用）。
--- 结束当前剧情并返回宿主状态（调查剧情回调查状态，不写死具体状态）。
---@param cmd table
---@return table|nil
function StoryRunner:ExecReturnToHost(cmd)
    local state = cmd.state or self.sourceState_ or "MAIN_MENU"
    self:FinishStory(true)
    self.lastEvent_ = self:MakeEvent({ type = "enterState", state = state, terminal = true })
    return nil
end

--- end 指令：必须显式指定去向（返回来源 / 进入状态 / 进入剧情节点）
---@param cmd table
---@return table|nil
function StoryRunner:ExecEnd(cmd)
    local mode = cmd.mode
    if mode == "source" then
        local target = self.sourceState_ or "MAIN_MENU"
        self:FinishStory(true)
        self.lastEvent_ = self:MakeEvent({ type = "finished", mode = "source", state = target })
        return nil
    elseif mode == "state" then
        if not cmd.state then
            self:FailStory("end state 缺少 state 字段")
            return nil
        end
        self:FinishStory(true)
        self.lastEvent_ = self:MakeEvent({ type = "finished", mode = "state", state = cmd.state })
        return nil
    elseif mode == "node" then
        if not cmd.node then
            self:FailStory("end node 缺少 node 字段")
            return nil
        end
        self.frames_ = {}
        self:LoadNode(cmd.node, 1)
        return nil
    end
    self:FailStory("end 指令必须显式指定 mode = source / state / node")
    return nil
end

-- ---------------------------------------------------------------------------
-- 玩家输入入口
-- ---------------------------------------------------------------------------

--- 推进到下一条指令（仅在等待台词推进时有效；暂停/选择/覆盖层期间无效）。
--- 每次调用只消费一条等待指令，配合逐字显示与输入冷却防止连跳多句。
---@return table|nil event
function StoryRunner:Advance()
    if self.finished_ then
        self.lastEvent_ = self:MakeEvent({
            type = "finished", mode = "source",
            state = self.sourceState_ or "MAIN_MENU",
        })
        return self.lastEvent_
    end
    if self.paused_ or self.waitingFor_ ~= "line" then
        -- 打开选项/手机/文档/模态框时，普通继续输入暂停
        return self.lastEvent_ or { type = "line" }
    end
    self.waitingFor_ = nil
    self.currentLine_ = nil
    self.suppressSync_ = false -- auto_reload 后的首次合法推进：恢复同步
    self.cmdIndex_ = self.cmdIndex_ + 1 -- 越过等待中的台词指令
    self.lastEvent_ = self:RunUntilBlock()
    return self.lastEvent_
end

--- 提交选择（同一选择只能提交一次：提交后立即清除等待态）。
---@param displayIndex number 1-based，对应 GetChoices() 的处理后列表
---@return table|nil event
function StoryRunner:SelectChoice(displayIndex)
    if self.paused_ or self.waitingFor_ ~= "choices" or not self.processedChoices_ then
        if InputDebug.IsEnabled() then
            InputDebug.Log("SelectChoice 被拒绝 paused=%s waiting=%s 有选项=%s",
                tostring(self.paused_), tostring(self.waitingFor_),
                tostring(self.processedChoices_ ~= nil))
        end
        return self.lastEvent_ or {
            type = "finished", mode = "source",
            state = self.sourceState_ or "MAIN_MENU",
        }
    end
    ---@type integer
    local idx = math.floor(displayIndex)
    local option = self.processedChoices_[idx]
    if not option then
        print("[StoryRunner][WARN] 选择下标无效: " .. tostring(displayIndex))
        return self.lastEvent_
    end
    if not option.enabled then
        print("[StoryRunner][WARN] 选项当前不可选择: " .. tostring(option.text))
        return self.lastEvent_
    end
    if InputDebug.IsEnabled() then
        InputDebug.Log("SelectChoice 提交 idx=%d id=%s 节点=%s cmdIndex=%d 目标=%s",
            idx, tostring(option.id), tostring(self.currentNodeId_),
            self.cmdIndex_, tostring(option["goto"]))
    end
    -- 立即清场：防止重复提交
    self.waitingFor_ = nil
    self.processedChoices_ = nil
    self.pendingChoiceCmd_ = nil
    self.suppressSync_ = false -- auto_reload 后的首次合法选择：恢复同步
    self.cmdIndex_ = self.cmdIndex_ + 1 -- 越过 choice 指令（读档不重复结算效果）

    -- 执行选项效果
    local session = self.app:GetSession()
    for _, effect in ipairs(option.effects or {}) do
        if effect.type == "set_flag" and session then
            local value = effect.value
            if value == nil then
                value = true
            end
            session:SetFlagValue(effect.key, value)
            print("[StoryRunner] 选项效果 set_flag " .. tostring(effect.key) .. " = " .. tostring(value))
        else
            print("[StoryRunner][WARN] 未知选项效果类型: " .. tostring(effect.type))
        end
    end

    if option["goto"] then
        local ok = self:LoadNode(option["goto"], 1)
        if not ok then
            return self.lastEvent_
        end
    end
    self.lastEvent_ = self:RunUntilBlock()
    return self.lastEvent_
end

--- 关闭/确认覆盖层（手机消息、文档、系统模态框）后继续剧情。
---@return table|nil event
function StoryRunner:ConfirmOverlay()
    if self.paused_ then
        return self.lastEvent_ or { type = "line" }
    end
    local w = self.waitingFor_
    if w ~= "phone" and w ~= "document" and w ~= "modal" then
        return self.lastEvent_ or { type = "line" }
    end
    self.waitingFor_ = nil
    self.suppressSync_ = false -- auto_reload 后的首次合法确认：恢复同步
    self.cmdIndex_ = self.cmdIndex_ + 1 -- 越过等待中的覆盖层指令
    self.lastEvent_ = self:RunUntilBlock()
    return self.lastEvent_
end

--- 暂停剧情执行（打开对话历史等界面时调用）
function StoryRunner:Pause()
    if self.active_ then
        self.paused_ = true
    end
end

--- 恢复剧情执行
function StoryRunner:Resume()
    self.paused_ = false
end

-- ---------------------------------------------------------------------------
-- 条件求值（不在剧情数据中执行任意 Lua 代码）
-- ---------------------------------------------------------------------------

--- 求值条件说明 { flag, op, value }，或复合条件 { all = { spec... } } / { any = { spec... } }。
--- op: exists / not_exists / is_true / is_false / eq / ne / lt / gt / le / ge（缺省 exists）
--- all/any：子条件列表逐项递归求值（topic_menu「全部问完才可结束」门控用 all）。
---@param spec table
---@param session GameSession|nil
---@return boolean
function StoryRunner:EvalCondition(spec, session)
    if type(spec) ~= "table" then
        return false
    end
    if type(spec.all) == "table" then
        for _, sub in ipairs(spec.all) do
            if not self:EvalCondition(sub, session) then
                return false
            end
        end
        return true
    end
    if type(spec.any) == "table" then
        for _, sub in ipairs(spec.any) do
            if self:EvalCondition(sub, session) then
                return true
            end
        end
        return false
    end
    if not spec.flag then
        return false
    end
    local value = session and session:GetFlagValue(spec.flag) or nil
    local op = spec.op or "exists"
    if op == "exists" then
        return value ~= nil
    elseif op == "not_exists" then
        -- 未设置或显式 false 均视为「不存在」（topic_menu 选项显隐用：未问=可见）
        return value == nil or value == false
    elseif op == "is_true" then
        return value == true
    elseif op == "is_false" then
        return value == false
    elseif op == "eq" then
        return value == spec.value
    elseif op == "ne" then
        return value ~= spec.value
    elseif op == "lt" or op == "gt" or op == "le" or op == "ge" then
        if type(value) ~= "number" or type(spec.value) ~= "number" then
            return false
        end
        if op == "lt" then return value < spec.value end
        if op == "gt" then return value > spec.value end
        if op == "le" then return value <= spec.value end
        return value >= spec.value
    end
    print("[StoryRunner][WARN] 未知条件 op: " .. tostring(op))
    return false
end

-- ---------------------------------------------------------------------------
-- 存档同步
-- ---------------------------------------------------------------------------

--- 把剧情运行时进度写回 GameSession（只写稳定数据，在阻塞点/存档前调用）。
--- 保存位置 = 当前等待玩家指令的开始位置；读档后重新完整显示当前句。
--- call/return 调用栈持久化在 storyCallStack 字段。
function StoryRunner:SyncToSession()
    -- 🔴 auto_reload（死亡回退）执行 LoadGame 后，本实例已「被取代」：app 指向新
    -- 会话/新 runner，旧实例的阻塞返回仍会触发一次 SyncToSession，若不屏蔽会把
    -- 旧节点/旧指令下标写进新会话，破坏恢复状态。Reset 时清除。
    if self.suppressSync_ then
        return
    end
    local session = self.app:GetSession()
    if not session then
        return
    end
    session.currentStoryNode = self.currentNodeId_
    -- call/return 调用栈序列化
    if #self.frames_ > 0 then
        local frames = {}
        for _, f in ipairs(self.frames_) do
            frames[#frames + 1] = { node = f.node, index = f.index }
        end
        session.storyCallStack = frames
    else
        session.storyCallStack = nil
    end
    if self.active_ then
        session.currentCommandIndex = self.cmdIndex_
        session.storySourceState = self.sourceState_
        session.pendingStoryUI = self.waitingFor_ and WAIT_UI[self.waitingFor_] or nil
    else
        session.currentCommandIndex = nil
        session.pendingStoryUI = nil
    end
end

return StoryRunner
