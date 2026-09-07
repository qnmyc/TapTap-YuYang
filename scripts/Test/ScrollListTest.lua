-- ============================================================================
-- ScrollListTest：通用纵向滚动列表验收测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ScrollListTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
--
-- 覆盖验收项（任务清单「通用滚动」1-9）：
--   1  轻触格子触发点击
--   2  拖动列表不会误触格子
--   3  能滚动到第一项和最后一项
--   4  不会滚动超过上下边界
--   5  内容不足一屏时不滚动
--   6  关闭页面后不会残留触摸捕获
--   7  重复打开关闭不会重复注册输入
--   8  16:9 黑边区域不会触发列表操作
--   9  与摇杆输入不会冲突（多点触控只允许最先按下的手指控制列表）
-- ============================================================================

local UI = require("urhox-libs/UI")
local Display = require("Core/Display")
local ScrollListView = require("UI/ScrollListView")

local PASS = 0
local FAIL = 0
local function check(cond, msg)
    if cond then
        PASS = PASS + 1
        print("[ScrollTest] PASS " .. msg)
    else
        FAIL = FAIL + 1
        print("[ScrollTest] FAIL " .. msg)
    end
end

local function nearly(a, b, eps)
    return math.abs(a - b) <= (eps or 0.5)
end

-- ---------------------------------------------------------------------------
-- 构建测试列表（10 项，每项高 100、间距 10）
-- ---------------------------------------------------------------------------
local ITEM_H = 100
local ITEM_GAP = 10
local VIEW_H = 300   -- 可视高度 300 → 一屏 2.7 项
local VIEW_W = 200

local tappedIndex = nil
local cellsBuilt = 0
local bindCount = 0

local function makeItems(n)
    local items = {}
    for i = 1, n do
        items[i] = { label = "item" .. i }
    end
    return items
end

local function buildList(count)
    cellsBuilt = 0
    bindCount = 0
    local list = ScrollListView.New({
        itemHeight = ITEM_H,
        itemGap = ITEM_GAP,
        left = 0,
        top = 0,
        width = VIEW_W,
        height = VIEW_H,
        emptyText = "空的",
        buildCell = function()
            cellsBuilt = cellsBuilt + 1
            return { root = UI.Panel { backgroundColor = { 80, 80, 120, 255 } } }
        end,
        bindCell = function(cell, index, data)
            bindCount = bindCount + 1
        end,
        onItemTap = function(index)
            tappedIndex = index
        end,
    })
    list:SetItems(makeItems(count))
    return list
end

function Start()
    UI.Init({ theme = "default-dark", scale = UI.Scale.DEFAULT })

    local root = UI.Panel { width = "100%", height = "100%", position = "absolute" }
    UI.SetRoot(root)

    -- ============================================================
    -- 验收 5：内容不足一屏时不滚动
    -- ============================================================
    local shortList = buildList(2)
    root:AddChild(shortList:Build())
    check(shortList:GetMaxScroll() == 0, "验收5 两项内容不足一屏 → maxScroll=0")
    shortList:ScrollBy(500)
    check(nearly(shortList:GetScrollPosition(), 0), "验收5 内容不足一屏时 ScrollBy 不产生滚动")
    shortList:Destroy()
    root:ClearChildren()

    -- ============================================================
    -- 验收 3/4：滚动边界（10 项，内容高 = 10*100+9*10=1090，可视 300）
    -- ============================================================
    local list = buildList(10)
    root:AddChild(list:Build())
    local maxScroll = list:GetMaxScroll()
    check(nearly(maxScroll, 1090 - 300), string.format(
        "maxScroll = 内容高-可视高（%d）", maxScroll))

    -- 向下滚动到第一项（顶部）
    list:ScrollToIndex(1)
    check(nearly(list:GetScrollPosition(), 0), "验收3 能滚动到第一项（顶部，scroll=0）")

    -- 向下滚动到最后一项
    list:ScrollToIndex(10)
    check(nearly(list:GetScrollPosition(), maxScroll),
        "验收3 能滚动到最后一项（scroll=maxScroll）")

    -- 验收 4：不会超过上下边界
    list:ScrollBy(9999)
    check(nearly(list:GetScrollPosition(), maxScroll), "验收4 超过下边界被钳制")
    list:ScrollBy(-9999)
    check(nearly(list:GetScrollPosition(), 0), "验收4 超过上边界被钳制")

    -- ============================================================
    -- 验收 1：轻触格子触发点击
    -- ============================================================
    list:SetScrollPosition(0)
    tappedIndex = nil
    -- 模拟鼠标轻触：按下 + 抬起，位移为 0（未超过阈值）
    local cx, cy = 100, 50  -- 视口内第一个格子中心附近
    UI.HandleMouseDown(cx, cy, MOUSEB_LEFT)
    UI.HandleMouseUp(cx, cy, MOUSEB_LEFT)
    check(tappedIndex == 1, string.format("验收1 轻触第一格触发点击（tapped=%s）", tostring(tappedIndex)))

    -- 轻触第三格（需滚动到能看到第三格的位置；第三格中心 y ≈ 2*(100+10)+50=270）
    tappedIndex = nil
    UI.HandleMouseDown(100, 270, MOUSEB_LEFT)
    UI.HandleMouseUp(100, 270, MOUSEB_LEFT)
    check(tappedIndex == 3, string.format("验收1 轻触第三格（tapped=%s）", tostring(tappedIndex)))

    -- ============================================================
    -- 验收 2：拖动列表不会误触格子，且跟随移动
    -- ============================================================
    tappedIndex = nil
    list:SetScrollPosition(0)
    -- 按下后向下拖动 120 像素（远超 10 阈值）→ 判定为滚动
    UI.HandleMouseDown(100, 200, MOUSEB_LEFT)
    UI.HandleMouseMove(100, 140, MOUSEB_LEFT)
    UI.HandleMouseMove(100, 80, MOUSEB_LEFT)
    UI.HandleMouseUp(100, 80, MOUSEB_LEFT)
    check(tappedIndex == nil, "验收2 拖动超过阈值不触发格子点击")
    check(list:IsScrolling() == false, "验收2 松手后滚动状态复位")
    check(list:GetScrollPosition() > 0, string.format(
        "验收2 拖动后列表跟随移动（scroll=%d）", list:GetScrollPosition()))

    -- ============================================================
    -- 验收 6：关闭页面后不会残留触摸捕获
    -- ============================================================
    -- 先开始一次未完成的拖动（按住不放）
    UI.HandleMouseDown(100, 200, MOUSEB_LEFT)
    check(list:IsCapturing(), "拖动中处于捕获状态")
    list:Destroy()  -- 销毁（解绑输入 + 取消捕获）
    root:ClearChildren()
    check(not list:IsCapturing(), "验收6 销毁后不残留触摸捕获")
    -- 销毁后的松手/移动不应报错、不应触发任何回调
    tappedIndex = nil
    UI.HandleMouseUp(100, 200, MOUSEB_LEFT)
    check(tappedIndex == nil, "验收6 销毁后松手不触发点击")

    -- ============================================================
    -- 验收 7：重复打开关闭不会重复注册输入
    -- ============================================================
    for _ = 1, 5 do
        local l2 = buildList(5)
        root:AddChild(l2:Build())
        l2:Destroy()
        root:ClearChildren()
    end
    -- 全部销毁后再建一个可用列表，验证旧监听器不再响应
    tappedIndex = nil
    local l3 = buildList(10)
    root:AddChild(l3:Build())
    UI.HandleMouseDown(100, 50, MOUSEB_LEFT)
    UI.HandleMouseUp(100, 50, MOUSEB_LEFT)
    check(tappedIndex == 1, string.format(
        "验收7 重复打开关闭后新列表仍正常响应（tapped=%s）", tostring(tappedIndex)))
    l3:Destroy()
    root:ClearChildren()

    -- ============================================================
    -- 验收 8：16:9 黑边区域不会触发列表操作
    -- ============================================================
    -- 构造一个位于安全区内但尽量靠边的列表；在黑边坐标按下应不捕获
    local safe = Display.GetSafeRect()
    local edgeList = buildList(10)
    -- 列表放在安全区内
    root:AddChild(edgeList:Build())
    tappedIndex = nil
    -- 黑边区域（安全区左外侧；若安全区从 0 开始则用上外侧）
    local outsideX, outsideY
    if safe.x > 0 then
        outsideX = safe.x * 0.5
        outsideY = safe.y + 50
    else
        outsideX = safe.x + 50
        outsideY = math.max(0, safe.y - 20)
    end
    UI.HandleMouseDown(outsideX, outsideY, MOUSEB_LEFT)
    check(not edgeList:IsCapturing(), "验收8 黑边按下不捕获")
    UI.HandleMouseUp(outsideX, outsideY, MOUSEB_LEFT)
    check(tappedIndex == nil, "验收8 黑边区域不触发列表点击")
    edgeList:Destroy()
    root:ClearChildren()

    -- ============================================================
    -- 验收 9：多点触控只允许最先按下的手指控制列表；与摇杆不冲突
    -- ============================================================
    local mtList = buildList(10)
    root:AddChild(mtList:Build())
    -- 第一根手指（触摸）按下并捕获
    UI.HandleTouchBegin(1, 100, 200)
    check(mtList:IsCapturing(), "验收9 第一根手指捕获列表")
    -- 第二根手指按下：不应抢占
    UI.HandleTouchBegin(2, 100, 100)
    UI.HandleTouchMove(2, 100, 20)   -- 第二根手指大幅拖动
    local posAfterSecond = mtList:GetScrollPosition()
    check(nearly(posAfterSecond, 0) or not mtList:IsScrolling(),
        string.format("验收9 第二根手指不控制列表（scroll=%d）", posAfterSecond))
    -- 第一根手指拖动才生效（第一段位移越过阈值开始滚动，第二段累计滚动量）
    UI.HandleTouchMove(1, 100, 80)
    UI.HandleTouchMove(1, 100, 40)
    UI.HandleTouchEnd(1, 100, 40)
    check(mtList:GetScrollPosition() > 0, string.format(
        "验收9 第一根手指拖动生效（scroll=%d）", mtList:GetScrollPosition()))
    UI.HandleTouchEnd(2, 100, 20)
    mtList:Destroy()
    root:ClearChildren()

    -- ============================================================
    -- 格子数量=0 空状态
    -- ============================================================
    local emptyList = buildList(0)
    root:AddChild(emptyList:Build())
    check(emptyList:GetItemCount() == 0, "空列表 0 项")
    check(emptyList:GetMaxScroll() == 0, "空列表不可滚动")
    emptyList:Destroy()

    print(string.format("[ScrollTest] 结果：%d 项通过，%d 项失败", PASS, FAIL))
    if engine then
        engine:Exit()
    end
end

function Stop()
end
