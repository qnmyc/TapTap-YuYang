-- ============================================================================
-- ListShot：存读档列表 / 背包列表截图辅助（开发用）
-- 用法：UrhoXRuntime Test/ListShot.lua -tapcode_dir=<项目根> -tool_mode \
--       -graphicssurfaceless -screenshot=<绝对路径> -screenshot-frame=120 \
--       -which=<saveload_top|saveload_bottom|inventory_top|inventory_bottom>
-- 背包截图用测试数据填充（30 堆叠 + 2 空格），仅测试不进入正式流程。
-- ============================================================================

local GameApp = require("GameApp")
local HudView = require("UI/HudView")
local TestItemData = require("Data/TestItemData")

local app_ = nil
local which_ = "saveload_top"
local frames_ = 0
local prepared_ = false

function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    -- 第 3 帧：状态已就位，设置滚动位置（布局在后续渲染帧生效，
    -- SaveLoadView/InventoryView 的 UpdateLayout 会自动钳制到真实范围）
    if frames_ == 3 and not prepared_ then
        prepared_ = true
        if which_ == "saveload_top" or which_ == "saveload_bottom" then
            local state = app_:GetStates():GetState("SAVE_LOAD")
            local list = state and state.view_ and state.view_:GetList()
            if list then
                if which_ == "saveload_bottom" then
                    list:ScrollToBottom()
                else
                    list:SetScrollPosition(0)
                end
            end
        else
            local state = app_:GetStates():GetState("INVENTORY")
            local list = state and state.view_ and state.view_.list_
            if list then
                if which_ == "inventory_bottom" then
                    list:ScrollToBottom()
                else
                    list:SetScrollPosition(0)
                end
            end
        end
    end
end

function HandleKeyDown(eventType, eventData)
end

function Start()
    local ok, args = pcall(GetArguments)
    if ok and type(args) == "table" then
        for _, arg in ipairs(args) do
            local prefix = "-which="
            if type(arg) == "string" and arg:sub(1, #prefix) == prefix then
                which_ = arg:sub(#prefix + 1)
            end
        end
    end
    app_ = GameApp.New()
    app_:Start()
    app_:StartNewGame()
    if which_ == "saveload_top" or which_ == "saveload_bottom" then
        app_:GetStates():PushState("SAVE_LOAD", { mode = "SAVE" })
    else
        TestItemData.FillTestInventory(app_:GetInventory())
        HudView.Get():OpenInventory()
    end
    print("[ListShot] 截图模式 which=" .. which_)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
