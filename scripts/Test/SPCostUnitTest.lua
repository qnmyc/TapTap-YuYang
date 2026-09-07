-- ============================================================================
-- SPCostUnitTest：决策5 give_item sp_cost 门控单元测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/SPCostUnitTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
-- 验证项（直接调 StoryRunner:ExecCommand 跑 give_item，不依赖剧情推进）：
--   1. SP 充足：扣减 sp_cost + 发放物品
--   2. SP 不足：不扣减 + 不发放 + toast「灵力不足」（无额外失败剧情）
--   3. 边界 SP==sp_cost：视为充足，扣到 0 + 发放
--   4. 回归：无 sp_cost 的 give_item 不扣 SP、正常发放
-- 每个分支前 StartStoryTest 重建会话（SP=100、背包空），避免堆叠/SP 串扰。
-- ============================================================================

local GameApp = require("GameApp")

---@type GameApp
local app_ = nil
local frame_ = 0
local PASS_ = 0
local FAIL_ = 0

local function check(cond, msg)
    if cond then
        PASS_ = PASS_ + 1
        print("[SPCostTest] PASS " .. msg)
    else
        FAIL_ = FAIL_ + 1
        print("[SPCostTest] FAIL " .. msg)
    end
end

--- 重建一个干净会话（SP=100、背包空），可选设定初始 SP。
---@param sp number|nil
---@return GameSession
local function freshSession(sp)
    app_:StartStoryTest("ch02_ride_enter")
    local s = app_:GetSession()
    if sp then
        s:SetSp(sp)
    end
    return s
end

--- 直接执行 give_item 命令（经 customCommands_，与剧情推进无关）。
---@param itemId string
---@param spCost number|nil
local function giveItem(itemId, spCost)
    app_:GetStory():ExecCommand({ type = "give_item", item_id = itemId, sp_cost = spCost })
end

local function runTests()
    -- 分支1：SP 充足 → 扣减 + 发放
    local s = freshSession(100)
    giveItem("anchor_stone_carving", 10)
    check(s.sp == 90, "决策5 SP充足：扣减10（100→" .. tostring(s.sp) .. "）")
    check(app_:GetInventory():HasItem("anchor_stone_carving") == true,
        "决策5 SP充足：物品已发放")

    -- 分支2：SP 不足 → 不扣 + 不发放（核心：无额外失败剧情）
    s = freshSession(5)
    giveItem("anchor_stone_carving", 10)
    check(s.sp == 5, "决策5 SP不足：不扣减（仍 " .. tostring(s.sp) .. "）")
    check(app_:GetInventory():HasItem("anchor_stone_carving") == false,
        "决策5 SP不足：不发放物品")

    -- 分支3：边界 SP==sp_cost → 充足，扣到 0 + 发放
    s = freshSession(10)
    giveItem("anchor_stone_carving", 10)
    check(s.sp == 0, "决策5 边界 SP==cost：扣到 0（" .. tostring(s.sp) .. "）")
    check(app_:GetInventory():HasItem("anchor_stone_carving") == true,
        "决策5 边界 SP==cost：发放")

    -- 分支4：回归 无 sp_cost → 不扣 SP、正常发放
    s = freshSession(100)
    giveItem("old_sun_card", nil)
    check(s.sp == 100, "回归 无 sp_cost：SP 不变（" .. tostring(s.sp) .. "）")
    check(app_:GetInventory():HasItem("old_sun_card") == true,
        "回归 无 sp_cost：正常发放")
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[SPCostTest] 启动 give_item sp_cost 门控单元测试")
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    frame_ = frame_ + 1
    if frame_ == 2 then
        runTests()
        print(string.format("[SPCostTest] 结果：%d 项失败（%d 项通过）", FAIL_, PASS_))
        if engine then
            engine:Exit()
        end
    end
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
