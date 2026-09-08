-- ============================================================================
-- SaveSlotTest：存档系统 32 槽升级验收测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/SaveSlotTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
--
-- 覆盖验收项（任务清单「存档系统」10-17）：
--   10  界面显示 32 个人工槽位
--   11  slot01～slot32 都能保存和读取
--   12  auto 槽仍可正常工作
--   13  原有 slot01～slot16（含旧格式 slot1.json）存档继续有效
--   14  slot17～slot32 初始为空
--   15  覆盖后列表正确刷新且位置合理
--   16  损坏存档仍被拒绝
--   17  存档槽滑动和点击不会错位（滚动列表坐标命中验证）
--
-- 注意：测试使用专用槽位（21～32 等原本为空的槽）+ 临时文件清理，
--       不删除/覆盖现有存档夹具，测试后清理自己写入的文件。
-- ============================================================================

local GameApp = require("GameApp")
local SaveSystem = require("Core/SaveSystem")
local UI = require("urhox-libs/UI")

local app_ = nil
local frames_ = 0
local fail_ = 0

local function check(cond, msg)
    if cond then
        print("[SlotTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[SlotTest] FAIL " .. msg)
    end
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    local dt = eventData["TimeStep"]:GetFloat()
    frames_ = frames_ + 1
    app_:OnUpdate(dt)

    if frames_ ~= 3 then
        return
    end

    local ok, err = xpcall(RunTests, debug.traceback)
    if not ok then
        check(false, "测试异常: " .. tostring(err))
    end
    print(string.format("[SlotTest] 结果：%d 项失败", fail_))
    if engine then
        engine:Exit()
    end
end

function RunTests()
    local save = app_:GetSaveSystem()

    -- ============================================================
    -- 基础：32 槽配置与槽位规范化
    -- ============================================================
    check(SaveSystem.SLOT_COUNT == 32, "验收10 人工槽位数量 = 32")
    check(SaveSystem.NormalizeSlotId(1) == "01", "槽位规范化 1 → 01")
    check(SaveSystem.NormalizeSlotId(32) == "32", "槽位规范化 32 → 32")
    check(SaveSystem.NormalizeSlotId("slot1") == "slot1", "未知字符串原样保留")
    check(SaveSystem.NormalizeSlotId("auto") == "auto", "auto 槽原样保留")
    check(SaveSystem.SlotLabel(7) == "07", "槽位显示编号 07（避免 slot1/slot01 混用）")

    -- ============================================================
    -- 14：slot17～slot32 初始为空（21～32 未被任何测试写过）
    -- ============================================================
    for i = 21, 32 do
        local info = save:GetSlotInfo(i)
        check(info.exists == false,
            string.format("验收14 槽位 %02d 初始为空", i))
    end

    -- ============================================================
    -- 11：slot01～slot32 都能保存和读取（抽样 21～32 新槽 + 覆盖 1）
    -- 使用专用槽位避免破坏现有夹具；测试后清理。
    -- ============================================================
    app_:StartNewGame()
    local session = app_:GetSession()
    session:SetHp(61)
    session:SetSp(62)
    session:SetFlag("slot_test_flag", true)

    local ok21 = save:Save(21)
    check(ok21, "验收11 保存槽位 21")
    local ok32 = save:Save(32)
    check(ok32, "验收11 保存槽位 32")

    -- 等待写盘稳定后读取
    local info21 = save:GetSlotInfo(21)
    local wait = 0
    while (not info21.exists or info21.corrupt) and wait < 120 do
        wait = wait + 1
        info21 = save:GetSlotInfo(21)
    end
    check(info21.exists and not info21.corrupt, "验收11 槽位 21 已写入且未损坏")

    app_:SetSession(nil)
    local s21, err21 = app_:LoadGame(21)
    if not s21 then
        wait = 0
        while not s21 and wait < 120 do
            wait = wait + 1
            s21, err21 = app_:LoadGame(21)
        end
    end
    check(s21 == true, "验收11 读取槽位 21 成功" .. (err21 and ("（" .. err21 .. "）") or ""))
    local s = app_:GetSession()
    check(s.hp == 61 and s.sp == 62, "验收11 槽位 21 恢复 HP=61 SP=62")
    check(s:GetFlag("slot_test_flag"), "验收11 槽位 21 恢复 flag")
    check(s.inventory and #s.inventory == 0, "验收11 槽位 21 新游戏背包为空（存档字段存在）")

    -- ============================================================
    -- 12：auto 槽正常工作
    -- ============================================================
    local okAuto = save:SaveAutosave()
    check(okAuto, "验收12 auto 槽保存成功")
    local infoAuto = save:GetSlotInfo("auto")
    wait = 0
    while (not infoAuto.exists or infoAuto.corrupt) and wait < 120 do
        wait = wait + 1
        infoAuto = save:GetSlotInfo("auto")
    end
    check(infoAuto.exists and not infoAuto.corrupt, "验收12 auto 槽信息有效")

    -- ============================================================
    -- 13：旧格式存档兼容读取（slot1.json 旧命名保留）
    -- ============================================================
    -- slot1 现有夹具（旧文件名）：ResolveSlotFile 应回退到旧文件
    local legacyFile = save:LegacyFileName(1)
    check(legacyFile == "saves/slot1.json", "旧格式文件名为 saves/slot1.json")
    local info1 = save:GetSlotInfo(1)
    check(info1.exists == true, "验收13 旧格式槽位 01 信息可读取")
    -- 旧槽位继续写旧文件（不产生重复文件）
    local writeName = save:WriteFileName(1)
    check(writeName == "saves/slot1.json",
        "验收13 旧格式槽位继续写旧文件（原地升级，不复制为两份）")

    -- 构造一个 v2 旧版本存档（无 inventory 字段）到槽位 30，验证兼容读取
    local v2File = File(save:FileName(30), FILE_WRITE)
    if v2File:IsOpen() then
        v2File:WriteString(cjson.encode({
            saveVersion = 2,
            currentState = "EXPLORATION",
            hp = 55, sp = 44, maxHp = 100, maxSp = 100,
            currentStoryNode = "exploration_start",
            flags = {}, investigatedTargets = {}, readDialogues = {}, dialogueHistory = {},
            playTime = 0,
        }))
        v2File:Close()
    end
    app_:SetSession(nil)
    local s30, err30 = app_:LoadGame(30)
    wait = 0
    while not s30 and wait < 120 do
        wait = wait + 1
        s30, err30 = app_:LoadGame(30)
    end
    check(s30 == true, "验收13 v2 旧版本存档（无背包字段）可读"
        .. (err30 and ("（" .. err30 .. "）") or ""))
    local s30sess = app_:GetSession()
    check(s30sess.hp == 55 and s30sess.sp == 44, "验收13 v2 存档 HP/SP 正确")
    check(s30sess.inventory ~= nil and #s30sess.inventory == 0,
        "验收13 v2 存档无 inventory 字段 → 自动空背包")
    check(app_:GetInventory():GetUsedSlots() == 0, "验收13 读档后模型背包为空")

    -- ============================================================
    -- 16：损坏 / 版本不兼容 / 不存在 存档安全拒绝
    -- ============================================================
    local badFile = File(save:FileName(31), FILE_WRITE)
    if badFile:IsOpen() then
        badFile:WriteString("{ this is not valid json !!!")
        badFile:Close()
    end
    local bad, badErr = save:Load(31)
    wait = 0
    while bad == nil and badErr == nil and wait < 60 do
        wait = wait + 1
        bad, badErr = save:Load(31)
    end
    check(bad == nil and badErr ~= nil and badErr:find("损坏") ~= nil,
        "验收16 损坏存档被安全拒绝（" .. tostring(badErr) .. "）")
    local info31 = save:GetSlotInfo(31)
    check(info31.exists and info31.corrupt, "验收16 损坏槽位界面信息显示损坏")

    local futureFile = File(save:FileName(29), FILE_WRITE)
    if futureFile:IsOpen() then
        futureFile:WriteString(cjson.encode({ saveVersion = 99, hp = 5 }))
        futureFile:Close()
    end
    local fut, futErr = save:Load(29)
    wait = 0
    while fut == nil and futErr == nil and wait < 60 do
        wait = wait + 1
        fut, futErr = save:Load(29)
    end
    check(fut == nil and futErr ~= nil and futErr:find("版本") ~= nil,
        "验收16 未来版本存档被安全拒绝（" .. tostring(futErr) .. "）")

    local none, noneErr = save:Load(28)
    check(none == nil and noneErr ~= nil and noneErr:find("不存在") ~= nil,
        "验收16 不存在存档被安全拒绝（" .. tostring(noneErr) .. "）")

    -- ============================================================
    -- 15：覆盖后列表刷新且位置合理（SaveLoadView 层）
    -- ============================================================
    app_:StartNewGame()
    app_:GetStates():PushState("SAVE_LOAD", { mode = "SAVE" })
    local saveLoad = app_:GetStates():GetState("SAVE_LOAD")
    -- 等待 OnEnter 执行（防重入队列下一帧生效）
    local viewWait = 0
    while not (saveLoad.view_) and viewWait < 30 do
        viewWait = viewWait + 1
        app_:OnUpdate(0.016)
    end
    local view = saveLoad.view_
    check(view ~= nil, "SAVE_LOAD 视图已构建")
    if view then
        local list = view:GetList()
        check(list ~= nil, "验收15 存读档使用滚动列表")
        if list then
            -- 百分比视口需要先完成一次布局，才能按真实可视高度计算最大滚动距离。
            UI.Layout()
            check(list:GetItemCount() == 32, "验收10/15 列表显示 32 个槽位")
            -- 记录覆盖前滚动位置
            list:ScrollToIndex(21)
            local beforePos = list:GetScrollPosition()
            check(beforePos > 0, "验收15 滚动到槽位 21（位置>0）")
            -- 执行覆盖保存（直接走视图逻辑，绕过确认弹窗输入路径）
            view:DoSave(21)
            local afterPos = list:GetScrollPosition()
            check(math.abs(afterPos - beforePos) < 1,
                string.format("验收15 覆盖保存后滚动位置不变（%d → %d）", beforePos, afterPos))
            check(list:GetItemCount() == 32, "验收15 覆盖刷新后仍是 32 槽")
        end
    end
    app_:GetStates():PopState()

    -- ============================================================
    -- 17：存档槽滑动和点击不会错位（滚动列表坐标命中）
    -- 列表使用百分比定位，需要引擎渲染帧计算布局；等待布局就绪。
    -- ============================================================
    app_:GetStates():PushState("SAVE_LOAD", { mode = "LOAD" })
    viewWait = 0
    while not (saveLoad.view_) and viewWait < 30 do
        viewWait = viewWait + 1
        app_:OnUpdate(0.016)
    end
    local view2 = saveLoad.view_
    if view2 and view2:GetList() then
        local list = view2:GetList()
        -- 等待布局就绪：正式端由渲染帧驱动；headless 无渲染 → 显式 UI.Layout()
        UI.Layout()
        local rect = list:GetViewportRect()
        local layoutWait = 0
        while (not rect or rect.w <= 0) and layoutWait < 60 do
            layoutWait = layoutWait + 1
            UI.Layout()
            rect = list:GetViewportRect()
        end
        if rect then
            list:SetScrollPosition(0)
            -- 4×4 网格：32 槽 = 8 行，框内一次可视 16 槽（4 行）
            check(list:GetRowCount() == 8, "验收17 32 槽 = 8 行（每行 4 槽）")
            local cells = list.cells_
            check(cells[1].clip:GetCurrentFrameKey() == cells[17].clip:GetCurrentFrameKey()
                    and cells[16].clip:GetCurrentFrameKey() == cells[32].clip:GetCurrentFrameKey(),
                "验收17 后 16 槽复用前 16 槽夹子装饰")
            -- 坐标命中：顶部第一槽
            local hit1 = list:HitTestCell(rect.x + 10, rect.y + 10)
            check(hit1 == 1, string.format("验收17 顶部坐标命中第 1 槽（命中=%s）", tostring(hit1)))
            -- 滚动到第 13 槽（第 4 行）后，同一视口顶部应命中第 13 槽
            list:ScrollToIndex(13)
            local hit4 = list:HitTestCell(rect.x + 10, rect.y + 10)
            check(hit4 == 13, string.format("验收17 滚动到第 4 行视口顶部命中第 13 槽（命中=%s）", tostring(hit4)))
            -- 视口外点击返回 nil
            local hitOut = list:HitTestCell(rect.x - 50, rect.y + 10)
            check(hitOut == nil, "验收17 视口外坐标不命中")
            -- 模拟真实拖动：按下后上移两段（首段越过阈值、次段累计滚动）再松手
            -- → 滚动且不误触槽位
            local tappedSlot = nil
            view2.pendingSlotId_ = nil
            UI.HandleMouseDown(rect.x + rect.w / 2, rect.y + rect.h / 2, MOUSEB_LEFT)
            UI.HandleMouseMove(rect.x + rect.w / 2, rect.y + rect.h / 2 - 40, MOUSEB_LEFT)
            UI.HandleMouseMove(rect.x + rect.w / 2, rect.y + rect.h / 2 - 80, MOUSEB_LEFT)
            UI.HandleMouseUp(rect.x + rect.w / 2, rect.y + rect.h / 2 - 80, MOUSEB_LEFT)
            check(list:GetScrollPosition() > 0, string.format(
                "验收17 拖动存读档列表跟随移动（scroll=%d）", list:GetScrollPosition()))
            check(view2.pendingSlotId_ == nil, "验收17 拖动不误触槽位（未弹出确认）")
        else
            check(false, "验收17 列表布局未就绪（无渲染帧？）")
        end
    else
        check(false, "验收17 第二个视图未构建")
    end
    app_:GetStates():PopState()

    -- ============================================================
    -- 清理：删除本测试写入的槽位文件（不动既有夹具）
    -- ============================================================
    for _, slot in ipairs({ 21, 29, 30, 31, 32 }) do
        save:Delete(slot)
    end
    check(save:GetSlotInfo(21).exists == false, "测试槽位 21 已清理")
    check(save:GetSlotInfo(32).exists == false, "测试槽位 32 已清理")
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[SlotTest] 存档 32 槽升级验收测试启动")
end

function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
