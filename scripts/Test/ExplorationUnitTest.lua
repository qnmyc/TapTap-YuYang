-- ============================================================================
-- ExplorationUnitTest：EXPLORATION 原型纯逻辑单元测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ExplorationUnitTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
-- 验证项：
--   1. 八方向对角线归一化（键盘 (1,1) → (0.707,0.707)，速度与水平/垂直一致）
--   2. 摇杆优先 + 摇杆幅度控制速度
--   3. 边界钳制（角色不出测试场景）
--   3b. 家具矩形碰撞、分轴滑动与高速移动防穿透
--   4. GameSession HP/SP 钳制在 0 ~ max
--   5. 状态条：HP=50 红条 50%，SP=25 蓝条 25%，恢复后 100%
--   6. 对话逐字拆字：utf8.codes 码点必须 utf8.char 还原，concat 不得拼出数字串
-- ============================================================================

local UI = require("urhox-libs/UI")
local PlayerController = require("Core/PlayerController")
local GameSession = require("Core/GameSession")
local StatusBarsView = require("UI/StatusBarsView")
local SceneData = require("Data/SceneData")

local PASS = 0
local FAIL = 0
local function check(cond, msg)
    if cond then
        PASS = PASS + 1
        print("[UnitTest] PASS " .. msg)
    else
        FAIL = FAIL + 1
        print("[UnitTest] FAIL " .. msg)
    end
end

local function nearly(a, b, eps)
    return math.abs(a - b) <= (eps or 0.001)
end

---@param v number|string
---@return number
local function toNum(v)
    if type(v) == "number" then
        return v
    end
    local n = tonumber((tostring(v):gsub("%%", "")))
    return n or -1
end

function Start()
    UI.Init({
        theme = "default-dark",
        scale = UI.Scale.DEFAULT,
    })

    -- ---- 1. 对角线归一化 ----
    local c = PlayerController.New({ speed = 100 })
    c:SetKeyboardVector(1, 1)
    local mx, my, mag = c:GetMoveVector()
    check(nearly(mx, 0.7071) and nearly(my, 0.7071), string.format("对角线归一化 (1,1) → (%.4f,%.4f)", mx, my))
    check(nearly(mag, 1.0), "键盘对角 magnitude == 1（速度与水平/垂直一致）")
    -- 水平（速度基准）
    c:SetKeyboardVector(1, 0)
    local hx, hy = c:GetMoveVector()
    check(nearly(hx, 1.0) and nearly(hy, 0.0), "水平方向 (1,0) → (1,0)")

    -- ---- 2. 摇杆优先 + 幅度控制速度 ----
    c:SetKeyboardVector(1, 0)
    c:SetJoystickVector(0.5, 0)
    local jx, jy, jmag = c:GetMoveVector()
    check(nearly(jx, 0.5) and jmag < 0.51, "摇杆优先于键盘，幅度 0.5 控制速度")
    c:SetJoystickVector(0.6, 0.6)
    local d1x, d1y, d1mag = c:GetMoveVector()
    check(nearly(d1x, 0.6) and nearly(d1y, 0.6) and d1mag <= 1.0, "摇杆对角不超 1")
    c:SetJoystickVector(0.0, 0.0)
    local kx, ky = c:GetMoveVector()
    check(nearly(kx, 1.0) and nearly(ky, 0.0), "摇杆归零后回落到键盘输入")

    -- 松开摇杆清零
    c:ClearInput()
    local zx, zy = c:GetMoveVector()
    check(zx == 0 and zy == 0, "ClearInput 后向量归零")

    -- ---- 3. 边界钳制 ----
    local b = PlayerController.New({
        x = 50, y = 50, halfSize = 22,
        bounds = { minX = 22, maxX = 2378, minY = 22, maxY = 1328 },
    })
    b:SetKeyboardVector(-1, -1)
    for _ = 1, 1000 do
        b:Update(0.1)
    end
    check(b.x >= 21.9 and b.y >= 21.9, string.format("左/上边界钳制 (%.2f,%.2f)", b.x, b.y))
    b:SetSpawn(2400, 1400)
    check(b.x <= 2378.1 and b.y <= 1328.1, string.format("右/下边界钳制 (%.2f,%.2f)", b.x, b.y))

    -- ---- 3b. 场景静态碰撞 ----
    local col = PlayerController.New({
        x = 40, y = 100, speed = 300,
        bounds = { minX = 0, maxX = 300, minY = 0, maxY = 300 },
        footprint = { halfW = 10, halfH = 6, offsetY = 10 },
        collisionRects = { { id = "table", minX = 100, minY = 50, maxX = 160, maxY = 180 } },
    })
    col:SetKeyboardVector(1, 0)
    col:Update(1.0)
    check(col.x < 100, "高速移动不会穿过家具碰撞体")
    local stoppedX = col.x
    col:SetKeyboardVector(1, 1)
    col:Update(0.2)
    check(nearly(col.x, stoppedX, 8.1) and col.y > 100,
        "斜向撞家具时沿未受阻轴滑动")
    check(col:GetFootY() > col.y, "遮挡排序使用角色脚底 Y")

    -- ---- 3c. 出租屋分层与双向房门 ----
    local room = SceneData.Get("ch01_rental_room")
    local corridor = SceneData.Get("ch01_apartment_corridor")
    local art = room and room.art
    check(art ~= nil and art.layers[10].depth_y > art.layers[9].depth_y,
        "笔记本/蜡烛/桌面摆件明确高于茶几层")
    check(room and room.exits[1] and room.exits[1].node == "ch01_room_exit"
            and room.exits[1].spawn_id == "room_door"
            and room.exits[1].auto_enter == true
            and room.exits[1].auto_direction == "up",
        "出租屋房门使用唯一空间离开节点并落到楼道门口")
    check(corridor and corridor.exits[1]
            and corridor.exits[1].to_scene == "ch01_mailbox_landing"
            and corridor.exits[1].spawn_id == "elevator"
            and corridor.exits[1].auto_enter == true
            and corridor.exits[1].auto_direction == "up",
        "楼道中央电梯朝前走入并通往邮箱所在区域")
    check(corridor and corridor.exits[2]
            and corridor.exits[2].to_scene == "ch01_rental_room"
            and corridor.exits[2].spawn_id == "door"
            and corridor.exits[2].auto_enter == true,
        "楼道右端房门走入后返回出租屋门内")
    check(corridor and corridor.items.corr_light == nil
            and corridor.items.corr_door ~= nil and corridor.items.corr_ad ~= nil,
        "楼道移除灯泡调查，仅保留邻居的门与传单")
    check(corridor and corridor.art and #corridor.art.layers == 4
            and corridor.art.layers[4].file == "4.png",
        "楼道仅接入场景2的 1-4.png（排除 5.png）")
    local corridorBounds = SceneData.GetWalkBounds("ch01_apartment_corridor")
    check(corridorBounds and nearly(corridorBounds.minY, corridorBounds.maxY),
        "楼道移动区域锁定为单一横向通道")
    local corridorMove = PlayerController.New({
        x = 1175, y = corridorBounds.minY, speed = 100, bounds = corridorBounds,
    })
    corridorMove:SetKeyboardVector(0, -1)
    corridorMove:Update(1.0)
    check(nearly(corridorMove.y, corridorBounds.minY),
        "楼道纵向输入不改变角色 Y")
    local mailboxLanding = SceneData.Get("ch01_mailbox_landing")
    check(mailboxLanding and mailboxLanding.items.corr_mailbox ~= nil,
        "邮箱从楼道图拆分到下一场景")
    check(mailboxLanding and mailboxLanding.art and #mailboxLanding.art.layers == 2
            and mailboxLanding.art.layers[1].file == "1.png"
            and mailboxLanding.art.layers[2].file == "2.png",
        "邮箱区初始场景只接入 1/2.png（道具3-5、标注6及异变7-9不常驻）")
    check(mailboxLanding and mailboxLanding.items.corr_mailbox.marker_image
            == "image/Assets/探索标记/红色眼睛.png",
        "邮箱调查点复用统一红色眼睛标记")
    check(mailboxLanding and mailboxLanding.exits[1]
            and mailboxLanding.exits[1].to_scene == "ch01_apartment_corridor"
            and mailboxLanding.exits[1].spawn_id == "elevator",
        "邮箱区电梯可返回楼上电梯口")
    local mailboxBounds = SceneData.GetWalkBounds("ch01_mailbox_landing")
    check(mailboxBounds and nearly(mailboxBounds.minY, mailboxBounds.maxY),
        "邮箱区移动区域锁定为单一横向通道")
    check(mailboxLanding and mailboxLanding.edge_exits
            and mailboxLanding.edge_exits[1].edge == "left"
            and mailboxLanding.edge_exits[1].required_flag == "ch01_talisman_used"
            and mailboxLanding.edge_exits[1].to_scene == "ch01_building_yard"
            and mailboxLanding.edge_exits[1].spawn_id == "from_mailbox",
        "邮箱区完成黄符事件后才可由最左端进入场景5右端")
    local yard = SceneData.Get("ch01_building_yard")
    check(yard and yard.art and #yard.art.layers == 6
            and yard.art.layers[1].file == "1.png"
            and yard.art.layers[6].file == "6.png",
        "场景5运行时接入 1-6.png，不使用合成参考图")
    check(yard and yard.edge_exits and yard.edge_exits[1].edge == "right"
            and yard.edge_exits[1].blocked_if_flag == nil
            and yard.edge_exits[1].to_scene == "ch01_mailbox_landing"
            and yard.edge_exits[1].spawn_id == "from_yard",
        "场景5最右端连续移动可原路返回场景3左端")
    local shed = SceneData.Get("ch01_abandoned_carport")
    check(shed and shed.art and shed.art.source_size.w == 4800
            and shed.art.source_size.h == 2700 and #shed.art.layers == 13,
        "场景6按 4800x2700 原画布接入裁切后的废车棚分层")
    check(shed and shed.art.layers[12].file == "2602.png"
            and shed.art.layers[12].visibility == "yinyang_only"
            and shed.art.layers[13].file == "2603.png"
            and shed.art.layers[13].visibility == "yinyang_only",
        "废车棚血字与蛇影仅在阴阳眼开启后显示")
    check(shed and shed.art.layers[8].file == "6.png",
        "废车棚自由探索使用剧情断裂后的梯子，不接入完整梯子层")
    local allShedMarkersReuseEye = shed ~= nil
    for _, item in pairs((shed and shed.items) or {}) do
        allShedMarkersReuseEye = allShedMarkersReuseEye
            and item.marker_image == "image/Assets/探索标记/红色眼睛.png"
            and item.marker_w == 42 and item.marker_h == 30
    end
    check(allShedMarkersReuseEye, "废车棚全部调查点复用统一缩小红色眼睛图标")
    check(shed and #SceneData.GetCollisionRects("ch01_abandoned_carport") == 5,
        "废车棚配置可行走边界与五组静态物件碰撞")
    check(shed and shed.npcs and shed.npcs[1]
            and shed.npcs[1].node == "ch01_zhou_interact",
        "周大伟空间交互先经过纸角主线门控")

    -- ---- 4. GameSession HP/SP 钳制 ----
    local s = GameSession.New()
    check(s.maxHp == 100 and s.hp == 100 and s.maxSp == 100 and s.sp == 100, "默认 maxHp=100 hp=100 maxSp=100 sp=100")
    s:SetHp(50)
    s:SetSp(25)
    check(s.hp == 50 and s.sp == 25, "SetHp(50)/SetSp(25) 生效")
    s:SetHp(-10)
    s:SetSp(999)
    check(s.hp == 0 and s.sp == 100, "越界钳制：hp=-10→0，sp=999→100")

    -- 存档序列化包含 maxHp/maxSp
    local data = s:ToSaveData()
    check(data.maxHp == 100 and data.maxSp == 100, "ToSaveData 含 maxHp/maxSp")
    local s2 = GameSession.New()
    s2:RestoreFromSaveData({ saveVersion = 1, hp = 30, sp = 40 })
    check(s2.maxHp == 100 and s2.hp == 30 and s2.maxSp == 100 and s2.sp == 40, "读档恢复 HP/SP（旧存档无 max 字段回退 100）")

    -- ---- 5. 状态条 ----
    local bars = StatusBarsView.New()
    bars:Build()
    local session = GameSession.New()

    bars:Refresh(session)
    local hpPct = toNum(bars.hpFill_.props.width)
    local spPct = toNum(bars.spFill_.props.width)
    check(nearly(hpPct, 100.0) and nearly(spPct, 100.0), string.format("初始满条 HP=%s%% SP=%s%%", hpPct, spPct))
    check(bars.hpText_.props.text == "100/100" and bars.spText_.props.text == "100/100",
        "初始数值文字 100/100（HP/SAN 名称由 HUD 资产提供）")

    session:SetHp(50)
    session:SetSp(25)
    bars:Refresh(session)
    hpPct = toNum(bars.hpFill_.props.width)
    spPct = toNum(bars.spFill_.props.width)
    check(nearly(hpPct, 50.0), string.format("HP=50 红条 50%%（实际 %s%%）", hpPct))
    check(nearly(spPct, 25.0), string.format("SP=25 蓝条 25%%（实际 %s%%）", spPct))
    check(bars.hpText_.props.text == "50/100" and bars.spText_.props.text == "25/100",
        "状态数值文字 50/100 / 25/100")

    session:SetHp(session.maxHp)
    session:SetSp(session.maxSp)
    bars:Refresh(session)
    hpPct = toNum(bars.hpFill_.props.width)
    spPct = toNum(bars.spFill_.props.width)
    check(nearly(hpPct, 100.0) and nearly(spPct, 100.0), "恢复后回满 HP/SP")

    bars:Invalidate()
    session.hp = 0
    session.sp = 0
    bars:Refresh(session)
    check(nearly(toNum(bars.hpFill_.props.width), 0.0) and nearly(toNum(bars.spFill_.props.width), 0.0), "HP/SP=0 时空条")

    -- ---- 6. 对话逐字拆字：码点必须转成字符，否则预览会显示「229,174,…」数字串 ----
    local DialogueView = require("UI/DialogueView")
    local sample = "深夜，档案室的气温比走廊低了许多。"
    local chars = DialogueView.SplitUtf8Chars(sample)
    check(#chars == utf8.len(sample), "逐字拆字：字符数 = utf8.len")
    check(chars[1] == "深" and chars[2] == "夜" and chars[3] == "，", "逐字拆字：前三个是中文字符而非码点")
    check(table.concat(chars) == sample, "逐字拆字：concat 还原原文（不得拼出数字串）")
    check(not tostring(chars[1]):find("%d"), "逐字拆字：单字不是纯数字")

    print(string.format("[UnitTest] 结果：%d 项通过，%d 项失败", PASS, FAIL))
    if engine then
        engine:Exit()
    end
end

function Stop()
end
