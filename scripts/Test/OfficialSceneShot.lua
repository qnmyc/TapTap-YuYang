-- ============================================================================
-- OfficialSceneShot：正式剧情场景探索画面截图（开发用，视觉验证）
-- 用法：UrhoXRuntime Test/OfficialSceneShot.lua -tapcode_dir=/workspace -tool_mode \
--       -graphicssurfaceless -screenshot=<绝对路径> -screenshot-frame=60 \
--       -scene=<场景ID> -skip_login
-- 场景 ID（统一规格全名；旧短名经 StoryRegistry.ResolveScene 兼容）：
--   ch01_rental_room / ch01_apartment_corridor / ch01_abandoned_carport /
--   ch01_safehouse / ch01_rental_room_next_day
-- 直接以指定 current_scene 构造会话并进入 EXPLORATION（待命节点 + 场景调查物品显隐），
-- 不跑完整剧情链（链路正确性由 OfficialStoryFlowTest 覆盖）。
-- ============================================================================

local GameApp = require("GameApp")
local GameSession = require("Core/GameSession")
local OfficialStory = require("Data/OfficialStoryData")
local Registry = require("Data/StoryRegistry")

local scene_ = "ch01_rental_room"

function HandleUpdate(eventType, eventData)
    if app_ then
        app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    end
end

function HandleKeyDown(eventType, eventData)
end

function Start()
    local ok, args = pcall(GetArguments)
    if ok and type(args) == "table" then
        for _, arg in ipairs(args) do
            local prefix = "-scene="
            if type(arg) == "string" and arg:sub(1, #prefix) == prefix then
                scene_ = arg:sub(#prefix + 1)
            end
        end
    end
    app_ = GameApp.New()
    app_:Start()
    ---@type GameSession
    local session = GameSession.New()
    session:NewGame()
    session.currentState = "EXPLORATION"
    local resolved = Registry.ResolveScene(scene_)
    session:SetFlagValue("current_scene", resolved)
    local idle = OfficialStory.ResolveIdleNode(session) or "ch01_room_idle"
    session.currentStoryNode = idle
    app_:SetSession(session)
    app_:GetStates():ReplaceState("EXPLORATION")
    print("[SceneShot] 截图场景: " .. tostring(resolved) .. "（待命 " .. tostring(idle) .. "）")
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
