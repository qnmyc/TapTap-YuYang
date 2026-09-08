-- ============================================================================
-- StateStack：统一游戏状态栈
-- 职责：注册状态、Push / Pop / Replace / ResetTo、进入/退出/暂停/恢复、
--       输入归属（键盘与触摸只转发给栈顶状态）、状态栈异常保护。
-- 防重入：转换进行中（transitioning）时的新操作进入待处理队列，
--         防止连续快速点击导致重复切换。
--
-- 层级约定：
--   IN_GAME 是「游戏是否在进行」的上位状态，本身不写存档、不接收输入。
--   STORY / INVESTIGATION / EXPLORATION / BATTLE 是 IN_GAME 的子状态；
--   REASONING 是从功能菜单压入的覆盖层，不改写当前玩法与存档恢复点。
--   进入任一玩法子状态时自动确保栈底是 IN_GAME；退出到 BOOT/MAIN_MENU 时自动拆掉。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Display = require("Core/Display")
local InputDebug = require("Core/InputDebug")

local StateStack = {}
StateStack.__index = StateStack
---@class StateStack
-- 需要写回 GameSession.currentState 的状态（可被读档恢复的玩法子状态）
StateStack.GAMEPLAY_STATES = {
    STORY = true,
    INVESTIGATION = true,
    EXPLORATION = true,
    BATTLE = true,
}

-- 「游戏进行中」上位状态：只判定是否在局内，不写 currentState
StateStack.IN_GAME_ID = "IN_GAME"

-- 流程状态：进入它们时必须退出 IN_GAME
StateStack.FLOW_STATES = {
    BOOT = true,
    MAIN_MENU = true,
    TO_BE_CONTINUED = true,
}

---@param app table
---@return table
function StateStack.New(app)
    local self = setmetatable({}, StateStack)
    self.app = app
    self.registry_ = {}       -- id → state
    self.stack_ = {}          -- 状态栈（栈顶为活动状态）
    self.transitioning_ = false
    self.pendingOps_ = {}
    self.pointerListenerId_ = nil
    self:InitInput()
    return self
end

--- 全局触摸/鼠标监听：只把安全画面内的坐标转发给栈顶状态
function StateStack:InitInput()
    self.pointerListenerId_ = UI.Input.On("PointerDown", function(event)
        self:OnGlobalPointerDown(event.x, event.y)
    end)
end

--- 清理：取消监听并逐层退出所有状态
function StateStack:Shutdown()
    if self.pointerListenerId_ then
        UI.Input.Off("PointerDown", self.pointerListenerId_)
        self.pointerListenerId_ = nil
    end
    while #self.stack_ > 0 do
        local top = table.remove(self.stack_)
        top:OnExit()
    end
end

-- ---------------------------------------------------------------------------
-- 注册与查询
-- ---------------------------------------------------------------------------

---@param id string
---@param state table
function StateStack:RegisterState(id, state)
    if self.registry_[id] then
        log:Write(LOG_WARNING, "StateStack: 状态已注册，忽略重复: " .. id)
        return
    end
    state.stateId = id
    state.app = self.app
    self.registry_[id] = state
end

---@param id string
---@return table|nil
function StateStack:GetState(id)
    return self.registry_[id]
end

--- 当前活动状态（栈顶）
---@return table|nil
function StateStack:GetActiveState()
    return self.stack_[#self.stack_]
end

--- 当前玩法子状态（跳过 IN_GAME 与覆盖层）
---@return table|nil
function StateStack:GetGameplayState()
    for i = #self.stack_, 1, -1 do
        local state = self.stack_[i]
        if StateStack.GAMEPLAY_STATES[state.stateId] then
            return state
        end
    end
    return nil
end

--- 游戏是否正在进行（栈中存在 IN_GAME）
---@return boolean
function StateStack:IsInGame()
    for _, state in ipairs(self.stack_) do
        if state.stateId == StateStack.IN_GAME_ID then
            return true
        end
    end
    return false
end

---@return number
function StateStack:GetCount()
    return #self.stack_
end

---@param id string
---@return boolean
function StateStack:IsActive(id)
    local top = self:GetActiveState()
    return top ~= nil and top.stateId == id
end

-- ---------------------------------------------------------------------------
-- 操作请求（带防重入队列）
-- ---------------------------------------------------------------------------

--- 压入新状态（覆盖在当前状态之上，当前状态暂停）
---@param id string
---@param params table|nil
function StateStack:PushState(id, params)
    self:EnqueueOp({ op = "push", id = id, params = params })
end

--- 弹出栈顶状态（恢复其下的状态）
function StateStack:PopState()
    self:EnqueueOp({ op = "pop" })
end

--- 替换栈顶状态（完整状态切换，如 BOOT → MAIN_MENU → STORY）
---@param id string
---@param params table|nil
function StateStack:ReplaceState(id, params)
    self:EnqueueOp({ op = "replace", id = id, params = params })
end

--- 清空整个栈并进入指定状态（如：退出到主菜单、读档恢复）
---@param id string
---@param params table|nil
function StateStack:ResetTo(id, params)
    self:EnqueueOp({ op = "reset", id = id, params = params })
end

function StateStack:EnqueueOp(op)
    if self.transitioning_ then
        table.insert(self.pendingOps_, op)
        return
    end
    self:ExecuteOp(op)
end

function StateStack:ExecuteOp(op)
    self.transitioning_ = true
    local ok, err = pcall(function()
        if op.op == "push" then
            self:DoPush(op.id, op.params)
        elseif op.op == "pop" then
            self:DoPop()
        elseif op.op == "replace" then
            self:DoReplace(op.id, op.params)
        elseif op.op == "reset" then
            self:DoReset(op.id, op.params)
        end
    end)
    self.transitioning_ = false
    if not ok then
        log:Write(LOG_ERROR, "StateStack: 状态操作失败 op=" .. tostring(op.op) .. " err=" .. tostring(err))
        -- print 会写入 player-debug 日志（log:Write 在 Web 预览不可见），便于定位
        print("[StateStack][ERROR] 状态操作失败 op=" .. tostring(op.op) .. " err=" .. tostring(err))
        if debug and debug.traceback then
            print(debug.traceback("", 2))
        end
    end
    -- 转换期间产生的操作排队处理
    while #self.pendingOps_ > 0 do
        local ops = self.pendingOps_
        self.pendingOps_ = {}
        for _, pending in ipairs(ops) do
            self:ExecuteOp(pending)
        end
    end
end

-- ---------------------------------------------------------------------------
-- 状态转换
-- ---------------------------------------------------------------------------

function StateStack:DoPush(id, params)
    local state = self.registry_[id]
    if not state then
        log:Write(LOG_ERROR, "StateStack: 未注册状态: " .. tostring(id))
        return
    end
    if id == StateStack.IN_GAME_ID then
        log:Write(LOG_WARNING, "StateStack: IN_GAME 不能直接 Push，请进入玩法子状态")
        return
    end
    if StateStack.GAMEPLAY_STATES[id] then
        self:EnsureInGame(true)
    end
    local top = self:GetActiveState()
    if top then
        top:OnPause()
    end
    table.insert(self.stack_, state)
    print("[StateStack] Push → " .. id)
    state:OnEnter(params)
    self:UpdateSessionCurrentState(state)
end

function StateStack:DoPop()
    if #self.stack_ <= 1 then
        log:Write(LOG_WARNING, "StateStack: 栈底状态不允许 Pop")
        return
    end
    local top = table.remove(self.stack_)
    print("[StateStack] Pop ← " .. top.stateId)
    top:OnExit()
    local newTop = self:GetActiveState()
    if newTop then
        newTop:OnResume()
    end
end

function StateStack:DoReplace(id, params)
    local state = self.registry_[id]
    if not state then
        log:Write(LOG_ERROR, "StateStack: 未注册状态: " .. tostring(id))
        return
    end
    if id == StateStack.IN_GAME_ID then
        log:Write(LOG_WARNING, "StateStack: IN_GAME 不能直接 Replace，请进入玩法子状态")
        return
    end
    if StateStack.GAMEPLAY_STATES[id] then
        self:ReplaceGameplay(state, params)
        return
    end
    if StateStack.FLOW_STATES[id] then
        self:DoReset(id, params)
        return
    end
    if #self.stack_ > 0 then
        local top = table.remove(self.stack_)
        top:OnExit()
    end
    table.insert(self.stack_, state)
    print("[StateStack] Replace → " .. id)
    state:OnEnter(params)
    self:UpdateSessionCurrentState(state)
end

function StateStack:DoReset(id, params)
    local state = self.registry_[id]
    if not state then
        log:Write(LOG_ERROR, "StateStack: 未注册状态: " .. tostring(id))
        return
    end
    if id == StateStack.IN_GAME_ID then
        log:Write(LOG_WARNING, "StateStack: IN_GAME 不能直接 ResetTo，请进入玩法子状态")
        return
    end
    while #self.stack_ > 0 do
        local top = table.remove(self.stack_)
        top:OnExit()
    end
    if StateStack.GAMEPLAY_STATES[id] then
        self:PushInGame()
    end
    table.insert(self.stack_, state)
    print("[StateStack] Reset → " .. id)
    state:OnEnter(params)
    self:UpdateSessionCurrentState(state)
end

--- 确保栈中存在 IN_GAME。
--- fromMenu=true 时先退出 BOOT/MAIN_MENU，避免菜单被压在局内下面。
---@param fromMenu boolean|nil
function StateStack:EnsureInGame(fromMenu)
    if fromMenu then
        self:ExitFlowStates()
    end
    if self:IsInGame() then
        return
    end
    self:PushInGame()
end

--- 退出 BOOT / MAIN_MENU 这类流程状态（进入局内前调用）
function StateStack:ExitFlowStates()
    while #self.stack_ > 0 do
        local top = self.stack_[#self.stack_]
        if not StateStack.FLOW_STATES[top.stateId] then
            break
        end
        table.remove(self.stack_)
        print("[StateStack] Exit flow ← " .. top.stateId)
        top:OnExit()
    end
end

function StateStack:PushInGame()
    local inGame = self.registry_[StateStack.IN_GAME_ID]
    if not inGame then
        log:Write(LOG_ERROR, "StateStack: 未注册状态: " .. StateStack.IN_GAME_ID)
        return
    end
    table.insert(self.stack_, inGame)
    print("[StateStack] Enter IN_GAME")
    inGame:OnEnter(nil)
end

--- 在 IN_GAME 内替换玩法子状态，保留暂停/存读档覆盖层
function StateStack:ReplaceGameplay(state, params)
    self:EnsureInGame(true)
    local overlayStack = {}
    while #self.stack_ > 0 do
        local top = self.stack_[#self.stack_]
        if top.stateId == StateStack.IN_GAME_ID then
            break
        end
        if top.isOverlay then
            table.insert(overlayStack, 1, table.remove(self.stack_))
        else
            table.remove(self.stack_):OnExit()
        end
    end
    table.insert(self.stack_, state)
    print("[StateStack] ReplaceGameplay → " .. state.stateId)
    state:OnEnter(params)
    self:UpdateSessionCurrentState(state)
    for _, overlay in ipairs(overlayStack) do
        table.insert(self.stack_, overlay)
    end
end

--- 玩法子状态切换时写回 GameSession.currentState
--- IN_GAME / 覆盖层 / 主菜单不写 currentState
function StateStack:UpdateSessionCurrentState(state)
    local session = self.app:GetSession()
    if session and not state.isOverlay and StateStack.GAMEPLAY_STATES[state.stateId] then
        session.currentState = state.stateId
    end
end

-- ---------------------------------------------------------------------------
-- 输入归属：只转发给栈顶活动状态
-- ---------------------------------------------------------------------------

---@param dt number
function StateStack:Update(dt)
    local top = self:GetActiveState()
    if top and top.OnUpdate then
        top:OnUpdate(dt)
    end
end

---@param key number
function StateStack:OnGlobalKeyDown(key)
    if self.transitioning_ then
        return
    end
    local top = self:GetActiveState()
    if top and top.OnKeyDown then
        top:OnKeyDown(key)
    end
end

---@param x number 屏幕像素（引擎原始坐标，UI 库在 widget hit-test 前会
---              按 UI.GetScale() 归一化为基准像素；本手动命中路径同样归一化）
---@param y number 屏幕像素
function StateStack:OnGlobalPointerDown(x, y)
    if self.transitioning_ then
        return
    end
    local rawX, rawY = x, y
    -- 引擎上报的是「屏幕像素」，而安全画面矩形 / Yoga 布局矩形都是「基准像素」
    --（基准 = 屏幕像素 / UI.GetScale()）。UI 库自身在 UI.HandlePointerDown 内
    -- 用 event.x / scale_ 归一化后再做 widget hit-test；StateStack 的全局监听
    -- 在归一化之前收到原始坐标，必须用同一除数归一化，否则 UI.GetScale()≠1
    --（移动端 DPR>1 / 密度自适应窗口）时：安全区过滤把物理坐标当基准坐标拒绝，
    -- 手动命中（CollectClickable + GetAbsoluteLayout）也全部偏移 → 选项/按钮
    -- 显示正常但点击全部落空。
    local scale = UI.GetScale()
    if scale and scale > 0 and scale ~= 1 then
        x = x / scale
        y = y / scale
    end
    -- 黑色留边区域不响应游戏交互
    if not Display.IsPointInSafeArea(x, y) then
        if InputDebug.IsEnabled() then
            InputDebug.Log("PointerDown 安全区外，拒绝 raw=(%s,%s) base=(%s,%s) scale=%s",
                rawX, rawY, x, y, tostring(scale))
        end
        return
    end
    local top = self:GetActiveState()
    if top and top.OnPointerDown then
        local safeX, safeY = Display.ToSafeLocal(x, y)
        if InputDebug.IsEnabled() then
            InputDebug.Log("PointerDown raw=(%s,%s) → base=(%s,%s) safe=(%s,%s) scale=%s 栈顶=%s",
                rawX, rawY, x, y, safeX, safeY, tostring(scale), top.stateId or "nil")
        end
        top:OnPointerDown(x, y, safeX, safeY)
    end
end

return StateStack
