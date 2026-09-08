-- ============================================================================
-- ScrollListView：通用纵向滚动列表（移动端触控优先）
-- 供 SaveLoadView（32 存档槽）与 InventoryView（32 背包格）复用。
--
-- 设计要点：
--   1. 输入走 UI.Input 全局指针监听（与摇杆同一机制），不依赖引擎
--      findWidgetAt hit-test（挂载层子树 hit-test 失效的已知问题）。
--   2. 拖动 / 点击判定：按下后位移超过 CONFIG.dragThresholdPx（屏幕像素）
--      判定为滚动，不触发格子点击；未超过才在松手时触发 onItemTap。
--   3. 多点触控：只有最先按下列表的那根手指（capturedPointerId_）控制列表。
--   4. 拖动一旦开始，手指短暂移出列表区域仍保持此次拖动，直到松手/取消；
--      但新的按下必须落在可视区域内且在 16:9 安全画面内。
--   5. 内容不足一屏时 maxScroll = 0，不产生无意义滚动。
--   6. 格子控件按需一次性创建（一个模板 + 一份绑定逻辑），Refresh 只重绑。
--   7. 暂停/关闭/切换状态时宿主调用 SetEnabled(false)/Destroy 取消触摸捕获
--      并解绑输入。
--   8. 支持 cols 网格布局（cols=1 单列 / cols=4 等 4×N 网格）：内容高度按
--      行数算，命中按行列算，ScrollToIndex 按行定位。
--   9. 可视区域矩形回退：构造数值矩形 + 父控件绝对位置（真实端父控件已布局
--      时得到正确屏幕位置；headless 父布局为 0 时保持纯数值矩形，测试不变）。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Display = require("Core/Display")
local InputDebug = require("Core/InputDebug")

---@class ScrollListView
local ScrollListView = {}
ScrollListView.__index = ScrollListView

-- 统一配置（拖动判定阈值单位为屏幕像素）
ScrollListView.CONFIG = {
    dragThresholdPx = 10,   -- 拖动判定阈值（屏幕像素）
    wheelStep = 40,         -- 鼠标滚轮单步滚动量（基准像素，开发测试输入）
    scrollbarWidth = 4,     -- 滚动条宽度（基准像素，仅位置提示）
    minThumbHeight = 24,    -- 滚动条滑块最小高度
}

--- 创建一个滚动列表。
---@param opts table {
---   itemHeight: number,              格子高度（基准像素）
---   itemGap: number,                 格子间距（基准像素）
---   left/top/width/height: number|string, 可视区域在父容器内的位置与尺寸
---   backgroundColor: table|nil,       可视区域底色（可选）
---   buildCell: fun(index:number):table 创建格子模板，返回 cell 对象（含 root）
---   bindCell: fun(cell:table, index:number, data:any) 把数据绑定到格子
---   onItemTap: fun(index:number)|nil 轻触格子回调（1-based）
---   emptyText: string|nil            数据为空时的提示文字
--- }
---@return ScrollListView
function ScrollListView.New(opts)
    local self = setmetatable({}, ScrollListView)
    self:init(opts)
    return self
end

function ScrollListView:init(opts)
    self.itemHeight_ = opts.itemHeight or 56
    self.itemGap_ = opts.itemGap or 6
    self.cols_ = opts.cols or 1
    -- 列间隙：基准像素数值（Yoga gap 不支持百分比）
    self.colGap_ = opts.colGap or opts.itemGap or 6
    ---@type Widget|nil 宿主可视区父控件（提供绝对位置回退；真实端输入依赖）
    self.parentRef_ = opts.parent or nil
    -- 网格列命中的水平基准宽（基准像素）：默认视口宽；视口含右侧滚动条
    -- 留位（content right=8）时传 contentWidth 使列命中与内容列对齐
    self.contentWidth_ = opts.contentWidth or nil
    self.styleRect_ = {
        left = opts.left or 0,
        top = opts.top or 0,
        width = opts.width or 200,
        height = opts.height or 300,
        backgroundColor = opts.backgroundColor,
    }
    self.buildCell_ = opts.buildCell
    self.bindCell_ = opts.bindCell
    self.onItemTap = opts.onItemTap
    self.emptyText_ = opts.emptyText or "暂无内容"
    ---@type any[]
    self.items_ = {}
    ---@type table[] cell 对象数组（{ root, ...自定义引用 }）
    self.cells_ = {}
    ---@type Widget|nil
    self.viewport_ = nil
    ---@type Widget|nil
    self.content_ = nil
    ---@type Widget|nil
    self.scrollbarThumb_ = nil
    ---@type Widget|nil
    self.emptyLabel_ = nil
    self.scrollY_ = 0
    self.enabled_ = true
    self.capturedPointerId_ = nil
    self.scrolling_ = false
    self.downBaseX_ = 0
    self.downBaseY_ = 0
    self.downRawX_ = 0
    self.downRawY_ = 0
    self.prevBaseY_ = 0
    ---@type number[]
    self.listenerIds_ = {}
    return self
end

-- ---------------------------------------------------------------------------
-- 构建
-- ---------------------------------------------------------------------------

--- 构建可视区域控件（宿主自行 AddChild 到任意父容器）。
---@return Widget viewport
function ScrollListView:Build()
    self.content_ = UI.Panel {
        id = "scrollListContent",
        position = "absolute",
        left = 0,
        right = 8, -- 给滚动条留位
        top = 0,
        flexDirection = "column",
        gap = self.itemGap_,
        pointerEvents = "box-none",
    }

    self.scrollbarThumb_ = UI.Panel {
        id = "scrollListThumb",
        position = "absolute",
        right = 1,
        top = 0,
        width = ScrollListView.CONFIG.scrollbarWidth,
        height = ScrollListView.CONFIG.minThumbHeight,
        backgroundColor = { 255, 255, 255, 90 },
        borderRadius = 2,
        pointerEvents = "none",
        visible = false,
    }

    self.emptyLabel_ = UI.Label {
        id = "scrollListEmpty",
        text = self.emptyText_,
        fontSize = 15,
        fontColor = { 200, 200, 210, 180 },
        textAlign = "center",
        position = "absolute",
        left = 0,
        right = 0,
        top = "42%",
        pointerEvents = "none",
        visible = false,
    }

    self.viewport_ = UI.Panel {
        id = "scrollListViewport",
        position = "absolute",
        left = self.styleRect_.left,
        top = self.styleRect_.top,
        width = self.styleRect_.width,
        height = self.styleRect_.height,
        overflow = "hidden",
        -- 宿主可提供不透明底色，用来遮住旧稿中烘焙在背景图里的列表项。
        backgroundColor = self.styleRect_.backgroundColor,
        pointerEvents = "box-none",
        children = {
            self.content_,
            self.scrollbarThumb_,
            self.emptyLabel_,
        },
    }

    -- 鼠标滚轮（开发测试输入保留；手机端不依赖滚轮）
    self.viewport_.OnWheel = function(_, dx, dy)
        self:ScrollBy(-dy * ScrollListView.CONFIG.wheelStep)
    end

    self:RegisterInput()
    self:RebuildCells()
    self:ApplyScroll()
    return self.viewport_
end

-- ---------------------------------------------------------------------------
-- 数据与刷新
-- ---------------------------------------------------------------------------

--- 设置数据列表（随后调用 Refresh 生效，或直接调用本方法内部自动刷新）
---@param items any[]
function ScrollListView:SetItems(items)
    self.items_ = items or {}
    self:Refresh()
end

---@return any[]
function ScrollListView:GetItems()
    return self.items_
end

---@return number
function ScrollListView:GetItemCount()
    return #self.items_
end

--- 设置格子高度与间距（重建格子布局）
---@param itemHeight number
---@param gap number
function ScrollListView:SetItemLayout(itemHeight, gap)
    self.itemHeight_ = itemHeight
    self.itemGap_ = gap or 0
    if self.content_ then
        self.content_:SetStyle({ gap = self.itemGap_ })
    end
    self:RebuildCells()
    self:ApplyScroll()
end

-- Resize existing row widgets together with hit-test metrics; do not recreate input listeners.
function ScrollListView:SetGridMetrics(itemHeight, rowGap, colGap)
    local oldStride = self.itemHeight_ + self.itemGap_
    local scrollRows = oldStride > 0 and self.scrollY_ / oldStride or 0
    self.itemHeight_, self.itemGap_, self.colGap_ = itemHeight, rowGap, colGap
    if self.content_ then
        self.content_:SetStyle({ gap=rowGap, right=0 })
        for _,row in ipairs(self.content_:GetChildren()) do
            row:SetStyle({height=itemHeight,gap=colGap})
        end
    end
    self.scrollY_ = scrollRows * (itemHeight + rowGap)
    self:ApplyScroll()
end

--- 列间隙（基准像素数值）
---@return number
function ScrollListView:GetColGapPx()
    return type(self.colGap_) == "number" and self.colGap_ or 0
end

--- 网格列命中的水平基准宽：显式 contentWidth 优先，否则视口宽
---@return number
function ScrollListView:GetContentWidth()
    if self.contentWidth_ then
        return self.contentWidth_
    end
    local rect = self:GetViewportRect()
    return rect and rect.w or 0
end

--- 内容总行数（cols 网格：每行 cols 个）
---@return number
function ScrollListView:GetRowCount()
    local cols = math.max(1, self.cols_)
    return math.ceil(#self.items_ / cols)
end

--- 内容总高度（按行数算；cols=1 时退化为原单列公式）
---@return number
function ScrollListView:GetContentHeight()
    local rows = self:GetRowCount()
    if rows == 0 then
        return 0
    end
    return rows * self.itemHeight_ + (rows - 1) * self.itemGap_
end

--- 可视区域高度（基准像素）
---@return number
function ScrollListView:GetViewportHeight()
    -- 显式数值高度是宿主给出的权威视口尺寸。布局首帧前 content 可能暂时
    -- 把 viewport 撑到内容高度，若先读绝对布局会误判成“无需滚动”。
    if type(self.styleRect_.height) == "number" then
        return self.styleRect_.height
    end
    if self.viewport_ then
        local l = self.viewport_:GetAbsoluteLayout()
        if l and l.h and l.h > 0 then
            return l.h
        end
    end
    return 0
end

---@return number 最大可滚动距离（内容不足一屏时为 0）
function ScrollListView:GetMaxScroll()
    return math.max(0, self:GetContentHeight() - self:GetViewportHeight())
end

--- 刷新列表：数据变化后重算滚动范围并重新绑定格子（保持当前滚动位置，
--- 超出新范围时钳制）。
function ScrollListView:Refresh()
    self:RebuildCells()
    -- 数据更新后重新计算滚动范围，并钳制当前位置
    self.scrollY_ = math.max(0, math.min(self.scrollY_, self:GetMaxScroll()))
    self:ApplyScroll()
end

--- 按当前数据重建格子控件（一个模板 + 一份绑定逻辑；数量变化才重建）。
--- cols=1 单列；cols>1 时每行一个行容器（等分 cols 格，末行不足补占位格
--- 保持等宽）。
function ScrollListView:RebuildCells()
    if not self.content_ then
        return
    end
    local count = #self.items_
    local cols = math.max(1, self.cols_)
    -- 数量不一致才整体重建；否则只重绑
    if #self.cells_ ~= count then
        self.content_:ClearChildren()
        self.cells_ = {}
        if cols == 1 then
            for i = 1, count do
                local cell = self.buildCell_ and self.buildCell_(i) or { root = UI.Panel {} }
                cell.root:SetStyle({ width = "100%", height = self.itemHeight_, flexShrink = 0 })
                self.cells_[i] = cell
                self.content_:AddChild(cell.root)
            end
        else
            for r = 1, self:GetRowCount() do
                local rowChildren = {}
                for c = 1, cols do
                    local i = (r - 1) * cols + c
                    if i <= count then
                        local cell = self.buildCell_ and self.buildCell_(i) or { root = UI.Panel {} }
                        cell.root:SetStyle({
                            flexGrow = 1, flexBasis = 0, flexShrink = 1, height = "100%",
                        })
                        self.cells_[i] = cell
                        rowChildren[c] = cell.root
                    else
                        -- 末行占位：保持等宽网格
                        rowChildren[c] = UI.Panel {
                            flexGrow = 1, flexBasis = 0, flexShrink = 1,
                            pointerEvents = "none",
                        }
                    end
                end
                local row = UI.Panel {
                    flexDirection = "row",
                    gap = self.colGap_,
                    width = "100%",
                    height = self.itemHeight_,
                    flexShrink = 0,
                    pointerEvents = "box-none",
                    children = rowChildren,
                }
                self.content_:AddChild(row)
            end
        end
    end
    if self.bindCell_ then
        for i = 1, count do
            self.bindCell_(self.cells_[i], i, self.items_[i])
        end
    end
    if self.emptyLabel_ then
        self.emptyLabel_:SetVisible(count == 0)
    end
end

-- ---------------------------------------------------------------------------
-- 滚动位置
-- ---------------------------------------------------------------------------

--- 取得当前滚动位置（内容顶部相对可视区域顶部的偏移，基准像素）
---@return number
function ScrollListView:GetScrollPosition()
    return self.scrollY_
end

--- 恢复/设置滚动位置（自动钳制在有效范围内）
---@param y number
function ScrollListView:SetScrollPosition(y)
    self.scrollY_ = math.max(0, math.min(y or 0, self:GetMaxScroll()))
    self:ApplyScroll()
end

--- 相对滚动
---@param deltaY number
function ScrollListView:ScrollBy(deltaY)
    self:SetScrollPosition(self.scrollY_ + (deltaY or 0))
end

--- 定位到指定格子（该格子所在行顶部对齐可视区域顶部，自动钳制）
---@param index number 1-based
function ScrollListView:ScrollToIndex(index)
    local i = math.max(1, math.min(index or 1, math.max(1, #self.items_)))
    local cols = math.max(1, self.cols_)
    local row = math.floor((i - 1) / cols)
    local y = row * (self.itemHeight_ + self.itemGap_)
    self:SetScrollPosition(y)
end

--- 滚动到底部
function ScrollListView:ScrollToBottom()
    self:SetScrollPosition(self:GetMaxScroll())
end

--- 应用滚动偏移 + 滚动条位置
function ScrollListView:ApplyScroll()
    if self.content_ then
        self.content_:SetStyle({ top = -self.scrollY_ })
    end
    if not self.scrollbarThumb_ then
        return
    end
    local maxScroll = self:GetMaxScroll()
    if maxScroll <= 0 then
        self.scrollbarThumb_:SetVisible(false)
        return
    end
    local viewH = self:GetViewportHeight()
    local contentH = self:GetContentHeight()
    local thumbH = math.max(ScrollListView.CONFIG.minThumbHeight,
        viewH * viewH / math.max(1, contentH))
    local trackSpace = viewH - thumbH
    local thumbTop = trackSpace * (self.scrollY_ / maxScroll)
    self.scrollbarThumb_:SetVisible(true)
    self.scrollbarThumb_:SetStyle({ top = thumbTop, height = thumbH })
end

-- ---------------------------------------------------------------------------
-- 输入
-- ---------------------------------------------------------------------------

--- 启用/禁用输入。禁用时立即取消当前触摸捕获（暂停/关闭/切状态时调用）。
---@param enabled boolean
function ScrollListView:SetEnabled(enabled)
    if enabled == self.enabled_ then
        return
    end
    self.enabled_ = enabled
    if not enabled then
        self:CancelCapture()
    end
end

---@return boolean
function ScrollListView:IsEnabled()
    return self.enabled_
end

---@return boolean 是否正在按住/拖动
function ScrollListView:IsCapturing()
    return self.capturedPointerId_ ~= nil
end

---@return boolean 当前捕获是否已进入滚动判定
function ScrollListView:IsScrolling()
    return self.scrolling_
end

function ScrollListView:RegisterInput()
    self.listenerIds_[1] = UI.Input.On("PointerDown", function(event)
        self:OnPointerDown(event)
    end, 20)
    self.listenerIds_[2] = UI.Input.On("PointerMove", function(event)
        self:OnPointerMove(event)
    end, 20)
    self.listenerIds_[3] = UI.Input.On("PointerUp", function(event)
        self:OnPointerUp(event)
    end, 20)
    self.listenerIds_[4] = UI.Input.On("PointerCancel", function(event)
        self:OnPointerCancel(event)
    end, 20)
end

--- 销毁与解绑输入（宿主退出/关闭时调用；之后不再响应任何指针事件）
function ScrollListView:Destroy()
    self:CancelCapture()
    for _, id in ipairs(self.listenerIds_) do
        UI.Input.Off("PointerDown", id)
        UI.Input.Off("PointerMove", id)
        UI.Input.Off("PointerUp", id)
        UI.Input.Off("PointerCancel", id)
    end
    self.listenerIds_ = {}
    self.viewport_ = nil
    self.content_ = nil
    self.scrollbarThumb_ = nil
    self.emptyLabel_ = nil
    self.cells_ = {}
end

--- 全局指针事件坐标为「屏幕像素」，布局为「基准像素」；
--- 与 StateStack/摇杆一致按 UI.GetScale() 归一化。
---@param event table
---@return number baseX, number baseY
function ScrollListView:ToBasePixel(event)
    local x, y = event.x, event.y
    local scale = UI.GetScale()
    if scale and scale > 0 and scale ~= 1 then
        x = x / scale
        y = y / scale
    end
    return x, y
end

--- 解析 styleRect 的尺寸/偏移分量（数值原样；百分比相对父矩形）。
---@param v number|string
---@param base number
---@return number
local function ResolveSize(v, base)
    if type(v) == "number" then
        return v
    end
    local pct = tonumber(tostring(v):match("^([%d.]+)%%$"))
    if pct then
        return base * pct / 100
    end
    return base
end

--- 可视区域绝对矩形（基准像素）。
--- 优先级：① 渲染后的绝对布局；② 父控件绝对布局 + styleRect 解析
--- （真实端首帧/百分比布局未就绪时仍能得到正确屏幕位置，修复「真实端
--- 拖不动」）；③ 纯数值 styleRect（headless 纯逻辑测试回退）。
---@return table|nil { x, y, w, h }
function ScrollListView:GetViewportRect()
    if self.viewport_ then
        local l = self.viewport_:GetAbsoluteLayout()
        if l and l.w and l.w > 0 and l.h and l.h > 0 then
            return l
        end
    end
    local r = self.styleRect_
    if self.parentRef_ then
        local pl = self.parentRef_:GetAbsoluteLayout()
        if pl and pl.w and pl.w > 0 and pl.h and pl.h > 0 then
            local w = ResolveSize(r.width, pl.w)
            local h = ResolveSize(r.height, pl.h)
            local x = pl.x + ResolveSize(r.left, pl.w)
            local y = pl.y + ResolveSize(r.top, pl.h)
            return { x = x, y = y, w = w, h = h }
        end
    end
    if type(r.left) == "number" and type(r.top) == "number"
        and type(r.width) == "number" and type(r.height) == "number" then
        return { x = r.left, y = r.top, w = r.width, h = r.height }
    end
    return nil
end

function ScrollListView:OnPointerDown(event)
    if not self.enabled_ or self.capturedPointerId_ ~= nil then
        return
    end
    -- 鼠标只响应左键（触摸不受此限制）
    if event.pointerType == "mouse" and event.button ~= nil and event.button ~= MOUSEB_LEFT then
        return
    end
    local bx, by = self:ToBasePixel(event)
    -- 16:9 安全画面外不接收新的点击（黑边区域）
    if not Display.IsPointInSafeArea(bx, by) then
        return
    end
    local rect = self:GetViewportRect()
    if not rect then
        return
    end
    if InputDebug.IsEnabled() then
        InputDebug.Log("ScrollList 按下 base=(%s,%s) 视口=(%s,%s,%s,%s)%s",
            bx, by, rect.x, rect.y, rect.w, rect.h,
            (bx >= rect.x and bx <= rect.x + rect.w and by >= rect.y and by <= rect.y + rect.h)
                and " 命中" or " 拒绝")
    end
    if bx < rect.x or bx > rect.x + rect.w or by < rect.y or by > rect.y + rect.h then
        return
    end
    self.capturedPointerId_ = event.pointerId
    self.scrolling_ = false
    self.downBaseX_ = bx
    self.downBaseY_ = by
    self.downRawX_ = event.x
    self.downRawY_ = event.y
    self.prevBaseY_ = by
end

function ScrollListView:OnPointerMove(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    local bx, by = self:ToBasePixel(event)
    if not self.scrolling_ then
        -- 拖动判定阈值：屏幕像素
        local rawDist = math.abs(event.y - self.downRawY_) + math.abs(event.x - self.downRawX_)
        if rawDist > ScrollListView.CONFIG.dragThresholdPx then
            self.scrolling_ = true
            -- 从当前位置开始累计，避免越过阈值瞬间跳变
            self.prevBaseY_ = by
        end
        return
    end
    -- 拖动已开始：手指短暂移出列表区域仍保持此次拖动
    local deltaY = self.prevBaseY_ - by
    self.prevBaseY_ = by
    if deltaY ~= 0 then
        self:ScrollBy(deltaY)
    end
end

function ScrollListView:OnPointerUp(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    local wasScrolling = self.scrolling_
    local bx, by = self:ToBasePixel(event)
    self:ReleaseCapture()
    if wasScrolling then
        return -- 滚动不触发格子点击
    end
    -- 轻触且未超过阈值 → 命中格子
    local index = self:HitTestCell(bx, by)
    if index then
        if InputDebug.IsEnabled() then
            InputDebug.Log("ScrollList 轻触格子 index=%d", index)
        end
        if self.onItemTap then
            self.onItemTap(index)
        end
    end
end

function ScrollListView:OnPointerCancel(event)
    if event.pointerId ~= self.capturedPointerId_ then
        return
    end
    self:ReleaseCapture()
end

function ScrollListView:ReleaseCapture()
    self.capturedPointerId_ = nil
    self.scrolling_ = false
end

--- 取消当前触摸捕获（不触发点击）
function ScrollListView:CancelCapture()
    self:ReleaseCapture()
end

--- 基准像素坐标命中的格子下标（可视区域外/空隙/超界返回 nil）
---@param bx number
---@param by number
---@return number|nil
function ScrollListView:HitTestCell(bx, by)
    local rect = self:GetViewportRect()
    if not rect then
        return nil
    end
    if bx < rect.x or bx > rect.x + rect.w or by < rect.y or by > rect.y + rect.h then
        return nil
    end
    local localX = bx - rect.x
    local localY = (by - rect.y) + self.scrollY_
    local stride = self.itemHeight_ + self.itemGap_
    if stride <= 0 then
        return nil
    end
    local row = math.floor(localY / stride) + 1
    -- 落在行之间的空隙不算命中
    local rowTop = (row - 1) * stride
    if localY - rowTop > self.itemHeight_ then
        return nil
    end
    local cols = math.max(1, self.cols_)
    if cols == 1 then
        local index = row
        if index < 1 or index > #self.items_ then
            return nil
        end
        return index
    end
    -- 网格：按列宽（含列间隙）等分；水平基准为内容宽（视口减去滚动条留位）
    local colGap = self:GetColGapPx()
    local cw = self:GetContentWidth()
    local colStride = (cw - (cols - 1) * colGap) / cols + colGap
    local col = math.floor(localX / colStride) + 1
    if col < 1 or col > cols then
        return nil
    end
    local colLeft = (col - 1) * colStride
    local colW = colStride - colGap
    if localX - colLeft > colW then
        return nil -- 列间隙
    end
    local index = (row - 1) * cols + col
    if index < 1 or index > #self.items_ then
        return nil
    end
    return index
end

--- 测试/诊断用：模拟鼠标滚轮
---@param dy number
function ScrollListView:SimulateWheel(dy)
    self:ScrollBy(-dy * ScrollListView.CONFIG.wheelStep)
end

--- 每帧调用：布局在首次渲染后才有效（百分比尺寸视口），布局就绪/变化时
--- 重新钳制滚动位置并刷新滚动条。
function ScrollListView:UpdateLayout()
    if not self.viewport_ then
        return
    end
    local h = self:GetViewportHeight()
    if h <= 0 then
        return
    end
    if h ~= self.lastLayoutHeight_ then
        self.lastLayoutHeight_ = h
        self.scrollY_ = math.max(0, math.min(self.scrollY_, self:GetMaxScroll()))
        self:ApplyScroll()
    end
end

return ScrollListView
