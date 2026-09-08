-- ============================================================================
-- HudView：IN_GAME 整屏 HUD 叠层
-- 职责归属（本阶段原型）：
--   【IN_GAME 常驻，与 STORY 等玩法子状态共存】
--     ├── StatusBarsView   （HP/SP 状态条，只读显示 GameSession）
--     └── 双击安全画面唤出菜单（由 IN_GAME 注册手势，菜单本体为 PAUSE 覆盖层）
--   【IN_GAME 常驻显示】
--     └── BottomModeView   （摇杆 + 背包/线索/世界观 双模式）
--       剧情阶段仅展示完整 HUD，EXPLORATION 激活后才允许输入与控制角色。
--
-- 职责边界：HUD 只负责显示与接收按钮输入，把意图发给对应系统。
--   移动向量 → PlayerController（通过 SetMovementTarget 绑定的移动接口）
--   暂停     → StateStack.PushState("PAUSE")
--   功能入口 → 对应的真实覆盖层状态
-- HP/SP 真实数据在 GameSession，HUD 只读。
--
-- 生命周期：
--   IN_GAME 进入时挂载（HudView.CreateRoot）一次，常驻部分立即可见；
--   EXPLORATION 进入时 SetMovementTarget(controller) 激活 BottomModeView 输入，
--   退出时只禁用输入并清空移动向量，HUD 视觉保持完整。
-- ============================================================================

local UI = require("urhox-libs/UI")
local StatusBarsView = require("UI/StatusBarsView")
local BottomModeView = require("UI/BottomModeView")
local YinYangSystem = require("Core/YinYangSystem")
local HudLayout = require("UI/HudLayout")

local HudView = {}
HudView.__index = HudView
---@class HudView

HudView.MODE_MOVEMENT = BottomModeView.MODE_MOVEMENT
HudView.MODE_MENU = BottomModeView.MODE_MENU

-- 模块级单例：IN_GAME 与 EXPLORATION 共享同一实例
local instance_ = nil

---@return HudView
function HudView.Get()
    if not instance_ then
        instance_ = HudView.New()
    end
    return instance_
end

--- 静态构建入口（InGameState 挂载时调用）。
--- 注意：必须与实例方法 Build() 区分命名，避免覆盖。
---@param app table
---@return Widget
function HudView.CreateRoot(app)
    local hud = HudView.Get()
    if not hud.app then
        hud.app = app
    end
    return hud:Build()
end

---@return HudView
function HudView.New()
    local self = setmetatable({}, HudView)
    ---@type table|nil
    self.app = nil
    ---@type Widget|nil
    self.root_ = nil
    ---@type StatusBarsView|nil
    self.statusBars_ = nil
    ---@type BottomModeView|nil
    self.bottomMode_ = nil
    ---@type table|nil 当前绑定的 PlayerController
    self.movementTarget_ = nil
    ---@type Widget|nil 阴阳眼按钮（仅探索场景显示）
    self.yinyangBtn_ = nil
    ---@type string|nil 阴阳眼按钮当前视觉状态（normal/active/no_sp），变化才刷新
    self.yinyangBtnState_ = nil
    return self
end

-- ---------------------------------------------------------------------------
-- 构建
-- ---------------------------------------------------------------------------

--- 构建 HUD 根层（每次 IN_GAME 进入时重建）。
--- 注意：不能缓存旧 root 复用——IN_GAME 退出时 root 会被 UnmountLayer
---       Destroy 释放 Yoga 节点，复用会导致 HUD 不渲染。重建成本低
---       （IN_GAME 仅在开局/读档时进入），子视图引用随之刷新。
---@return Widget
function HudView:Build()
    -- 释放旧实例的全局指针监听（防重复注册累积）
    if self.bottomMode_ then
        local mv = self.bottomMode_:GetMovementView()
        if mv and mv.Shutdown then
            mv:Shutdown()
        end
    end
    self.movementTarget_ = nil

    self.statusBars_ = StatusBarsView.New()
    self.bottomMode_ = BottomModeView.New()

    -- 摇杆向量 → 统一移动输入接口（PlayerController）
    self.bottomMode_:GetMovementView().onMove = function(x, y)
        if self.movementTarget_ then
            self.movementTarget_:SetJoystickVector(x, y)
        end
    end

    -- 功能入口：背包、线索推理、世界观均为真实覆盖层。
    self.bottomMode_:GetMenuView().onOpenInventory = function()
        self:OpenInventory()
    end
    self.bottomMode_:GetMenuView().onOpenReasoning = function()
        self:OpenReasoning()
    end
    self.bottomMode_:GetMenuView().onOpenLore = function()
        self:OpenLore()
    end

    local bottomRoot = self.bottomMode_:Build()
    -- 左下 HUD 从进入游戏起完整显示；剧情阶段由 hudEnabled 门控输入。
    bottomRoot:SetVisible(true)

    -- 阴阳眼按钮（仅探索场景显示；三态：普通 / 开启 / SP不足）。
    -- 裁切资源只去掉透明边，布局仍使用原 3840x2160 画布中的 alpha bbox。
    local yinyangStyle = HudLayout.RectStyle(HudLayout.YINYANG_BUTTON)
    yinyangStyle.id = "hudYinyang"
    yinyangStyle.text = "阴\n阳\n眼"
    yinyangStyle.position = "absolute"
    yinyangStyle.padding = 2
    yinyangStyle.paddingHorizontal = 2
    yinyangStyle.minWidth = 0
    yinyangStyle.minHeight = 0
    yinyangStyle.fontSize = 12
    yinyangStyle.minFontSize = 8
    yinyangStyle.textColor = { 31, 37, 48, 255 }
    yinyangStyle.backgroundImage = "image/Assets/HUD/HUD_0022_阴阳眼.png"
    yinyangStyle.backgroundFit = "fill"
    yinyangStyle.backgroundColor = { 0, 0, 0, 0 }
    yinyangStyle.hoverBackgroundColor = { 255, 255, 255, 22 }
    yinyangStyle.pressedBackgroundColor = { 20, 26, 36, 30 }
    yinyangStyle.borderWidth = 0
    yinyangStyle.borderRadius = 0
    yinyangStyle.boxShadow = false
    yinyangStyle.onClick = function()
        self:ToggleYinYang()
    end
    self.yinyangBtn_ = UI.Button(yinyangStyle)
    self.yinyangBtnState_ = nil

    self.root_ = UI.Panel {
        id = "hudRoot",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        -- ⚠️ 必须用 box-none：本实现 findWidgetAt 对 pointerEvents="none" 的节点
        --    会跳过整个子树，导致其下按钮（暂停等）永远无法被点击
        pointerEvents = "box-none",
        children = {
            self.statusBars_:Build(),
            self.yinyangBtn_,
            bottomRoot,
        },
    }
    -- 初始隐藏：仅 EXPLORATION 激活（SetMovementTarget）时显示
    self.yinyangBtn_:SetVisible(false)

    print("[HudView] 构建完成（常驻：状态条；双击菜单由 IN_GAME 处理）")
    return self.root_
end

--- 点击阴阳眼按钮：转发开关意图（实际可用性 / SP 检查在 YinYangSystem）
function HudView:ToggleYinYang()
    if self:IsYinYangUnlocked() and self.app and self.app:GetYinYang() then
        self.app:GetYinYang():Toggle()
    end
end

---@return boolean 阴阳眼教程确认后才解锁 HUD 按钮
function HudView:IsYinYangUnlocked()
    local session = self.app and self.app:GetSession() or nil
    return session ~= nil and session:GetFlag("yinyang_unlocked")
end

--- 按剧情解锁状态与当前玩法状态刷新按钮显隐。
function HudView:RefreshYinYangVisibility()
    if self.yinyangBtn_ then
        self.yinyangBtn_:SetVisible(
            self.movementTarget_ ~= nil and self:IsYinYangUnlocked())
    end
end

-- ---------------------------------------------------------------------------
-- EXPLORATION 专属：BottomModeView 输入激活/禁用（视觉始终常驻）
-- ----------------------------------------------------------------------------

--- 绑定移动目标（EXPLORATION 进入时调用）：启用摇杆/入口输入。
---@param controller table|nil PlayerController
function HudView:SetMovementTarget(controller)
    self.movementTarget_ = controller
    -- 阴阳眼按钮必须同时满足：处于探索 + 已确认首次阴阳眼教程。
    self:RefreshYinYangVisibility()
    if not self.bottomMode_ then
        return
    end
    if controller then
        self.bottomMode_:GetRoot():SetVisible(true)
        self.bottomMode_:SetHudEnabled(true)
    else
        self.bottomMode_:SetHudEnabled(false)
        self:ClearMovement()
        -- 剧情阶段仍保留完整左下 HUD，只禁止实际移动与模式切换。
        self.bottomMode_:GetRoot():SetVisible(true)
    end
end

--- 每帧刷新阴阳眼按钮三态（普通 / 开启 / SP不足）。
--- 由 IN_GAME 的常驻 updateHook 调用（与状态条同入口，保证探索中持续同步）。
function HudView:RefreshYinYangButton()
    if not self.yinyangBtn_ then
        return
    end
    self:RefreshYinYangVisibility()
    local app = self.app
    if not app then
        return
    end
    local yinyang = app:GetYinYang()
    local session = app:GetSession()
    local sp = session and session.sp or 0
    local active = yinyang ~= nil and yinyang:IsActive() or false
    local state
    if active then
        state = "active"
    elseif sp <= YinYangSystem.CONFIG.minSpToEnable then
        state = "no_sp"
    else
        state = "normal"
    end
    if state == self.yinyangBtnState_ then
        return -- 无变化不重设样式
    end
    self.yinyangBtnState_ = state
    if state == "active" then
        self.yinyangBtn_:SetStyle({
            imageTint = { 165, 255, 225, 255 },
            backgroundImageOpacity = 1,
        })
    elseif state == "no_sp" then
        self.yinyangBtn_:SetStyle({
            imageTint = { 105, 105, 115, 255 },
            backgroundImageOpacity = 0.72,
        })
    else
        self.yinyangBtn_:SetStyle({
            imageTint = { 255, 255, 255, 255 },
            backgroundImageOpacity = 1,
        })
    end
end

--- 输入阻断（覆盖层 PAUSE/SAVE_LOAD/PLACEHOLDER 压入时调用）
--- 阻断时强制释放摇杆并清空移动向量。仅影响 BottomModeView。
---@param blocked boolean
function HudView:SetInputBlocked(blocked)
    if not self.bottomMode_ then
        return
    end
    if blocked then
        self.bottomMode_:SetHudEnabled(false)
        self:ClearMovement()
    else
        self.bottomMode_:SetHudEnabled(self.movementTarget_ ~= nil)
    end
end

--- 从 GameSession 刷新 HP/SP 状态条（IN_GAME 每帧/恢复时调用）
function HudView:RefreshStatusBars()
    if self.statusBars_ and self.app then
        self.statusBars_:Refresh(self.app:GetSession())
    end
end

-- ---------------------------------------------------------------------------
-- 底部双模式
-- ----------------------------------------------------------------------------

---@param mode string HudView.MODE_MOVEMENT | HudView.MODE_MENU
function HudView:SetBottomMode(mode)
    if self.bottomMode_ then
        self.bottomMode_:SetMode(mode)
    end
end

---@return string
function HudView:GetBottomMode()
    if self.bottomMode_ then
        return self.bottomMode_:GetMode()
    end
    return HudView.MODE_MOVEMENT
end

--- 强制清空移动输入（摇杆 + 键盘）
function HudView:ClearMovement()
    if self.movementTarget_ then
        self.movementTarget_:ClearInput()
    end
end

-- ---------------------------------------------------------------------------
-- 意图转发
-- ---------------------------------------------------------------------------

function HudView:OpenPause()
    if self.app then
        self.app:GetStates():PushState("PAUSE")
    end
end

---@param title string
---@param message string
function HudView:OpenPlaceholder(title, message)
    print("[HudView] 打开占位入口: " .. title)
    if self.app then
        self.app:GetStates():PushState("PLACEHOLDER", { title = title, message = message })
    end
end

--- 打开背包覆盖层（IN_GAME 上方的覆盖界面；压入时本状态 OnPause 自动
--- 阻断移动输入，关闭后恢复）
function HudView:OpenInventory()
    print("[HudView] 打开背包")
    if self.app then
        self.app:GetStates():PushState("INVENTORY")
    end
end

--- 打开线索推理覆盖层；关闭后回到当前探索场景，不改写 GameSession.currentState。
function HudView:OpenReasoning()
    print("[HudView] 打开线索推理")
    if self.app then
        self.app:GetStates():PushState("REASONING", { source = "feature_menu" })
    end
end

--- 打开世界观双页覆盖层；关闭后回到当前探索场景。
function HudView:OpenLore()
    print("[HudView] 打开世界观")
    if self.app then
        self.app:GetStates():PushState("LORE", { source = "feature_menu" })
    end
end

return HudView
