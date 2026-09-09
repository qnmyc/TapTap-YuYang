-- ============================================================================
-- YinYangSystem：阴阳眼能力系统（数据与规则，无 UI）
-- 定位：阴阳眼不是独立顶层 GameState，而是 EXPLORATION 内部的可切换能力模式
--       （NORMAL / YINYANG），本模块只负责：
--   1. 开启/关闭状态机（含失败原因与变更事件广播）
--   2. SP 持续消耗（统一配置，不在界面/控制器硬编码；SP 即文案中的灵力/精神力）
--   3. 场景对象显隐类型注册与统一刷新（不写死任何具体剧情对象）
--   4. 场景可用性（剧情命令可禁止当前场景使用阴阳眼）
-- 依赖：GameSession（SP 真实数据，只通过 SetSp 修改，状态条由现有
--       StatusBarsView 每帧只读刷新，本系统不碰读条宽度）、UI.Toast（提示）。
-- 生命周期约定（宿主状态驱动，避免重复订阅 Update / 多份消耗）：
--   - 消耗由当前玩法状态在自己的 OnUpdate 中调用 Update(dt)（状态栈只更新栈顶，
--     覆盖层 PAUSE/SAVE_LOAD/SETTINGS 压入时自动停耗，返回后自动继续）。
--   - 对话暂停由宿主调用 SetConsumptionPaused(true/false)。
--   - 离开玩法状态 / 切场景 / 回主菜单 / 读档 → 宿主调用 Disable/ResetForSession。
-- 预留：INVESTIGATION 等其他状态未来接入时，只需同样调用 Update 与监听变更。
-- ============================================================================

local UI = require("urhox-libs/UI")

local YinYangSystem = {}
YinYangSystem.__index = YinYangSystem
---@class YinYangSystem

-- ---------------------------------------------------------------------------
-- 统一配置（SP 消耗速度的唯一出处，界面与控制器不得硬编码）
-- ---------------------------------------------------------------------------
YinYangSystem.CONFIG = {
    -- 开启期间每秒消耗 2 点 SP，满值可持续约 50 秒。
    spCostPerSecond = 2,
    -- SP 低于等于该值时不允许开启（暂定 0：SP>0 即可开启，无最低门槛）
    minSpToEnable = 0,
    -- SP 耗尽 / 不足时的提示文案
    depletedToastText = "精神力不足",
    -- 场景不可用时的提示文案
    unavailableToastText = "当前场景无法使用阴阳眼",
}

-- 场景对象显隐类型
YinYangSystem.VIS_NORMAL = "NORMAL"                 -- 始终可见
YinYangSystem.VIS_YINYANG_ONLY = "YINYANG_ONLY"     -- 仅阴阳眼开启时可见
YinYangSystem.VIS_NORMAL_ONLY = "NORMAL_ONLY"       -- 仅普通状态可见（开启时隐藏）
YinYangSystem.VIS_BOTH_DIFFERENT = "BOTH_DIFFERENT" -- 两种状态都可见，允许切换表现

-- 状态变更原因（OnYinYangChanged 的 reason）
YinYangSystem.REASON = {
    PLAYER_TOGGLE = "PLAYER_TOGGLE",         -- 玩家点击开关
    SP_DEPLETED = "SP_DEPLETED",             -- SP 耗尽自动关闭
    LEAVE_EXPLORATION = "LEAVE_EXPLORATION", -- 离开探索（切状态/回主菜单/进战斗）
    SCENE_CHANGE = "SCENE_CHANGE",           -- 切换场景
    LOAD_GAME = "LOAD_GAME",                 -- 读档（瞬时状态不恢复）
    NEW_GAME = "NEW_GAME",                   -- 新游戏
    STORY = "STORY",                         -- 剧情命令强制
}

---@param app GameApp
---@return YinYangSystem
function YinYangSystem.New(app)
    local self = setmetatable({}, YinYangSystem)
    self.app = app
    self.active_ = false          -- 阴阳眼是否开启
    self.available_ = true        -- 当前场景是否允许玩家主动使用
    self.consumptionPaused_ = false -- 对话等宿主级暂停（开启标记保留，只停消耗）
    self.depletedToasted_ = false -- SP 耗尽提示只播一次（SP 恢复后复位）
    ---@type string|nil 最近一次变更原因（调试/测试用）
    self.lastReason_ = nil
    ---@type table[] 注册对象 { object, mode, visible }
    self.objects_ = {}
    ---@type function[] 变更监听 fn(active, reason)
    self.listeners_ = {}
    return self
end

-- ---------------------------------------------------------------------------
-- 状态查询
-- ---------------------------------------------------------------------------

---@return boolean
function YinYangSystem:IsActive()
    return self.active_
end

-- 规格别名（为后续 INVESTIGATION 等接入保留直观命名）
---@return boolean
function YinYangSystem:IsYinYangActive()
    return self.active_
end

---@return boolean
function YinYangSystem:IsAvailable()
    return self.available_
end

---@return string|nil
function YinYangSystem:GetLastReason()
    return self.lastReason_
end

-- ---------------------------------------------------------------------------
-- 开关控制
-- ---------------------------------------------------------------------------

--- 场景可用性（剧情命令 set_yinyang_available 使用）。
--- 变为不可用时若正在开启则强制关闭。
---@param available boolean
---@param reason string|nil
function YinYangSystem:SetAvailable(available, reason)
    self.available_ = available ~= false
    print("[YinYang] 场景可用性 → " .. tostring(self.available_))
    if not self.available_ and self.active_ then
        self:Disable(reason or YinYangSystem.REASON.STORY)
    end
end

--- 尝试开启阴阳眼。
---@param reason string|nil
---@return boolean ok
---@return string|nil failReason "unavailable" | "no_sp"
function YinYangSystem:TryEnable(reason)
    if self.active_ then
        return true
    end
    if not self.available_ then
        UI.Toast.Show(YinYangSystem.CONFIG.unavailableToastText, { type = "info", duration = 1.5 })
        return false, "unavailable"
    end
    local session = self.app:GetSession()
    local sp = session and session.sp or 0
    if sp <= YinYangSystem.CONFIG.minSpToEnable then
        UI.Toast.Show(YinYangSystem.CONFIG.depletedToastText, { type = "warning", duration = 2.0 })
        return false, "no_sp"
    end
    self.active_ = true
    self.depletedToasted_ = false
    print("[YinYang] 开启（reason=" .. tostring(reason or "UNKNOWN") .. " SP=" .. tostring(sp) .. "）")
    self:NotifyChange(reason or YinYangSystem.REASON.PLAYER_TOGGLE)
    return true
end

--- 关闭阴阳眼（未开启时为无副作用空操作）。
---@param reason string|nil
function YinYangSystem:Disable(reason)
    if not self.active_ then
        return
    end
    self.active_ = false
    print("[YinYang] 关闭（reason=" .. tostring(reason or "UNKNOWN") .. "）")
    self:NotifyChange(reason or YinYangSystem.REASON.PLAYER_TOGGLE)
end

--- 玩家切换：开 → 关 / 关 → 尝试开。
---@return boolean 切换后的开启状态
function YinYangSystem:Toggle()
    if self.active_ then
        self:Disable(YinYangSystem.REASON.PLAYER_TOGGLE)
    else
        self:TryEnable(YinYangSystem.REASON.PLAYER_TOGGLE)
    end
    return self.active_
end

-- 规格别名（名称按现有代码规范保留两套，指向同一实现）
YinYangSystem.TryEnableYinYang = YinYangSystem.TryEnable
YinYangSystem.DisableYinYang = YinYangSystem.Disable
YinYangSystem.ToggleYinYang = YinYangSystem.Toggle

--- 会话级重置（新游戏 / 读档）：瞬时开启状态不恢复，可用性复位，不弹提示。
--- 已通过阴阳眼获得的永久线索 / 剧情变量在 GameSession 中正常存档，不受影响。
---@param reason string|nil
function YinYangSystem:ResetForSession(reason)
    local wasActive = self.active_
    self.active_ = false
    self.available_ = true
    self.consumptionPaused_ = false
    self.depletedToasted_ = false
    if wasActive then
        print("[YinYang] 会话重置，强制关闭（reason=" .. tostring(reason) .. "）")
    end
    self:SyncFlag()
    self:ApplyToAllObjects()
    if wasActive then
        self:NotifyChange(reason or YinYangSystem.REASON.LOAD_GAME)
    end
end

-- ---------------------------------------------------------------------------
-- SP 消耗（仅宿主玩法状态在自己的 OnUpdate 中调用；覆盖层期间不会被调用）
-- ---------------------------------------------------------------------------

--- 宿主级暂停开关（预留接口，供 INVESTIGATION 等未来宿主使用）：
--- 保留开启标记，只暂停消耗，宿主恢复后继续。
--- ⚠️ 语义（v0.17.1）：EXPLORATION 内嵌对话播放时不暂停——开启即在探索中
---    稳定扣除；暂停仅由宿主显式调用（或覆盖层期间 OnUpdate 不被驱动而自然停耗）。
---@param paused boolean
function YinYangSystem:SetConsumptionPaused(paused)
    self.consumptionPaused_ = paused == true
end

---@return boolean
function YinYangSystem:IsConsumptionPaused()
    return self.consumptionPaused_
end

---@param dt number
function YinYangSystem:Update(dt)
    if not self.active_ then
        return
    end
    if self.consumptionPaused_ then
        return
    end
    local session = self.app:GetSession()
    if not session then
        return
    end
    -- SP 恢复（调试/正式回复手段）后允许再次触发耗尽提示
    if session.sp > 0 then
        self.depletedToasted_ = false
    end
    session:SetSp(session.sp - YinYangSystem.CONFIG.spCostPerSecond * dt)
    if session.sp <= 0 then
        -- SP 耗尽：自动关闭 + 不允许继续开启（TryEnable 检查）+ 提示一次
        if not self.depletedToasted_ then
            self.depletedToasted_ = true
            UI.Toast.Show(YinYangSystem.CONFIG.depletedToastText, { type = "warning", duration = 2.0 })
        end
        print("[YinYang] SP 耗尽，自动关闭")
        self:Disable(YinYangSystem.REASON.SP_DEPLETED)
    end
end

-- ---------------------------------------------------------------------------
-- 对象显隐注册（场景对象声明显隐类型；状态改变时系统统一通知刷新）
-- ---------------------------------------------------------------------------

--- 注册一个受阴阳眼显隐控制的场景对象。
--- object 为任意表，可选字段：
---   widget            Widget，系统自动 SetVisible(visible)
---   OnYinYangChanged  fun(self, visible, active)，自定义刷新
---                     （BOTH_DIFFERENT 用它切换外观；隐藏对象同时禁止交互由宿主保证）
---@param object table
---@param visibilityMode string YinYangSystem.VIS_*
---@return table|nil entry
function YinYangSystem:RegisterYinYangObject(object, visibilityMode)
    if type(object) ~= "table" then
        print("[YinYang][WARN] 注册对象不是 table，已忽略")
        return nil
    end
    -- 幂等：重复注册只更新模式
    for _, entry in ipairs(self.objects_) do
        if entry.object == object then
            entry.mode = visibilityMode
            self:ApplyToEntry(entry)
            return entry
        end
    end
    local entry = { object = object, mode = visibilityMode, visible = true }
    self.objects_[#self.objects_ + 1] = entry
    self:ApplyToEntry(entry)
    return entry
end

---@param object table
function YinYangSystem:UnregisterYinYangObject(object)
    for i, entry in ipairs(self.objects_) do
        if entry.object == object then
            table.remove(self.objects_, i)
            return
        end
    end
end

--- 对象当前是否应显示（宿主据此过滤交互候选列表）
---@param object table
---@return boolean
function YinYangSystem:IsObjectVisible(object)
    for _, entry in ipairs(self.objects_) do
        if entry.object == object then
            return entry.visible == true
        end
    end
    return true -- 未注册对象不受阴阳眼控制
end

---@return integer
function YinYangSystem:GetObjectCount()
    return #self.objects_
end

---@param entry table
function YinYangSystem:ApplyToEntry(entry)
    local active = self.active_
    local mode = entry.mode
    local visible
    if mode == YinYangSystem.VIS_YINYANG_ONLY then
        visible = active
    elseif mode == YinYangSystem.VIS_NORMAL_ONLY then
        visible = not active
    else
        -- NORMAL / BOTH_DIFFERENT / 未知模式：两种状态都显示
        visible = true
    end
    entry.visible = visible
    local obj = entry.object
    if obj.widget and obj.widget.SetVisible then
        obj.widget:SetVisible(visible)
    end
    if obj.OnYinYangChanged then
        local ok, err = pcall(obj.OnYinYangChanged, obj, visible, active)
        if not ok then
            print("[YinYang][ERROR] 对象刷新回调失败: " .. tostring(err))
        end
    end
end

function YinYangSystem:ApplyToAllObjects()
    for _, entry in ipairs(self.objects_) do
        self:ApplyToEntry(entry)
    end
end

-- ---------------------------------------------------------------------------
-- 变更事件（OnYinYangChanged）
-- ---------------------------------------------------------------------------

--- 订阅状态变更。回调签名 fn(active: boolean, reason: string)。
---@param fn fun(active: boolean, reason: string)
function YinYangSystem:AddChangeListener(fn)
    if type(fn) ~= "function" then
        return
    end
    for _, f in ipairs(self.listeners_) do
        if f == fn then
            return -- 防重复订阅
        end
    end
    self.listeners_[#self.listeners_ + 1] = fn
end

---@param fn fun(active: boolean, reason: string)
function YinYangSystem:RemoveChangeListener(fn)
    for i, f in ipairs(self.listeners_) do
        if f == fn then
            table.remove(self.listeners_, i)
            return
        end
    end
end

---@param reason string
function YinYangSystem:NotifyChange(reason)
    self.lastReason_ = reason
    self:SyncFlag()
    self:ApplyToAllObjects()
    for _, fn in ipairs(self.listeners_) do
        local ok, err = pcall(fn, self.active_, reason)
        if not ok then
            print("[YinYang][ERROR] 变更监听回调失败: " .. tostring(err))
        end
    end
end

--- 同步剧情可用标志位（story 数据可用标准 condition 判断 yinyang_active）
function YinYangSystem:SyncFlag()
    local session = self.app:GetSession()
    if session then
        session:SetFlagValue("yinyang_active", self.active_)
    end
end

return YinYangSystem
