-- ============================================================================
-- 入口脚本
-- 职责：Start/Stop 生命周期、引擎事件转发给 GameApp。
-- 状态框架的完整说明见 GameApp / Core / States / Data 目录。
-- ============================================================================

local GameApp = require("GameApp")

---@type GameApp|nil
local app_ = nil

function Start()
    app_ = GameApp.New()
    app_:Start()
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    local ok, err = xpcall(function()
        app_:OnUpdate(eventData["TimeStep"]:GetFloat())
    end, debug.traceback)
    if not ok then
        print("[main][ERROR] Update 处理失败: " .. tostring(err))
        error(err, 0)
    end
end

---@param eventType string
---@param eventData KeyDownEventData
function HandleKeyDown(eventType, eventData)
    if not app_ then
        return
    end
    local ok, err = xpcall(function()
        app_:OnGlobalKeyDown(eventData["Key"]:GetInt())
    end, debug.traceback)
    if not ok then
        print("[main][ERROR] KeyDown 处理失败: " .. tostring(err))
        error(err, 0)
    end
end
