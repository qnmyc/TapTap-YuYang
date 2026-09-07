-- ============================================================================
-- ExplorationUnitTest：EXPLORATION 原型纯逻辑单元测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ExplorationUnitTest.lua -tapcode_dir=<项目根> -tool_mode -skip_login
-- 验证项：
--   1. 八方向对角线归一化（键盘 (1,1) → (0.707,0.707)，速度与水平/垂直一致）
--   2. 摇杆优先 + 摇杆幅度控制速度
--   3. 边界钳制（角色不出测试场景）
--   4. GameSession HP/SP 钳制在 0 ~ max
--   5. 状态条：HP=50 红条 50%，SP=25 蓝条 25%，恢复后 100%
--   6. 对话逐字拆字：utf8.codes 码点必须 utf8.char 还原，concat 不得拼出数字串
-- ============================================================================

local UI = require("urhox-libs/UI")
local PlayerController = require("Core/PlayerController")
local GameSession = require("Core/GameSession")
local StatusBarsView = require("UI/StatusBarsView")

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
    check(bars.hpText_.props.text == "HP 100/100" and bars.spText_.props.text == "SP 100/100", "初始文字 HP 100/100 / SP 100/100")

    session:SetHp(50)
    session:SetSp(25)
    bars:Refresh(session)
    hpPct = toNum(bars.hpFill_.props.width)
    spPct = toNum(bars.spFill_.props.width)
    check(nearly(hpPct, 50.0), string.format("HP=50 红条 50%%（实际 %s%%）", hpPct))
    check(nearly(spPct, 25.0), string.format("SP=25 蓝条 25%%（实际 %s%%）", spPct))
    check(bars.hpText_.props.text == "HP 50/100" and bars.spText_.props.text == "SP 25/100", "文字 HP 50/100 / SP 25/100")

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
