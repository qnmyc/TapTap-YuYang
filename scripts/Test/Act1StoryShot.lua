-- ============================================================================
-- Act1StoryShot：第一幕关键剧情画面截图（开发用，视觉验证）
-- 用法：UrhoXRuntime Test/Act1StoryShot.lua -tapcode_dir=/workspace -tool_mode \
--       -graphicssurfaceless -screenshot=<绝对路径> -screenshot-frame=60 \
--       -node=<节点ID> -skip_login
-- 用 StartStoryTest(node) 从指定剧情节点创建测试会话并停在阻塞点截图：
--   ch01_talisman_choice    黄符选择（choice 画面）
--   ch01_zhou_menu          五问题 topic_menu（含「结束提问」禁用门控）
--   ch01_safehouse_choice   安全屋四选一菜单
--   ch01_nextday_contract_doc 次日外聘合同（document 覆盖层）
-- 缺省停在开场旁白（ch01_nightmare_01）。
-- ============================================================================

local GameApp = require("GameApp")

local app_ = nil
local node_ = "ch01_nightmare_01"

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
            local prefix = "-node="
            if type(arg) == "string" and arg:sub(1, #prefix) == prefix then
                node_ = arg:sub(#prefix + 1)
            end
        end
    end
    app_ = GameApp.New()
    app_:Start()
    app_:StartStoryTest(node_)
    print("[Act1Shot] 截图节点: " .. tostring(node_))
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
