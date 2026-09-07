-- ============================================================================
-- ExplorationShot：EXPLORATION / STORY 截图辅助（开发用）
-- 用法：UrhoXRuntime Test/ExplorationShot.lua -tapcode_dir=<项目根> -tool_mode \
--       -graphicssurfaceless -screenshot=<path> -screenshot-frame=120 \
--       [-mode=MENU|MOVEMENT] [-state=STORY] [-loadtest] [-yinyang] -skip_login
--   -mode=MENU 时显示功能入口；-state=STORY 进入剧情状态（验证 HUD 常驻）；
--   -loadtest 时先存档再读档（验证读档后 HUD 渲染）；
--   -yinyang 时进入探索后开启阴阳眼（验证滤色层 + 按钮 + 显隐）。
-- ============================================================================

local GameApp = require("GameApp")
local HudView = require("UI/HudView")

local app_ = nil
local mode_ = "MOVEMENT"
local state_ = "EXPLORATION"
local loadtest_ = false
local yinyang_ = false
local frames_ = 0

function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    local dt = eventData["TimeStep"]:GetFloat()
    frames_ = frames_ + 1
    app_:OnUpdate(dt)
    -- loadtest：进入 EXPLORATION 后第 5 帧执行 存档→清空→读档
    if loadtest_ and frames_ == 5 then
        local session = app_:GetSession()
        session:SetHp(42)
        session:SetSp(33)
        app_:GetSaveSystem():Save(1)
        app_:SetSession(nil)
        app_:GetStory():Reset()
        local ok = app_:LoadGame(1)
        print("[ExplorationShot] loadtest 读档: " .. tostring(ok))
    end
    -- yinyang：进入探索后第 5 帧开启阴阳眼（保留内嵌对话播放，
    -- v0.17.1 语义：对话播放中仍稳定扣除，截图可见 SP 下降）
    if yinyang_ and frames_ == 5 then
        local yy = app_:GetYinYang()
        if yy then
            yy:TryEnable("SHOT")
            print("[ExplorationShot] 阴阳眼开启: " .. tostring(yy:IsActive()))
        end
    end
end

function HandleKeyDown(eventType, eventData)
end

function Start()
    local ok, args = pcall(GetArguments)
    if ok and type(args) == "table" then
        for _, arg in ipairs(args) do
            local prefix = "-mode="
            if type(arg) == "string" and arg:sub(1, #prefix) == prefix then
                mode_ = arg:sub(#prefix + 1)
            end
            local sprefix = "-state="
            if type(arg) == "string" and arg:sub(1, #sprefix) == sprefix then
                state_ = arg:sub(#sprefix + 1)
            end
            if type(arg) == "string" and arg == "-loadtest" then
                loadtest_ = true
            end
            if type(arg) == "string" and arg == "-yinyang" then
                yinyang_ = true
            end
        end
    end
    app_ = GameApp.New()
    app_:Start()
    if state_ == "STORY" then
        app_:StartStoryTest("intro")
    else
        app_:StartExplorationTest()
        HudView.Get():SetBottomMode(mode_)
    end
    print("[ExplorationShot] 截图模式 state=" .. state_ .. " mode=" .. mode_
        .. (loadtest_ and "（loadtest）" or "")
        .. (yinyang_ and "（yinyang）" or ""))
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
