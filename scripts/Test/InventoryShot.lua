-- 背包 16 行可视截图辅助：新游戏 → 填充 30 格 → 打开背包覆盖层 → 截图
local GameApp = require("GameApp")
local TestItemData = require("Data/TestItemData")
local HudView = require("UI/HudView")

local app_ = nil
local frames_ = 0
local opened_ = false

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then return end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    if opened_ then return end
    local top = app_:GetStates():GetActiveState()
    if top and top.stateId == "EXPLORATION" and not opened_ then
        TestItemData.FillTestInventory(app_:GetInventory())
        HudView.Get():OpenInventory()
        opened_ = true
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    TestItemData.RegisterAll()
    app_:StartExplorationTest()
end

---@param eventType string
---@param eventData table
function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then app_:Stop() app_ = nil end
end
