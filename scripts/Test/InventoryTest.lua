-- ============================================================================
-- InventoryTest：背包系统 + 32 槽存档全链路测试（开发用，勿删）
-- 运行：UrhoXRuntime Test/InventoryTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 覆盖：
--   A. InventoryModel 单元（注册/堆叠/上限/错误码/序列化/存档校验/监听器）
--   B. 存档兼容（v2 无背包字段→空背包；v3 垃圾条目过滤；超容量截断）
--   C. SaveSystem 32 槽（SLOT_COUNT=32 / 槽位 ID 规范化 / 文件名 / 最近槽位）
--   D. 集成：EXPLORATION 内 app:AddItem 注入 → 存档 → 读档恢复 → 背包覆盖层
--      （总量 32 格 / 框内 4×4=16 格可视 / 返回按钮 / 点选详情 / ESC 两级 /
--      容量标签 / 摇杆阻断）
--   E. ScrollListView 单列真实输入（触摸轻触 / 拖动滚动 / 禁用 / 间隙）
--   F. ScrollListView 4 列网格输入（行列命中 / 列间隙不命中 / 网格拖动 /
--      按行定位）
--
-- 确定性说明：界面交互走直接调用（view:OnItemTap / OnKeyDown），与既有
-- 测试一致（headless 合成点击对挂树控件存在双重触发差异）；
-- ScrollListView 输入走 UI.HandleTouchBegin/Move/End 真实全局路径
-- （该组件输入只注册在 UI.Input，无引擎 hit-test 双路径问题）。
-- ============================================================================

local GameApp = require("GameApp")
local GameSession = require("Core/GameSession")
local InventoryModel = require("Core/InventoryModel")
local SaveSystem = require("Core/SaveSystem")
local TestItemData = require("Data/TestItemData")
local ScrollListView = require("UI/ScrollListView")
local HudView = require("UI/HudView")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local phase_ = 0
local fail_ = 0
local passed_ = 0

local TEST_SLOT = 7 -- 避开 AutoTest(1-3)/FlowTest(1)/OfficialStoryTest(5) 使用的槽位

local function check(cond, msg)
    if cond then
        passed_ = passed_ + 1
        print("[InventoryTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[InventoryTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

-- ---------------------------------------------------------------------------
-- A. InventoryModel 单元测试（独立实例，不依赖 app 会话）
-- ---------------------------------------------------------------------------
local function RunModelUnitTests()
    print("[InventoryTest] === A. InventoryModel 单元 ===")
    check(InventoryModel.CAPACITY == 32, "A1 背包容量上限 = 32")

    -- 注册与查询
    InventoryModel.RegisterDefinition({ item_id = "ut_item", name = "单测物品", max_stack = 3 })
    check(InventoryModel.GetDefinition("ut_item") ~= nil, "A2 注册后可查询定义")
    check(InventoryModel.GetDefinition("ut_item").max_stack == 3, "A3 max_stack 规范化")
    InventoryModel.RegisterDefinition({ item_id = "" }) -- 非法 → 忽略不崩
    check(true, "A4 非法定义安全忽略")

    local m = InventoryModel.New()
    check(m:GetCapacity() == 32 and m:GetUsedSlots() == 0, "A5 新模型空背包 32 容量")

    -- 添加 / 堆叠合并
    local ok = m:AddItem("ut_item", 2)
    check(ok and m:GetItemCount("ut_item") == 2, "A6 添加 2 个成功")
    ok = m:AddItem("ut_item", 1)
    check(ok and m:GetItemCount("ut_item") == 3 and m:GetUsedSlots() == 1,
        "A7 合并到同一堆叠（3/3，1 格）")

    -- 可溢出多堆叠设计：达到单格上限后新数量占用第二格（不丢物品）
    local ok2, _, code = m:AddItem("ut_item", 1)
    check(ok2, "A8 满堆叠后新数量占用第二格（成功）")
    check(m:GetItemCount("ut_item") == 4 and m:GetUsedSlots() == 2,
        "A9 多堆叠：总量 4，占 2 格（3+1）")

    -- 未知物品 / 非法数量
    ok2, _, code = m:AddItem("not_exist", 1)
    check(not ok2 and code == InventoryModel.ERR.UNKNOWN_ITEM, "A10 未知物品拒绝")
    ok2, _, code = m:AddItem("ut_item", 0)
    check(not ok2 and code == InventoryModel.ERR.INVALID_COUNT, "A11 数量 0 拒绝")
    ok2, _, code = m:AddItem("ut_item", 2.5)
    check(not ok2 and code == InventoryModel.ERR.INVALID_COUNT, "A12 小数数量拒绝")
    ok2, _, code = m:AddItem("ut_item", 99)
    check(not ok2 and code == InventoryModel.ERR.INVALID_COUNT, "A13 超单格上限拒绝")

    -- 移除（当前状态：[3, 1] 两格）
    ok2 = m:RemoveItem("ut_item", 1)
    check(ok2 and m:GetItemCount("ut_item") == 3 and m:GetUsedSlots() == 1,
        "A14 移除 1 个成功（4 → 3，后堆叠清空合并为 1 格）")
    ok2, _, code = m:RemoveItem("ut_item", 5)
    check(not ok2 and code == InventoryModel.ERR.INSUFFICIENT, "A15 数量不足拒绝")
    ok2 = m:RemoveStack(1)
    check(ok2 and m:GetUsedSlots() == 0, "A16 整格移除（背包清空）")
    ok2 = m:AddItem("ut_item", 2)
    check(ok2 and m:GetItemCount("ut_item") == 2 and m:GetUsedSlots() == 1,
        "A17 移除后可重新添加")

    -- SetQuantity（0 = 清空全部堆叠）
    m:SetQuantity("ut_item", 0)
    check(m:GetItemCount("ut_item") == 0 and m:GetUsedSlots() == 0,
        "A18 SetQuantity(0) 移除全部堆叠")

    -- 填满 32 格
    InventoryModel.RegisterDefinition({ item_id = "ut_bulk", name = "批量", max_stack = 1 })
    for i = 1, 32 do
        local id = "ut_bulk"
        if i > 1 then
            id = "ut_bulk_" .. i
            InventoryModel.RegisterDefinition({ item_id = id, name = "批量" .. i, max_stack = 1 })
        end
        m:AddItem(id, 1)
    end
    check(m:GetUsedSlots() == 32 and m:GetFreeSlots() == 0, "A19 填满 32 格")
    ok2, _, code = m:AddItem("ut_item", 1)
    check(not ok2 and code == InventoryModel.ERR.FULL, "A20 背包满拒绝（FULL）")

    -- 序列化往返
    local slots = m:SerializeSlots()
    check(#slots == 32 and slots[1].item_id ~= nil and slots[1].quantity == 1,
        "A21 序列化 32 条堆叠")

    -- 变更监听
    local notified = 0
    local listener = function() notified = notified + 1 end
    m:AddChangeListener(listener)
    m:RemoveItem("ut_bulk", 1)
    check(notified == 1, "A22 变更监听器触发")
    m:RemoveChangeListener(listener)
    m:RemoveItem("ut_bulk_2", 1)
    check(notified == 1, "A23 移除监听后不再触发")

    -- 存档校验器（ValidateSavedSlots）
    -- 多堆叠设计：同物品多条合法条目都保留（运行期合并/占格由模型处理）
    local saved = InventoryModel.ValidateSavedSlots({
        { item_id = "test_talisman", quantity = 5 },   -- 合法
        { item_id = "ghost_item", quantity = 1 },      -- 未注册 → 丢
        { item_id = "test_note", quantity = 0 },       -- 零数量 → 丢
        { item_id = "test_note", quantity = -2 },      -- 负数 → 丢
        { item_id = "test_note", quantity = 1.5 },     -- 小数 → 丢
        { item_id = "test_medicine", quantity = 99 },  -- 超堆叠上限 → 丢
        { item_id = "test_note", quantity = 1 },       -- 合法
        { item_id = "test_note", quantity = 1 },       -- 合法（多条保留）
        "garbage",                                     -- 非 table → 丢
    })
    check(#saved == 3, "A24 存档校验过滤非法条目（9 进 3 出）")
    check(InventoryModel.ValidateSavedSlots(nil) ~= nil
        and #InventoryModel.ValidateSavedSlots(nil) == 0, "A25 nil 存档 → 空背包")

    -- 超容量截断（33 条合法 → 保留 32）
    local overflow = {}
    for i = 1, 33 do
        local id = string.format("ut_bulk_%d", i)
        if i == 1 then id = "ut_bulk" end
        InventoryModel.RegisterDefinition({ item_id = id, name = "截断" .. i, max_stack = 1 })
        overflow[i] = { item_id = id, quantity = 1 }
    end
    local kept = InventoryModel.ValidateSavedSlots(overflow)
    check(#kept == 32, "A26 存档校验超容量截断（33 → 32）")
    print("[InventoryTest] A 区完成")
end

-- ---------------------------------------------------------------------------
-- B. GameSession 存档兼容（v2 无背包 / v3 垃圾条目）
-- ---------------------------------------------------------------------------
local function RunSessionCompatTests()
    print("[InventoryTest] === B. 存档兼容 ===")
    -- v2 旧存档：无 inventory 字段 → 空背包
    local s = GameSession.New()
    local ok = s:RestoreFromSaveData({
        saveVersion = 2,
        currentState = "EXPLORATION",
        hp = 55, sp = 66, maxHp = 100, maxSp = 100,
        flags = { a = true },
    })
    check(ok, "B1 v2 存档可读取")
    check(type(s.inventory) == "table" and #s.inventory == 0, "B2 v2 无背包字段 → 空背包")
    check(s.hp == 55 and s.sp == 66, "B3 v2 其他字段正常恢复")

    -- v3 垃圾条目 → 过滤器生效
    local s2 = GameSession.New()
    local ok2 = s2:RestoreFromSaveData({
        saveVersion = 3,
        currentState = "EXPLORATION",
        inventory = {
            { item_id = "test_talisman", quantity = 5 },
            { item_id = "ghost", quantity = 1 },
            { item_id = "test_note", quantity = 1 },
            { item_id = "test_note", quantity = 1 },
        },
    })
    check(ok2 and #s2.inventory == 3, "B4 v3 垃圾条目过滤后 3 条（多堆叠不去重）")

    -- 序列化往返（ToSaveData → RestoreFromSaveData）
    s2:SetFlagValue("probe", true)
    local data = cjson.decode(cjson.encode(s2:ToSaveData()))
    local s3 = GameSession.New()
    s3:RestoreFromSaveData(data)
    check(#s3.inventory == 3 and s3.inventory[1].item_id == "test_talisman"
        and s3.inventory[1].quantity == 5, "B5 背包序列化往返一致（3 条保留）")
    print("[InventoryTest] B 区完成")
end

-- ---------------------------------------------------------------------------
-- C. SaveSystem 32 槽（纯函数 + 槽位规范）
-- ---------------------------------------------------------------------------
local function RunSaveSystemUnitTests()
    print("[InventoryTest] === C. SaveSystem 32 槽 ===")
    check(SaveSystem.SLOT_COUNT == 32, "C1 存档人工槽位上限 = 32")
    check(SaveSystem.NormalizeSlotId(1) == "01", "C2 槽位 ID 规范化 1 → 01")
    check(SaveSystem.NormalizeSlotId("9") == "09", "C3 字符串数字同样规范化")
    check(SaveSystem.NormalizeSlotId("auto") == "auto", "C4 auto 槽原样")
    check(SaveSystem.NormalizeSlotId(17) == "17", "C5 两位数保持")
    check(SaveSystem.SlotLabel(8) == "08", "C6 显示编号两位格式")
    local sv = SaveSystem.New(app_)
    check(sv:FileName(17) == "saves/slot17.json", "C7 新槽位规范文件名")
    -- 槽位 9 当前无旧格式文件 → 返回规范文件名
    check(sv:FileName(9) == "saves/slot09.json", "C8 无旧文件槽位返回补零文件名")
    -- FileName 内联旧文件检测：旧文件存在即优先（原地升级，不产生双文件）
    check(sv:FileName(3) == (fileSystem:FileExists("saves/slot3.json")
        and "saves/slot3.json" or "saves/slot03.json"),
        "C8b FileName 旧文件存在时优先返回旧路径")
    check(sv:LegacyFileName(3) == "saves/slot3.json", "C9 旧格式文件名（1-9）")
    -- 两位数槽位的旧格式与规范格式相同（补零差异只影响 1-9）
    check(sv:LegacyFileName(17) == "saves/slot17.json", "C10 两位数槽位旧格式同规范格式")
    check(sv:FileName("auto") == "saves/auto.json", "C11 auto 文件名")
    local okDel, errDel = sv:Delete("auto")
    check(not okDel and errDel ~= nil, "C12 自动槽禁止删除")
    print("[InventoryTest] C 区完成")
end

-- ---------------------------------------------------------------------------
-- E. ScrollListView 真实输入（独立实例：触摸轻触/拖动/禁用/间隙）
-- ---------------------------------------------------------------------------
local LIST_RECT = { left = 300, top = 150, width = 600, height = 300 }
local listTapIndex_ = nil
---@type ScrollListView|nil
local soloList_ = nil

local function RunScrollListInputTests()
    print("[InventoryTest] === E. ScrollListView 输入 ===")
    local items = {}
    for i = 1, 10 do items[i] = { n = i } end
    listTapIndex_ = nil
    soloList_ = ScrollListView.New({
        itemHeight = 40,
        itemGap = 4,
        left = LIST_RECT.left,
        top = LIST_RECT.top,
        width = LIST_RECT.width,
        height = LIST_RECT.height,
        buildCell = function() return { root = UI.Panel {} } end,
        bindCell = function() end,
        onItemTap = function(index) listTapIndex_ = index end,
    })
    soloList_:SetItems(items)
    -- Build() 注册全局输入监听（不挂树：命中回退到构造数值矩形）
    soloList_:Build()
    -- 独立实例未挂载 Yoga 树；固定测试视口，避免运行库返回未布局的原点矩形。
    soloList_.GetViewportRect = function()
        return {x=LIST_RECT.left,y=LIST_RECT.top,w=LIST_RECT.width,h=LIST_RECT.height}
    end
    -- 内容 10*40+9*4=436 > 视口 300 → 可滚动 136
    check(soloList_:GetContentHeight() == 436, "E1 内容高度计算")
    check(soloList_:GetMaxScroll() == 136, "E2 最大滚动距离 136")

    local x = LIST_RECT.left + 20
    -- 轻触第 1 格（真实全局输入路径）
    UI.HandleTouchBegin(31, x, LIST_RECT.top + 20)
    UI.HandleTouchEnd(31, x, LIST_RECT.top + 20)
    check(listTapIndex_ == 1, "E3 轻触命中第 1 格（触摸真实路径）")

    -- 格子间隙不命中（第 1 格 0..39，间隙 40..43）
    listTapIndex_ = nil
    UI.HandleTouchBegin(32, x, LIST_RECT.top + 42)
    UI.HandleTouchEnd(32, x, LIST_RECT.top + 42)
    check(listTapIndex_ == nil, "E4 格子间隙不触发点击")

    -- 拖动滚动：先滚到底，按住下拉；越过阈值（10px）当帧从当前位置累计，
    -- 后续每帧累计 → 第二段位移 30px 生效：136 - 30 = 106
    soloList_:ScrollToBottom()
    check(soloList_:GetScrollPosition() == 136, "E5 ScrollToBottom 定位")
    listTapIndex_ = nil
    UI.HandleTouchBegin(33, x, LIST_RECT.top + 50)
    UI.HandleTouchMove(33, x, LIST_RECT.top + 80)  -- 30px > 阈值 10 → 进入滚动（从 230 起累计）
    UI.HandleTouchMove(33, x, LIST_RECT.top + 110) -- 再 30px → scrollY 136 → 106
    UI.HandleTouchEnd(33, x, LIST_RECT.top + 110)
    check(soloList_:GetScrollPosition() == 106, "E6 下拉拖动滚动 136 → 106")
    check(listTapIndex_ == nil, "E7 拖动松手不触发点击")

    -- 滚动后命中对应格子（滚到底部，顶部露出第 4 格）
    soloList_:ScrollToBottom()
    check(soloList_:HitTestCell(x, LIST_RECT.top + 5) == 4, "E8 滚动后命中偏移正确")

    -- 禁用后不响应
    soloList_:SetEnabled(false)
    listTapIndex_ = nil
    UI.HandleTouchBegin(34, x, LIST_RECT.top + 20)
    UI.HandleTouchEnd(34, x, LIST_RECT.top + 20)
    check(listTapIndex_ == nil, "E9 SetEnabled(false) 后输入被拒绝")
    check(not soloList_:IsCapturing(), "E10 禁用时立即释放捕获")
    soloList_:Destroy()
    print("[InventoryTest] E 区完成")
end

-- ---------------------------------------------------------------------------
-- F. ScrollListView 4 列网格输入（行列命中/列间隙/网格拖动/按行定位）
-- ---------------------------------------------------------------------------
local GRID_RECT = { left = 300, top = 150, width = 400, height = 100 }
---@type ScrollListView|nil
local gridList_ = nil

local function RunGridInputTests()
    print("[InventoryTest] === F. ScrollListView 网格输入 ===")
    local items = {}
    for i = 1, 12 do items[i] = { n = i } end
    listTapIndex_ = nil
    gridList_ = ScrollListView.New({
        cols = 4,
        colGap = 4,
        itemHeight = 40,
        itemGap = 4,
        left = GRID_RECT.left,
        top = GRID_RECT.top,
        width = GRID_RECT.width,
        height = GRID_RECT.height,
        buildCell = function() return { root = UI.Panel {} } end,
        bindCell = function() end,
        onItemTap = function(index) listTapIndex_ = index end,
    })
    gridList_:SetItems(items)
    gridList_:Build()
    gridList_.GetViewportRect = function()
        return {x=GRID_RECT.left,y=GRID_RECT.top,w=GRID_RECT.width,h=GRID_RECT.height}
    end
    -- 3 行 × 4 列；内容高 = 3*40+2*4=128 > 视口 100 → maxScroll=28
    check(gridList_:GetRowCount() == 3, "F1 12 项 4 列 = 3 行")
    check(gridList_:GetMaxScroll() == 28, "F2 网格最大滚动 28")

    local colStride = (GRID_RECT.width - 3 * 4) / 4 + 4 -- 101
    -- 行0 列0 → 第 1 格（触摸真实路径）
    UI.HandleTouchBegin(41, GRID_RECT.left + 10, GRID_RECT.top + 10)
    UI.HandleTouchEnd(41, GRID_RECT.left + 10, GRID_RECT.top + 10)
    check(listTapIndex_ == 1, "F3 命中行0列0 = 第 1 格")
    -- 行0 列2 → 第 3 格
    listTapIndex_ = nil
    local x2 = GRID_RECT.left + 2 * colStride + 10
    UI.HandleTouchBegin(42, x2, GRID_RECT.top + 10)
    UI.HandleTouchEnd(42, x2, GRID_RECT.top + 10)
    check(listTapIndex_ == 3, "F4 命中行0列2 = 第 3 格")
    -- 列间隙不命中（列0 宽 97，间隙 97..101）
    listTapIndex_ = nil
    UI.HandleTouchBegin(43, GRID_RECT.left + 99, GRID_RECT.top + 10)
    UI.HandleTouchEnd(43, GRID_RECT.left + 99, GRID_RECT.top + 10)
    check(listTapIndex_ == nil, "F5 列间隙不触发点击")
    -- 网格拖动：下拉 30（超阈值当帧起累计 30）→ 28-30 → 钳制 0，松手不点击
    gridList_:ScrollToBottom()
    check(gridList_:GetScrollPosition() == 28, "F6 网格 ScrollToBottom")
    listTapIndex_ = nil
    UI.HandleTouchBegin(44, GRID_RECT.left + 10, GRID_RECT.top + 50)
    UI.HandleTouchMove(44, GRID_RECT.left + 10, GRID_RECT.top + 80)
    UI.HandleTouchMove(44, GRID_RECT.left + 10, GRID_RECT.top + 110)
    UI.HandleTouchEnd(44, GRID_RECT.left + 10, GRID_RECT.top + 110)
    check(gridList_:GetScrollPosition() == 0, "F7 网格拖动下拉钳制到 0")
    check(listTapIndex_ == nil, "F8 网格拖动松手不触发点击")
    -- 按行定位：第 5 格在第 2 行 → y=44 → 钳制到 maxScroll 28
    gridList_:ScrollToIndex(5)
    check(gridList_:GetScrollPosition() == 28, "F9 ScrollToIndex 按行定位（钳制 28）")
    gridList_:Destroy()
    print("[InventoryTest] F 区完成")
end

-- ---------------------------------------------------------------------------
-- 帧驱动阶段机（D. 集成：EXPLORATION → 注入 → 存档 → 读档 → 背包覆盖层）
-- ---------------------------------------------------------------------------
---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phase_ >= 100 then
        return
    end

    if phase_ == 1 then
        if active() == "EXPLORATION" then
            check(true, "D1 进入 EXPLORATION")
            local inv = app_:GetInventory()
            check(inv ~= nil and inv:GetUsedSlots() == 0, "D2 新游戏背包为空")
            check(app_:GetSession().inventory ~= nil
                and #app_:GetSession().inventory == 0, "D3 会话背包字段初始化")
            phase_ = 2
        end
        return
    end

    if phase_ == 2 then
        -- app:AddItem 注入式入口
        check(app_:AddItem("test_talisman", 2), "D4 app:AddItem 注入 2 张符纸")
        local inv = app_:GetInventory()
        check(inv:GetItemCount("test_talisman") == 2, "D5 模型持有 2 张")
        check(#app_:GetSession().inventory == 1
            and app_:GetSession().inventory[1].quantity == 2,
            "D6 注入写回会话（存档数据源）")
        -- 多堆叠语义：×5 不超单格上限，溢出占用第二格（成功）；
        -- ×6 一次性超单格上限（5）才被拒绝
        check(app_:AddItem("test_talisman", 5), "D7a 注入 5 张溢出到第二格（成功）")
        check(inv:GetItemCount("test_talisman") == 7 and inv:GetUsedSlots() == 2,
            "D7b 溢出后总量 7 占 2 格（5+2）")
        check(not app_:AddItem("test_talisman", 6), "D7c 一次性超单格上限被拒绝")
        check(not app_:AddItem("ghost_item", 1), "D8 未知物品注入被拒绝")
        check(inv:GetItemCount("test_talisman") == 7, "D9 拒绝后数量不变")
        phase_ = 3
        return
    end

    if phase_ == 3 then
        -- 填充 30 格 → 存档槽位 7
        local filled = TestItemData.FillTestInventory(app_:GetInventory())
        check(filled == 30, "D10 测试填充 30 格（夹具修复后真实占格）")
        check(app_:GetInventory():GetUsedSlots() == 30, "D11 占用 30/32")
        local ok, err = app_:GetSaveSystem():Save(TEST_SLOT)
        check(ok, "D12 保存槽位 " .. TEST_SLOT .. (err and ("（" .. err .. "）") or ""))
        check(app_:GetSaveSystem():GetLastUsedManualSlot() == TEST_SLOT,
            "D13 最近使用槽位记忆")
        phase_ = 4
        return
    end

    if phase_ == 4 then
        -- 存档后改动背包 → 读档必须恢复到存档状态
        app_:GetInventory():RemoveItem("test_fill_01", 1)
        check(app_:GetInventory():GetUsedSlots() == 29, "D14 存档后移除 1 格（29）")
        app_:SetSession(nil)
        local ok, err = app_:LoadGame(TEST_SLOT)
        if not ok then
            return -- 等待文件写入稳定
        end
        check(true, "D15 读取槽位 " .. TEST_SLOT)
        check(active() == "EXPLORATION", "D16 读档恢复到 EXPLORATION")
        check(app_:GetInventory():GetUsedSlots() == 30, "D17 读档恢复背包 30 格")
        check(app_:GetInventory():GetItemCount("test_talisman") == 5,
            "D18 读档恢复堆叠数量（符纸 ×5）")
        check(app_:GetInventory():HasItem("test_fill_01"), "D19 读档恢复被移除的物品")
        phase_ = 5
        return
    end

    if phase_ == 5 then
        -- 打开背包覆盖层
        HudView.Get():OpenInventory()
        phase_ = 6
        return
    end

    if phase_ == 6 then
        if active() == "INVENTORY" then
            check(true, "D20 HUD 入口打开背包覆盖层（INVENTORY）")
            check(app_:IsInGame(), "D20a 背包是 IN_GAME 上方覆盖（仍在局内）")
            local st0 = app_:GetStates():GetState("INVENTORY")
            local backBtn = st0.view_ and st0.view_.root_
                and st0.view_.root_:FindById("invBack")
            check(backBtn ~= nil, "D20c 背包头部含返回按钮（invBack）")
            local bottom = HudView.Get().bottomMode_
            local movement = bottom and bottom:GetMovementView()
            check(movement and not movement:IsEnabled(), "D20b 打开背包时摇杆输入被阻断")
            local st = app_:GetStates():GetState("INVENTORY")
            local view = st.view_
            check(view ~= nil, "D21 InventoryView 已构建")
            check(view.list_ ~= nil and view.list_:GetItemCount() == 32,
                "D22 列表渲染 32 格（含空格占位）")
            local capText = view.capacityLabel_ and view.capacityLabel_:GetText() or ""
            check(capText == "占用 30/32", "D23 容量标签「占用 30/32」（实际=" .. capText .. "）")
            -- 4×4 网格可视规格：可视区高 = 4 行，总 32 格 = 8 行 → 可滑动
            local vpH = view.list_:GetViewportHeight()
            local expectedH = view.listWrap_:GetAbsoluteLayout().h
            check(math.abs(vpH - expectedH) <= 1,
                "D24 可视区高度 = 4 行 4×4 网格（" .. tostring(vpH) .. "/" .. expectedH .. "）")
            check(view.list_:GetRowCount() == 8, "D24a 32 格 = 8 行（每行 4 格）")
            local maxScroll = view.list_:GetMaxScroll()
            local expectedMax = expectedH * (8 * 353 + 7 * 105) / 1727 - expectedH
            check(maxScroll > 0 and math.abs(maxScroll - expectedMax) <= 1,
                "D25 32 格可滑动（最大滚动 " .. tostring(maxScroll) .. "）")
            phase_ = 7
        end
        return
    end

    if phase_ == 7 then
        local st = app_:GetStates():GetState("INVENTORY")
        local view = st.view_
        -- 点选第 1 格（满堆叠符纸）→ 详情
        view:OnItemTap(1)
        check(view:IsDetailOpen(), "D26 点选物品打开详情")
        local nameText = view.detailName_ and view.detailName_:GetText() or ""
        check(nameText == "测试符纸", "D27 详情显示物品名（实际=" .. nameText .. "）")
        local countText = view.detailCount_ and view.detailCount_:GetText() or ""
        check(countText:find("5") ~= nil, "D28 详情显示数量 ×5")
        -- 点空格无反应
        view:CloseDetail()
        view:OnItemTap(31) -- 30 占用 + 空格 31
        check(not view:IsDetailOpen(), "D29 点击空格不打开详情")
        phase_ = 8
        return
    end

    if phase_ == 8 then
        local st = app_:GetStates():GetState("INVENTORY")
        local view = st.view_
        -- ESC 第一级：详情开 → 只关详情
        view:OnItemTap(2)
        check(view:IsDetailOpen(), "D30 重新打开详情")
        local consumed = st:OnKeyDown(KEY_ESCAPE)
        check(consumed == true and not view:IsDetailOpen() and active() == "INVENTORY",
            "D31 ESC 第一级：只关详情不关背包")
        -- 返回按钮：真实端走 StateStack 转发 + BaseState 手动命中 → onClick；
        -- headless 直接调用同一回调验证关闭路径
        local backBtn = view.root_:FindById("invBack")
        local cb = backBtn and backBtn.props and backBtn.props.onClick
        check(type(cb) == "function", "D32 返回按钮挂载 onClick")
        if cb then
            cb()
        end
        phase_ = 9
        return
    end

    if phase_ == 9 then
        if active() == "EXPLORATION" then
            check(true, "D33 返回按钮关闭背包返回 EXPLORATION")
            check(app_:GetInventory():GetUsedSlots() == 30, "D34 关闭后背包数据不变")
            local bottom = HudView.Get().bottomMode_
            local movement = bottom and bottom:GetMovementView()
            check(movement and movement:IsEnabled(), "D34a 关闭背包后摇杆输入恢复")
            -- 界面临时状态（选中/详情）不进存档
            local savedData = app_:GetSession():ToSaveData()
            check(savedData.inventory ~= nil, "D34b 存档包含背包字段")
            local hasUiTempState = false
            for _, entry in ipairs(savedData.inventory) do
                if entry.selected or entry.detailOpen then
                    hasUiTempState = true
                end
            end
            check(not hasUiTempState, "D34c 存档不包含界面临时选中状态")
            phase_ = 10
        end
        return
    end

    if phase_ == 10 then
        -- ESC 第二级：详情关闭状态下 ESC = 关闭背包
        HudView.Get():OpenInventory()
        phase_ = 11
        return
    end

    if phase_ == 11 then
        if active() == "INVENTORY" then
            local st = app_:GetStates():GetState("INVENTORY")
            local consumed = st:OnKeyDown(KEY_ESCAPE)
            check(consumed == true, "D35 ESC 详情关时直接关闭背包")
            phase_ = 12
        end
        return
    end

    if phase_ == 12 then
        RunScrollListInputTests()
        RunGridInputTests()
        phase_ = 13
        return
    end

    if phase_ == 13 then
        -- 清理测试槽位
        local sv = app_:GetSaveSystem()
        local okDel = sv:Delete(TEST_SLOT)
        check(okDel, "D36 清理测试槽位 " .. TEST_SLOT)
        local info = sv:GetSlotInfo(TEST_SLOT)
        check(info ~= nil and info.exists == false, "D37 槽位删除后为空")
        phase_ = 99
        return
    end

    if phase_ == 99 then
        print(string.format("[InventoryTest] 结果：%d 项失败（%d 项通过）", fail_, passed_))
        if engine then
            engine:Exit()
        end
        phase_ = 100
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[InventoryTest] 启动背包 + 32 槽存档全链路测试")
    TestItemData.RegisterAll()
    RunModelUnitTests()
    RunSessionCompatTests()
    RunSaveSystemUnitTests()
    app_:StartExplorationTest()
    phase_ = 1
end

--- GameApp:Start 订阅了 KeyDown → HandleKeyDown；测试脚本提供空实现
---@param eventType string
---@param eventData table
function HandleKeyDown(eventType, eventData)
end

function Stop()
    if soloList_ then
        soloList_:Destroy()
        soloList_ = nil
    end
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
