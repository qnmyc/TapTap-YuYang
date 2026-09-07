-- ============================================================================
-- BaseState：所有游戏状态的统一基类
-- 统一接口（进入/退出/暂停/恢复/更新/键盘/触摸），预留状态同样继承。
-- 每个状态只允许一个 UI 层，退出时自动卸载，防止重复创建 / 遗留对象。
-- ============================================================================

local UI = require("urhox-libs/UI")
local InputDebug = require("Core/InputDebug")

local BaseState = {}
BaseState.__index = BaseState

---@class BaseState
---@field stateId string
---@field isOverlay boolean
---@field app table

---@return BaseState
function BaseState.New()
    local self = setmetatable({}, BaseState)
    self.stateId = "BASE"
    self.isOverlay = false
    ---@type Widget|nil
    self.layer_ = nil
    ---@type table|nil 手动点击区域缓存（见 OnPointerDown/CollectClickable）
    self.clickZones_ = nil
    return self
end

-- ---------------------------------------------------------------------------
-- 生命周期接口（子类按需覆写）
-- ---------------------------------------------------------------------------

---@param params table|nil
function BaseState:OnEnter(params) end

function BaseState:OnExit()
    self:ClearClickZones()
    self:UnmountLayer()
end

function BaseState:OnPause()
    -- 被覆盖时隐藏 UI，避免被下层状态响应输入
    self:SetLayerVisible(false)
end

function BaseState:OnResume()
    self:SetLayerVisible(true)
end

---@param dt number
function BaseState:OnUpdate(dt) end

--- 键盘输入（返回 true 表示已处理）
---@param key number
---@return boolean
function BaseState:OnKeyDown(key)
    return false
end

--- 触摸/鼠标输入（安全画面内坐标，基准像素）
--- 默认实现：手动命中本层内可点击 widget（引擎 findWidgetAt 对挂载层子树
--- 失效，widget onClick 不会被触发，这里统一兜底）。
---@param x number 屏幕基准像素（StateStack 已按 UI.GetScale() 归一化）
---@param y number
---@param safeX number 安全画面内坐标
---@param safeY number
---@return boolean
function BaseState:OnPointerDown(x, y, safeX, safeY)
    -- 每次点击重新收集：布局在渲染后才有效，挂载后立即点击可能拿不到布局
    self:CollectClickable()
    local zones = self.clickZones_
    if InputDebug.IsEnabled() then
        InputDebug.Log("%s 手动命中点 base=(%s,%s) 候选=%d",
            self.stateId or "?", x, y, zones and #zones or 0)
    end
    if zones then
        for i = #zones, 1, -1 do
            local z = zones[i]
            local l = z.widget and z.widget:GetAbsoluteLayout() or z.l
            local hit = l and x >= l.x and x <= l.x + l.w and y >= l.y and y <= l.y + l.h
            if InputDebug.IsEnabled() then
                InputDebug.Log("  zone[%d] id=%s rect=(%s,%s,%s,%s) hit=%s",
                    i, tostring(z.widget.props and z.widget.props.id),
                    l and l.x or "?", l and l.y or "?", l and l.w or "?", l and l.h or "?",
                    tostring(hit))
            end
            if hit then
                local cb = z.widget.props and z.widget.props.onClick
                if cb then
                    cb()
                    return true
                end
            end
        end
    end
    return false
end

--- 收集本层内可点击 widget（pointerEvents 非 none/box-none 且有 onClick）的布局。
--- 布局需要渲染后才有效，因此延迟到首次点击时收集。
function BaseState:CollectClickable()
    self.clickZones_ = {}
    local function walk(w)
        if not w then
            return
        end
        -- 隐藏子树不进命中候选：覆盖层（确认条/弹窗）隐藏时其热区不得吞点击
        if w.IsVisible and not w:IsVisible() then
            return
        end
        local props = w.props or {}
        local pe = props.pointerEvents
        if pe ~= "none" and pe ~= "box-none" and props.onClick then
            local l = w:GetAbsoluteLayout()
            if l and l.w and l.w > 0 and l.h and l.h > 0 then
                self.clickZones_[#self.clickZones_ + 1] = { widget = w, l = l }
            end
        end
        local kids = w:GetChildren()
        for _, c in ipairs(kids) do
            walk(c)
        end
    end
    walk(self.layer_)
end

function BaseState:ClearClickZones()
    self.clickZones_ = nil
end

-- ---------------------------------------------------------------------------
-- UI 层管理
-- ---------------------------------------------------------------------------

---@param panel Widget
---@return Widget
function BaseState:MountLayer(panel)
    self.layer_ = panel
    -- 覆盖层（PAUSE/SAVE_LOAD/PLACEHOLDER）挂 overlayContainer（最顶）；
    -- 玩法子状态（STORY/EXPLORATION/INVESTIGATION）挂 gameplayContainer。
    local kind = self.isOverlay and "overlay" or "gameplay"
    return self.app:GetUI():MountLayer(panel, kind)
end

function BaseState:UnmountLayer()
    if self.layer_ then
        self.app:GetUI():UnmountLayer(self.layer_)
        self.layer_ = nil
    end
end

---@param visible boolean
function BaseState:SetLayerVisible(visible)
    if self.layer_ then
        self.layer_:SetVisible(visible)
    end
end

-- ---------------------------------------------------------------------------
-- 预留状态占位工厂：统一接口 + 最小占位页面
-- ---------------------------------------------------------------------------

---@param stateId string
---@param title string
---@param description string
---@return BaseState
function BaseState.CreatePlaceholderState(stateId, title, description)
    local state = BaseState.New()
    state.stateId = stateId
    state.title = title
    state.description = description

    function state:OnEnter(params)
        local ui = self.app:GetUI()
        local layer = UI.Panel {
            position = "absolute",
            left = 0,
            top = 0,
            right = 0,
            bottom = 0,
            children = {
                ui:CreateBackground({ 35, 40, 50, 255 }),
                UI.Panel {
                    width = "100%",
                    height = "100%",
                    justifyContent = "center",
                    alignItems = "center",
                    pointerEvents = "box-none",
                    children = {
                        UI.Label {
                            text = self.title,
                            fontSize = 26,
                            fontWeight = "bold",
                            fontColor = { 255, 255, 255, 255 },
                        },
                        UI.Label {
                            text = self.description,
                            fontSize = 13,
                            fontColor = { 200, 205, 220, 255 },
                            marginTop = 8,
                        },
                        UI.Button {
                            text = "返回主菜单",
                            variant = "primary",
                            marginTop = 24,
                            onClick = function()
                                self.app:GetStates():ReplaceState("MAIN_MENU")
                            end,
                        },
                    },
                },
            },
        }
        self:MountLayer(layer)
        print("[State] " .. self.stateId .. " 进入（占位页面）")
    end

    return state
end

return BaseState
