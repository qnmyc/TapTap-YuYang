local GameApp = require("GameApp")
local TestItemData = require("Data/TestItemData")
---@type any
local app
local frames=0
function Start()
    local state="LORE"
    for _,arg in ipairs(GetArguments()) do
        if arg:sub(1,7)=="-state=" then state=arg:sub(8) end
    end
    app=GameApp.New()
    app:Start()
    app:StartExplorationTest()
    if state=="INVENTORY" then TestItemData.FillTestInventory(app:GetInventory()) end
    app:GetStates():PushState(state)
end
function HandleUpdate(eventType,eventData)
    app:OnUpdate(eventData["TimeStep"]:GetFloat())
    frames=frames+1
    if frames>150 then engine:Exit() end
end
function HandleKeyDown(eventType,eventData) end
function Stop()
    if app then app:Stop() end
end
