-- ============================================================================
-- CenterSnapSelector：中轴吸附滑动选择组件（可复用）
-- 依据《阴阳眼对象与中轴滑动交互规格.md》「中轴滑动选择组件」章节。
--
-- 核心定义：候选项纵向排列；**视觉中心永远是当前选中项**。手指上下滑动列表
--   随之滚动，松手后自动吸附使最近的一项回到中心。中心项最大、完整显示；上下
--   相邻项较小、半透明。
--
-- 同时服务两种场景（共用动画/中心吸附/选中样式/输入锁定）：
--   多个探索交互物（kind="investigate"）：玩家进入范围点「调查」打开；滑动选中
--     后点中心项确认调查。
--   剧情分支（kind="choice"）：剧情进入 choice 节点自动打开并暂停剧情；滑动选中
--     后点中心项确认选择。
--
-- 交互规则（严格遵守）：
--   - 打开时暂停角色移动/镜头输入/底层场景点击（宿主负责阻断摇杆；本组件捕获
--     首指并 StopPropagation，避免与摇杆/滚动列表抢手势）。
--   - 滑动只改变「当前选中」，松手不提交；点击中心项才提交。
--   - 至少 2 个候选才显示列表；仅 1 个候选时宿主直接显示名称+按钮（不打开本组件）。
--   - 候选排序沿用项目现有策略（距离→priority→稳定 id），组件不重排，只按传入
--     顺序展示（排序由调用方 ExplorationState 完成）。
--   - 禁用项（enabled=false）显示为暗色，点击中心禁用项不提交。
--
-- 坐标系：布局与命中统一用「16:9 安全画面内本地坐标」（safe-local，基准像素）。
--   组件根挂在宿主层内（该层铺满安全画面，其 (0,0) = 安全画面原点）。
--   输入走 UI.Input 全局指针（priority=30 > ScrollListView 20 > 摇杆 10），
--   收到「屏幕像素」→ 按 UI.GetScale() 归一化为基准像素 → 再转 safe-local。
--   手动命中（不依赖引擎 findWidgetAt 对挂载层子树的失效路径）。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Display = require("Core/Display")
local HudLayout = require("UI/HudLayout")
local InputDebug = require("Core/InputDebug")

---@class CenterSnapSelector
---@field kind_ string
---@field centerYRatio_ number
---@field modal_ boolean
---@field title_ string|nil
---@field cancelOnBackdrop_ boolean
---@field onCancel fun()|nil
---@field onConfirm fun(index:number, item:table)|nil
local CenterSnapSelector = {}
CenterSnapSelector.__index = CenterSnapSelector

local DESIGN_W = HudLayout.DESIGN_W
local DESIGN_H = HudLayout.DESIGN_H
local CHOICE_FRAME = "image/Assets/HUD/HUD_0023_选择框.png"
-- 「对话.png」在透明设计画布中的可见包围框；它就是中心选中项的目标位置。
local CHOICE_RECT = HudLayout.CHOICE_SELECTED
local CHOICE_SIDE_SCALE = 0.78
local CHOICE_STRIDE_DESIGN = 455
-- 仅文字贴合斜条：素材透明画布底部有留白，实心条的中心不在画布中心。
-- 文字沿条带中轴顺时针倾斜；框体、吸附位置与点击范围保持不变。
local CHOICE_TEXT = {
    centerX = 0.5, centerY = 0.3475,
    width = 0.82, height = 0.16,
    rotate = 16.66,
    centerFontSize = 13, sideFontSize = 10,
}

-- 统一配置（几何 = safe-local 基准像素；颜色 = RGBA）
CenterSnapSelector.CONFIG = {
    itemHeight = 52,        -- 中心项高度
    sideItemHeight = 40,    -- 相邻项高度（较小）
    itemGap = 10,           -- 项间距
    itemWidth = 360,        -- 中心项宽度
    sideItemWidth = 320,    -- 相邻项宽度（较窄）
    dragThresholdPx = 8,    -- 拖动判定阈值（屏幕像素）
    snapAnimSpeed = 16,     -- 吸附动画速度（越大越快）
    priority = 30,          -- 全局指针优先级（高于滚动列表/摇杆）
    centerYRatio = 0.46,    -- 中心项在安全画面高度的相对位置
    -- 颜色
    centerBg = { 84, 122, 196, 255 },
    centerBgDisabled = { 66, 70, 84, 255 },
    sideBg = { 36, 40, 54, 150 },
    textColor = { 242, 244, 250, 255 },
    textColorDim = { 176, 182, 198, 210 },
    textColorDisabled = { 120, 122, 132, 200 },
    borderColor = { 160, 200, 255, 230 },
    backdropColor = { 6, 8, 14, 130 },
    hintColor = { 195, 205, 225, 210 },
}

---@param opts table|nil {
---   onConfirm?: fun(index:number, item:table) 点击中心项确认（index 1-based）
---   onCancel?: fun()|nil                       点击背景取消（需 cancelOnBackdrop）
---   title?: string|nil                         顶部提示文字
---   kind?: "choice"|"investigate"
---   cancelOnBackdrop?: boolean                 点击背景空白是否取消（默认 false）
---   centerYRatio?: number                      中心项纵向位置覆盖
---   modal?: boolean                            模态（默认 true）：
---       true  = 独占手势（捕获安全画面内全部点击 + StopPropagation + 暗色背景），
---               打开时暂停底层（STORY 剧情选择 / 探索多候选调查）。
---       false = 穿透（passthrough）：只捕获落在选项上的点击，其余点击不拦截、
---               传播到底层（EXPLORATION 待命选项与自由探索同屏共存，
---               「可边探索边对话」）；不画暗色背景，不暂停移动。
--- }
---@return CenterSnapSelector
function CenterSnapSelector.New(opts)
    opts = opts or {}
    local self = setmetatable({}, CenterSnapSelector)
    ---@type table[] 候选项 { text, enabled?, payload? }
    self.items_ = {}
    ---@type integer 当前选中项（1-based，中心项）
    self.selectedIndex_ = 1
    ---@type number 连续滚动偏移（0 = 完美吸附；拖动中非 0，safe-local 像素）
    self.scrollOffset_ = 0
    self.onConfirm = opts.onConfirm
    self.onCancel = opts.onCancel
    self.title_ = opts.title
    self.cancelOnBackdrop_ = opts.cancelOnBackdrop == true
    self.kind_ = opts.kind or "choice"
    self.modal_ = (opts.modal ~= false)   -- 默认模态
    self.centerYRatio_ = opts.centerYRatio or CenterSnapSelector.CONFIG.centerYRatio
    ---@type Widget|nil
    self.root_ = nil
    ---@type {panel: Widget, label: Label}[] 5 个复用槽
    self.itemWidgets_ = {}
    ---@type Widget|nil
    self.backdrop_ = nil
    ---@type Label|nil
    self.titleLabel_ = nil
    ---@type Label|nil
    self.hintLabel_ = nil
    self.enabled_ = false
    -- 宿主外部门控（OnPause/OnResume SetEnabled）：与 enabled_ 独立，
    -- Show() 不得越过——否则覆盖层打开期间剧情回环重新 ShowChoices 会
    -- 强行恢复监听，模态选择器吞掉覆盖层点击（Act1InputTest R9 卡死教训）
    self.hostEnabled_ = true
    self.visible_ = false
    self.capturedPointerId_ = nil
    self.dragging_ = false
    self.downBaseY_ = 0
    self.downRawY_ = 0
    self.prevBaseY_ = 0
    self.downHitIndex_ = nil   -- 按下时命中的候选（抬起须同项才结算）
    self.listenerIds_ = {}
    return self
end

-- ---------------------------------------------------------------------------
-- 几何（safe-local 基准像素）
-- ---------------------------------------------------------------------------

--- 中心项的 safe-local 坐标（剧情选项遵循美术稿；调查选项沿用配置比例）。
---@return number cx, number cy
function CenterSnapSelector:GetCenterPos()
    local safe = Display.GetSafeRect()
    if self.kind_ == "choice" then
        return safe.w * (CHOICE_RECT.x + CHOICE_RECT.w * 0.5) / DESIGN_W,
            safe.h * (CHOICE_RECT.y + CHOICE_RECT.h * 0.5) / DESIGN_H
    end
    return safe.w * 0.5, safe.h * self.centerYRatio_
end

--- 一个项的行进距离（中心项高 + 间隙）
---@return number
function CenterSnapSelector:GetStride()
    if self.kind_ == "choice" then
        return Display.GetSafeRect().h * CHOICE_STRIDE_DESIGN / DESIGN_H
    end
    local cfg = CenterSnapSelector.CONFIG
    return cfg.itemHeight + cfg.itemGap
end

--- 当前类型的中心/相邻项尺寸（safe-local 基准像素）。
---@param isCenter boolean
---@return number w, number h
function CenterSnapSelector:GetItemSize(isCenter)
    local cfg = CenterSnapSelector.CONFIG
    if self.kind_ ~= "choice" then
        return isCenter and cfg.itemWidth or cfg.sideItemWidth,
            isCenter and cfg.itemHeight or cfg.sideItemHeight
    end
    local safe = Display.GetSafeRect()
    local scale = isCenter and 1 or CHOICE_SIDE_SCALE
    return safe.w * CHOICE_RECT.w / DESIGN_W * scale,
        safe.h * CHOICE_RECT.h / DESIGN_H * scale
end

-- ---------------------------------------------------------------------------
-- 数据
-- ---------------------------------------------------------------------------

--- 设置候选项（组件按传入顺序展示，不重排）
---@param items table[] { text, enabled?, payload? }
---@param initialIndex integer|nil 初始中心项（缺省 1）
function CenterSnapSelector:SetItems(items, initialIndex)
    self.items_ = items or {}
    local n = math.max(1, #self.items_)
    self.selectedIndex_ = math.max(1, math.min(initialIndex or 1, n))
    self.scrollOffset_ = 0
    self:Refresh()
end

---@return table[]
function CenterSnapSelector:GetItems()
    return self.items_
end

---@return integer
function CenterSnapSelector:GetSelectedIndex()
    return self.selectedIndex_
end

---@return table|nil 当前中心项
function CenterSnapSelector:GetSelected()
    return self.items_[self.selectedIndex_]
end

--- 程序化设置中心项（不提交）
---@param index integer
function CenterSnapSelector:SetSelectedIndex(index)
    if #self.items_ == 0 then
        return
    end
    self.selectedIndex_ = math.max(1, math.min(index, #self.items_))
    self.scrollOffset_ = 0
    self:Refresh()
end

---@return integer
function CenterSnapSelector:GetItemCount()
    return #self.items_
end

-- ---------------------------------------------------------------------------
-- 构建 UI
-- ---------------------------------------------------------------------------

--- 构建组件根（宿主 AddChild 到自己的层）。返回根 widget。
---@return Widget
function CenterSnapSelector:Build()
    local cfg = CenterSnapSelector.CONFIG

    self.backdrop_ = UI.Panel {
        id = "snapBackdrop",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = cfg.backdropColor,
        pointerEvents = "none",   -- 命中由本组件手动处理（不依赖 widget hit-test）
        visible = self.modal_,    -- 穿透模式不画暗色背景（与自由探索同屏）
    }

    self.titleLabel_ = UI.Label {
        id = "snapTitle",
        text = self.title_ or "",
        fontSize = 14,
        fontColor = cfg.hintColor,
        textAlign = "center",
        position = "absolute",
        left = 0, right = 0, top = 0,
        pointerEvents = "none",
        visible = false,
    }

    self.hintLabel_ = UI.Label {
        id = "snapHint",
        text = "滑动选择 · 点击中间项确认",
        fontSize = 12,
        fontColor = cfg.hintColor,
        textAlign = "center",
        position = "absolute",
        left = 0, right = 0, bottom = 24,
        pointerEvents = "none",
    }

    -- 5 个复用槽（中心 + 上下各 2）
    self.itemWidgets_ = {}
    for slot = 1, 5 do
        local label = UI.Label {
            id = "snapItemLabel" .. slot,
            text = "",
            fontSize = 16,
            fontColor = cfg.textColor,
            textAlign = "center",
            position = "absolute",
            left = 0, top = 0,
            width = cfg.itemWidth,
            pointerEvents = "none",
        }
        local panel = UI.Panel {
            id = "snapItem" .. slot,
            position = "absolute",
            width = cfg.itemWidth,
            height = cfg.itemHeight,
            backgroundColor = self.kind_ == "choice" and { 0, 0, 0, 0 } or cfg.centerBg,
            backgroundImage = self.kind_ == "choice" and CHOICE_FRAME or nil,
            backgroundFit = "fill",
            borderRadius = self.kind_ == "choice" and 0 or 8,
            pointerEvents = "none",
            children = { label },
        }
        self.itemWidgets_[slot] = { panel = panel, label = label }
    end

    local children = { self.backdrop_, self.titleLabel_, self.hintLabel_ }
    for _, slot in ipairs(self.itemWidgets_) do
        children[#children + 1] = slot.panel
    end

    self.root_ = UI.Panel {
        id = "snapSelector",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "none",   -- 手动命中；不拦截 widget hit-test
        visible = false,
        children = children,
    }

    self:RegisterInput()
    self:Refresh()
    return self.root_
end

-- ---------------------------------------------------------------------------
-- 显隐 / 启用
-- ---------------------------------------------------------------------------

---@return boolean
function CenterSnapSelector:IsVisible()
    return self.visible_
end

--- 是否模态（模态=独占手势暂停底层；穿透=只捕获选项上的点击）
---@return boolean
function CenterSnapSelector:IsModal()
    return self.modal_
end

---@return Widget|nil
function CenterSnapSelector:GetRoot()
    return self.root_
end

--- 显示（宿主打开选择器：应同时阻断摇杆/场景点击）
---@param items table|nil
---@param initialIndex integer|nil
function CenterSnapSelector:Show(items, initialIndex)
    if items then
        self:SetItems(items, initialIndex)
    end
    self.visible_ = true
    self.enabled_ = true
    if self.root_ then
        self.root_:SetVisible(true)
    end
    if self.titleLabel_ then
        self.titleLabel_:SetVisible(self.title_ ~= nil and self.title_ ~= "")
        if self.title_ then
            self.titleLabel_:SetText(self.title_)
        end
    end
    self:Refresh()
    if InputDebug.IsEnabled() then
        InputDebug.Log("SnapSelector 显示 kind=%s 候选=%d 中心=%d",
            tostring(self.kind_), #self.items_, self.selectedIndex_)
    end
end

--- 隐藏（宿主关闭选择器：恢复输入）
function CenterSnapSelector:Hide()
    self.visible_ = false
    self.enabled_ = false
    self:CancelCapture()
    if self.root_ then
        self.root_:SetVisible(false)
    end
end

--- 宿主外部门控（OnPause/OnResume 调用）：覆盖层打开时 false，关闭时恢复 true。
--- Show() 只恢复内部 enabled_，不影响本门控；有效响应 = enabled_ AND hostEnabled_。
---@param enabled boolean
function CenterSnapSelector:SetEnabled(enabled)
    self.hostEnabled_ = enabled == true
    if not self.hostEnabled_ then
        self:CancelCapture()
    end
end

---@return boolean
function CenterSnapSelector:IsEnabled()
    return self.enabled_ and self.hostEnabled_
end

function CenterSnapSelector:Destroy()
    self:CancelCapture()
    for _, id in ipairs(self.listenerIds_) do
        UI.Input.Off("PointerDown", id)
        UI.Input.Off("PointerMove", id)
        UI.Input.Off("PointerUp", id)
        UI.Input.Off("PointerCancel", id)
    end
    self.listenerIds_ = {}
    self.root_ = nil
end

-- ---------------------------------------------------------------------------
-- 刷新（按 selectedIndex_ + scrollOffset_ 定位 5 个槽 widget；safe-local）
-- ---------------------------------------------------------------------------

function CenterSnapSelector:Refresh()
    if not self.root_ then
        return
    end
    local cfg = CenterSnapSelector.CONFIG
    local safe = Display.GetSafeRect()
    local stride = self:GetStride()
    local cx, cy = self:GetCenterPos()
    cy = cy + self.scrollOffset_
    local n = #self.items_

    -- 标题定位（中心上方）
    if self.titleLabel_ then
        self.titleLabel_:SetStyle({ top = cy - stride * 2.6 })
    end

    local slotOffsets = { -2, -1, 0, 1, 2 }  -- 相对中心项的索引偏移
    for s = 1, #self.itemWidgets_ do
        local slot = self.itemWidgets_[s] --[[@as {panel: Widget, label: Label}]]
        local off = slotOffsets[s]
        local dataIndex = self.selectedIndex_ + off
        local py = cy + off * stride
        if dataIndex < 1 or dataIndex > n or py < -40 or py > safe.h + 40 then
            slot.panel:SetVisible(false)
        else
            local item = self.items_[dataIndex]
            local isCenter = (off == 0)
            local enabled = item.enabled ~= false
            slot.panel:SetVisible(true)
            local w, h = self:GetItemSize(isCenter)
            local px = cx - w * 0.5
            ---@type table
            local panelStyle = {
                left = px,
                top = py - h * 0.5,
                width = w,
                height = h,
            }
            if self.kind_ == "choice" then
                panelStyle.backgroundColor = { 0, 0, 0, 0 }
                panelStyle.borderWidth = 0
                panelStyle.opacity = isCenter and 1 or 0.48
                panelStyle.imageTint = enabled
                    and (isCenter and { 255, 255, 255, 255 } or { 180, 185, 205, 255 })
                    or { 100, 100, 110, 255 }
            else
                panelStyle.backgroundColor = isCenter
                    and (enabled and cfg.centerBg or cfg.centerBgDisabled)
                    or cfg.sideBg
                panelStyle.borderWidth = isCenter and 2 or 0
                panelStyle.borderColor = isCenter and cfg.borderColor or cfg.sideBg
                panelStyle.opacity = 1
            end
            slot.panel:SetStyle(panelStyle)
            local labelStyle = {
                left = 0,
                top = 0,
                width = w,
                height = h,
                fontSize = isCenter and 17 or 14,
                rotate = 0,
                verticalAlign = "middle",
                fontColor = enabled
                    and (isCenter and cfg.textColor or cfg.textColorDim)
                    or cfg.textColorDisabled,
            }
            if self.kind_ == "choice" then
                labelStyle.left = w * (CHOICE_TEXT.centerX - CHOICE_TEXT.width * 0.5)
                labelStyle.top = h * (CHOICE_TEXT.centerY - CHOICE_TEXT.height * 0.5)
                labelStyle.width = w * CHOICE_TEXT.width
                labelStyle.height = h * CHOICE_TEXT.height
                labelStyle.rotate = CHOICE_TEXT.rotate
                labelStyle.transformOrigin = "center"
                labelStyle.fontSize = isCenter and CHOICE_TEXT.centerFontSize or CHOICE_TEXT.sideFontSize
                labelStyle.minFontSize = 8
                labelStyle.whiteSpace = "normal"
                labelStyle.wordBreak = "break-word"
                labelStyle.lineHeight = 1.15
            end
            slot.label:SetStyle(labelStyle)
            slot.label:SetText(item.text or "")
        end
    end
end

-- ---------------------------------------------------------------------------
-- 吸附动画（宿主每帧 Update 调用；松手后回弹到最近中心）
-- ---------------------------------------------------------------------------

---@param dt number
function CenterSnapSelector:Update(dt)
    if not self.visible_ or self.dragging_ then
        return
    end
    local cfg = CenterSnapSelector.CONFIG
    if math.abs(self.scrollOffset_) > 0.5 then
        self.scrollOffset_ = self.scrollOffset_
            - self.scrollOffset_ * math.min(1, cfg.snapAnimSpeed * dt)
        if math.abs(self.scrollOffset_) <= 0.5 then
            self.scrollOffset_ = 0
        end
        self:Refresh()
    end
end

--- 依据 scrollOffset_ 吸附到最近的项（松手时调用）。
--- 手指上滑（offset>0，内容下移）= 选下一项；offset<0 = 选上一项。
function CenterSnapSelector:SnapToNearest()
    local stride = self:GetStride()
    if stride <= 0 then
        self.scrollOffset_ = 0
        return
    end
    local steps = math.floor((self.scrollOffset_ / stride) + 0.5)
    if steps ~= 0 then
        -- offset>0（上滑）→ 选「下一项」（index 增大）
        local newIndex = self.selectedIndex_ + steps
        newIndex = math.max(1, math.min(newIndex, #self.items_))
        self.selectedIndex_ = newIndex
    end
    self.scrollOffset_ = 0
    self:Refresh()
end

-- ---------------------------------------------------------------------------
-- 输入（全局指针；屏幕像素→基准像素→safe-local）
-- ---------------------------------------------------------------------------

function CenterSnapSelector:RegisterInput()
    local p = CenterSnapSelector.CONFIG.priority
    self.listenerIds_[1] = UI.Input.On("PointerDown", function(e) self:OnPointerDown(e) end, p)
    self.listenerIds_[2] = UI.Input.On("PointerMove", function(e) self:OnPointerMove(e) end, p)
    self.listenerIds_[3] = UI.Input.On("PointerUp", function(e) self:OnPointerUp(e) end, p)
    self.listenerIds_[4] = UI.Input.On("PointerCancel", function(e) self:OnPointerCancel(e) end, p)
end

--- 某候选项的当前矩形（safe-local 基准像素；不可见返回 nil）。
--- 测试/诊断用：真实点击链路把 safe-local 加安全画面偏移转屏幕坐标。
---@param index integer 1-based 数据下标
---@return table|nil { x, y, w, h }
function CenterSnapSelector:GetItemRect(index)
    local stride = self:GetStride()
    local cx, cy = self:GetCenterPos()
    cy = cy + self.scrollOffset_
    local off = index - self.selectedIndex_
    if math.abs(off) > 2 then
        return nil
    end
    local isCenter = (off == 0)
    local w, h = self:GetItemSize(isCenter)
    return { x = cx - w * 0.5, y = cy + off * stride - h * 0.5, w = w, h = h }
end

--- 屏幕像素 → safe-local 基准像素
---@param event table
---@return number lx, number ly
function CenterSnapSelector:ToSafeLocal(event)
    local x, y = event.x, event.y
    local scale = UI.GetScale()
    if scale and scale > 0 and scale ~= 1 then
        x = x / scale
        y = y / scale
    end
    return Display.ToSafeLocal(x, y)
end

function CenterSnapSelector:OnPointerDown(event)
    if not (self:IsEnabled() and self.visible_) or self.capturedPointerId_ ~= nil then
        return
    end
    if event.pointerType == "mouse" and event.button ~= nil and event.button ~= MOUSEB_LEFT then
        return
    end
    -- 黑边（安全画面外）不响应
    local scale = UI.GetScale()
    local bx, by = event.x, event.y
    if scale and scale > 0 and scale ~= 1 then
        bx, by = bx / scale, by / scale
    end
    if not Display.IsPointInSafeArea(bx, by) then
        return
    end
    local lx, ly = self:ToSafeLocal(event)
    -- 穿透模式：仅当点击落在某个候选项上才捕获（否则放行给底层自由探索）；
    -- 模态模式：捕获安全画面内全部点击（独占手势，暂停底层）。
    -- 规格「滑动选中→点中心项确认」：点侧项=切到中心（选中），点中心项=提交。
    local hitIndex = self:HitTestIndex(lx, ly)
    if not self.modal_ and hitIndex == nil then
        return   -- 穿透：未命中任何项，放行给世界
    end
    self.capturedPointerId_ = event.pointerId
    self.dragging_ = false
    self.downBaseY_ = ly
    self.downRawY_ = event.y
    self.prevBaseY_ = ly
    -- 记录按下时命中的项：抬起必须在同一项上才结算（按下对话盒/空白后在
    -- 选项上抬起不得误选，ChoiceClickTest S8 语义）
    self.downHitIndex_ = hitIndex
    if event.StopPropagation then
        event:StopPropagation()
    end
    if InputDebug.IsEnabled() then
        InputDebug.Log("SnapSelector 按下 safeLocal=(%s,%s) modal=%s hit=%s",
            lx, ly, tostring(self.modal_), tostring(hitIndex))
    end
end

function CenterSnapSelector:OnPointerMove(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    local lx, ly = self:ToSafeLocal(event)
    if not self.dragging_ then
        local rawDist = math.abs(event.y - self.downRawY_)
        if rawDist > CenterSnapSelector.CONFIG.dragThresholdPx then
            self.dragging_ = true
            self.prevBaseY_ = ly
        end
        return
    end
    -- 拖动中：手指上移（ly 减小）→ delta>0 → 内容下移 → 选「下一项」方向
    local delta = self.prevBaseY_ - ly
    self.prevBaseY_ = ly
    self.scrollOffset_ = self.scrollOffset_ + delta
    self:ClampOffset()
    self:Refresh()
    if event.StopPropagation then
        event:StopPropagation()
    end
end

--- 越界阻尼（选到首/尾后继续滑）
function CenterSnapSelector:ClampOffset()
    local stride = self:GetStride()
    local maxOff = stride * 1.4
    if self.selectedIndex_ <= 1 and self.scrollOffset_ < 0 then
        self.scrollOffset_ = math.max(self.scrollOffset_, -stride * 0.45)
    elseif self.selectedIndex_ >= #self.items_ and self.scrollOffset_ > 0 then
        self.scrollOffset_ = math.min(self.scrollOffset_, stride * 0.45)
    else
        self.scrollOffset_ = math.max(-maxOff, math.min(maxOff, self.scrollOffset_))
    end
end

function CenterSnapSelector:OnPointerUp(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    local wasDragging = self.dragging_
    local downIndex = self.downHitIndex_
    local lx, ly = self:ToSafeLocal(event)
    self:ReleaseCapture()
    if event.StopPropagation then
        event:StopPropagation()
    end
    if wasDragging then
        -- 松手只吸附选中，不提交
        self:SnapToNearest()
        return
    end
    -- 轻触：按下与抬起必须命中「同一项」才结算（防误滑/跨项误触；按下背景或
    -- 对话盒后在选项上抬起不得误选——ChoiceClickTest S8 语义）。
    local hitIndex = self:HitTestIndex(lx, ly)
    if hitIndex == nil or downIndex == nil or hitIndex ~= downIndex then
        if self.cancelOnBackdrop_ and self.onCancel and hitIndex == nil then
            self.onCancel()
        end
        return
    end
    if hitIndex == self.selectedIndex_ then
        self:ConfirmSelected()
    else
        -- 点非中心项：滑动/吸附到该项（不提交）
        self:SetSelectedIndex(hitIndex)
    end
end

function CenterSnapSelector:OnPointerCancel(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    self:ReleaseCapture()
    self:SnapToNearest()
end

function CenterSnapSelector:ReleaseCapture()
    self.capturedPointerId_ = nil
    self.dragging_ = false
end

function CenterSnapSelector:CancelCapture()
    self:ReleaseCapture()
end

--- safe-local 命中的候选索引（中心优先；空白返回 nil）
---@param lx number
---@param ly number
---@return integer|nil
function CenterSnapSelector:HitTestIndex(lx, ly)
    local stride = self:GetStride()
    local cx, cy = self:GetCenterPos()
    cy = cy + self.scrollOffset_
    local slotOffsets = { -2, -1, 0, 1, 2 }
    local order = { 3, 2, 4, 1, 5 }   -- 中心优先
    for _, s in ipairs(order) do
        local off = slotOffsets[s]
        local dataIndex = self.selectedIndex_ + off
        if dataIndex >= 1 and dataIndex <= #self.items_ then
            local isCenter = (off == 0)
            local w, h = self:GetItemSize(isCenter)
            local px = cx - w * 0.5
            local py = cy + off * stride
            if lx >= px and lx <= px + w and ly >= py - h * 0.5 and ly <= py + h * 0.5 then
                return dataIndex
            end
        end
    end
    return nil
end

--- 确认当前中心项（点击中心项 / 宿主程序化确认）
function CenterSnapSelector:ConfirmSelected()
    local item = self.items_[self.selectedIndex_]
    if not item then
        return
    end
    if item.enabled == false then
        if InputDebug.IsEnabled() then
            InputDebug.Log("SnapSelector 禁用项不可提交 index=%d", self.selectedIndex_)
        end
        return
    end
    if InputDebug.IsEnabled() then
        InputDebug.Log("SnapSelector 提交 index=%d text=%s",
            self.selectedIndex_, tostring(item.text))
    end
    if self.onConfirm then
        self.onConfirm(self.selectedIndex_, item)
    end
end

return CenterSnapSelector
