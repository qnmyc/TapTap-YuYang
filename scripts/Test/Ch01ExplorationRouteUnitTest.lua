-- 第一章探索路线回归：不启动完整游戏，只验证空间门控与关键交互规则。
local UI = require("urhox-libs/UI")
---@type any
local ExplorationState = require("States/ExplorationState")
local SceneData = require("Data/SceneData")
local Registry = require("Data/StoryRegistry")
local RoomStory = require("Data/Ch01RoomStoryData")
local CorridorStory = require("Data/Ch01CorridorStoryData")

local PASS = 0
local FAIL = 0

local function check(cond, msg)
    if cond then
        PASS = PASS + 1
        print("[Ch01RouteTest] PASS " .. msg)
    else
        FAIL = FAIL + 1
        print("[Ch01RouteTest] FAIL " .. msg)
    end
end

function Start()
    UI.Init({ theme = "default-dark", scale = UI.Scale.DEFAULT })

    local flags = {}
    local currentScene = "ch01_mailbox_landing"
    local currentNode = nil
    local session = {
        GetFlagValue = function(_, key)
            if key == "current_scene" then return currentScene end
            return flags[key]
        end,
        SetFlagValue = function(_, key, value)
            if key == "current_scene" then currentScene = value else flags[key] = value end
        end,
        GetFlag = function(_, key) return flags[key] == true end,
    }
    local story = {
        GetCurrentNodeId = function() return currentNode end,
    }
    local app = {
        GetSession = function() return session end,
        GetStory = function() return story end,
    }
    local moveX = -1
    local controller = {
        x = 0, y = 0,
        bounds = SceneData.GetWalkBounds("ch01_mailbox_landing"),
        GetMoveVector = function() return moveX, 0, 1 end,
        ClearInput = function() end,
    }
    local nextSpawn = nil
    local sceneView = {
        SetNextSpawn = function(_, id) nextSpawn = id end,
    }

    ExplorationState.app = app
    ExplorationState.controller_ = controller
    ExplorationState.storyActive_ = false
    ExplorationState.awaitingChoice_ = false
    ExplorationState.edgeTransitionScene_ = nil
    ExplorationState.edgeBlockedId_ = nil

    local toastMessage = nil
    local oldToast = UI.Toast.Show
    UI.Toast.Show = function(msg) toastMessage = msg end

    controller.x = controller.bounds.minX
    check(ExplorationState:TryEdgeTransition(sceneView) == false,
        "未完成邮箱事件时不能从邮箱区绕去空地")
    check(currentScene == "ch01_mailbox_landing" and toastMessage == "先检查一楼的邮箱。",
        "被门控时留在原场景并给明确提示")

    flags.ch01_talisman_used = true
    flags.ch01_yard_sealed_done = true
    ExplorationState.edgeTransitionScene_ = nil
    check(ExplorationState:TryEdgeTransition(sceneView) == true,
        "完成黄符事件后邮箱区左侧通往空地")
    check(currentScene == "ch01_building_yard" and nextSpawn == "from_mailbox",
        "邮箱区到空地使用正确出生点")

    controller.bounds = SceneData.GetWalkBounds("ch01_building_yard")
    controller.x = controller.bounds.maxX
    moveX = 1
    ExplorationState.edgeTransitionScene_ = nil
    nextSpawn = nil
    check(ExplorationState:TryEdgeTransition(sceneView) == true,
        "空地事件完成后仍可从最右侧原路返回")
    check(currentScene == "ch01_mailbox_landing" and nextSpawn == "from_yard",
        "空地返回邮箱区使用正确出生点")

    ExplorationState.storyActive_ = true
    ExplorationState.awaitingChoice_ = false
    check(ExplorationState:CanUseWorldInteraction() == false,
        "调查或事件台词播放时禁止换场和新交互")
    ExplorationState.awaitingChoice_ = true
    currentNode = "ch01_corr_idle"
    check(ExplorationState:CanUseWorldInteraction() == true,
        "楼道待命选项允许继续空间探索")
    currentNode = "ch01_zhou_menu_intro"
    check(ExplorationState:CanUseWorldInteraction() == false,
        "周大伟五问菜单不会被场景交互覆盖")

    local room = SceneData.Get("ch01_rental_room")
    local shed = SceneData.Get("ch01_abandoned_carport")
    check(room.exits[1].node == "ch01_room_exit",
        "真实房门使用唯一空间离开结算节点")
    check(shed.npcs[1].node == "ch01_zhou_interact",
        "周大伟交互先经过纸角门控")
    check(Registry.investigate_items.corr_mailbox.repeat_node == "ch01_corr_mailbox_repeat",
        "邮箱重复调查不会成为无响应热点")
    local roomChoice = RoomStory.nodes.ch01_room_choice.cmds[1].options[1]
    local corridorChoice = CorridorStory.nodes.ch01_corr_idle.cmds[1].options[1]
    check(roomChoice["goto"] == "ch01_room_door_hint",
        "出租屋去向选项只提示房门，不直接换场")
    check(corridorChoice.id == "opt_to_mailbox"
            and corridorChoice["goto"] == "ch01_corr_mailbox_hint",
        "楼道去向选项只提示电梯，不再跳过邮箱直达车棚")
    check(CorridorStory.nodes.ch01_zhou_interact ~= nil
            and CorridorStory.nodes.ch01_corr_mailbox_repeat ~= nil,
        "第一章空间适配节点已注册")

    UI.Toast.Show = oldToast
    print(string.format("[Ch01RouteTest] 结果：%d 项通过，%d 项失败", PASS, FAIL))
    UI.Shutdown()
    if engine then engine:Exit() end
end

function Stop()
end
