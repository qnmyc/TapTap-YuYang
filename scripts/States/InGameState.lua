-- ============================================================================
-- IN_GAME 状态：「游戏是否在进行」的上位容器
-- 职责（本阶段原型）：
--   1. 常驻内容（与 STORY / EXPLORATION 等玩法子状态共存）：
--      - 正式/测试场景 + 赵叶方向立绘（GameSceneView + PlayerController）
--      - 完整 HUD（状态条 + 左下双模式视觉；双击右侧热区打开菜单）
--   2. 每帧驱动场景视图（跟随相机 + 角色位置投影）与 HP/SP 状态条刷新。
-- 归属边界：BottomModeView 由本状态常驻显示，但仅 EXPLORATION 激活输入并控制角色。
-- IN_GAME 不写 GameSession.currentState，不接收输入。
-- ============================================================================

local BaseState = require("States/BaseState")
local PlayerController = require("Core/PlayerController")
local GameSceneView = require("UI/GameSceneView")
local HudView = require("UI/HudView")
local HudLayout = require("UI/HudLayout")

---@type any
local InGameState = BaseState.New()
InGameState.stateId = "IN_GAME"
InGameState.isOverlay = false

local MOVE_SPEED = 320

function InGameState:OnEnter(params)
    local ok, err = xpcall(function()
        self:EnterInGame()
    end, debug.traceback)
    if not ok then
        print("[IN_GAME][ERROR] 进入失败: " .. tostring(err))
        error(err, 0)
    end
    print("[State] IN_GAME 进入（游戏进行中，场景 + HUD 已挂载）")
end

function InGameState:EnterInGame()
    local world = GameSceneView
    -- ---- 角色控制器（数据与表现分离，归属 IN_GAME） ----
    self.controller_ = PlayerController.New({
        x = world.WORLD_W * 0.5,
        y = world.WORLD_H * 0.5,
        speed = MOVE_SPEED,
        halfSize = world.PLAYER_SIZE * 0.5,
        bounds = {
            minX = world.PLAYER_SIZE * 0.5,
            maxX = world.WORLD_W - world.PLAYER_SIZE * 0.5,
            minY = world.PLAYER_SIZE * 0.5,
            maxY = world.WORLD_H - world.PLAYER_SIZE * 0.5,
        },
    })

    -- ---- 场景层（sceneContainer，最底，所有玩法子状态之下） ----
    self.sceneView_ = GameSceneView.New(self.controller_)
    -- 注入阴阳眼系统：调查物按 interaction_mode 注册显隐（GameSceneView 合成可见性）
    if self.app.GetYinYang then
        self.sceneView_:SetYinYangSystem(self.app:GetYinYang())
    end
    self.sceneLayer_ = self.app:GetUI():MountLayer(self.sceneView_:Build(), "scene")

    -- ---- HUD 层（hudContainer，完整视觉常驻；BottomMode 输入由 EXPLORATION 激活） ----
    self.hudLayer_ = self.app:GetUI():MountLayer(HudView.CreateRoot(self.app), "hud")

    -- ---- 每帧驱动场景视图 + 状态条刷新 ----
    -- 注意：不能直接 SubscribeToEvent("Update")，会破坏入口脚本 HandleUpdate 约定，
    --       统一走 GameApp 的 Update 钩子。
    self.updateHook_ = function(dt)
        self:OnSceneUpdate(dt)
    end
    self.app:AddUpdateHook(self.updateHook_)

    -- 仅在右侧菜单附近的小热区双击，唤出右侧滑入菜单。
    -- 高优先级输入识别不依赖控件冒泡，因此剧情选项期间同样可用；
    -- PAUSE/SAVE_LOAD 等覆盖状态在栈顶时不捕获，保证菜单按钮本身可点击。
    self.app:GetUI():SetSafeDoubleTapHandler(function()
        local top = self.app:GetStates():GetActiveState()
        local cgPlaying = top and top.stateId == "STORY" and top.nightmareActive_ == true
        if top and not top.isOverlay and top.stateId ~= "IN_GAME" and not cgPlaying then
            self.app:GetStates():PushState("PAUSE", { source = "hud_double_tap" })
        end
    end, HudLayout.PAUSE_MENU_TRIGGER, function()
        local top = self.app:GetStates():GetActiveState()
        local cgPlaying = top and top.stateId == "STORY" and top.nightmareActive_ == true
        return top ~= nil and not top.isOverlay and top.stateId ~= "IN_GAME" and not cgPlaying
    end)
end

--- IN_GAME 每帧更新（场景投影 + HP/SP 状态条 + 阴阳眼按钮三态；
--- 与玩法子状态的输入无关）
---@param dt number
function InGameState:OnSceneUpdate(dt)
    if self.sceneView_ then
        self.sceneView_:RefreshStoryItems(self.app:GetSession())
        self.sceneView_:Update(self.app:GetUI():GetSafeRect())
    end
    if self.app:GetSession() then
        HudView.Get():RefreshStatusBars()
    end
    -- 阴阳眼按钮三态刷新（显隐由 SetMovementTarget 控制，此处只改外观）
    HudView.Get():RefreshYinYangButton()
end

---@return PlayerController|nil 角色控制器（EXPLORATION 绑定摇杆用）
function InGameState:GetController()
    return self.controller_
end

---@return GameSceneView|nil
function InGameState:GetSceneView()
    return self.sceneView_
end

function InGameState:OnExit()
    print("[State] IN_GAME 退出（游戏未在进行，场景 + HUD 卸载）")
    if self.updateHook_ then
        self.app:RemoveUpdateHook(self.updateHook_)
        self.updateHook_ = nil
    end
    self.app:GetUI():SetSafeDoubleTapHandler(nil)
    self.controller_ = nil
    -- 场景视图销毁：反注册阴阳眼对象（避免悬挂引用）
    if self.sceneView_ and self.sceneView_.Shutdown then
        self.sceneView_:Shutdown()
    end
    self.sceneView_ = nil
    -- 场景层与 HUD 层分别卸载（不共用 BaseState.layer_）
    if self.sceneLayer_ then
        self.app:GetUI():UnmountLayer(self.sceneLayer_)
        self.sceneLayer_ = nil
    end
    if self.hudLayer_ then
        self.app:GetUI():UnmountLayer(self.hudLayer_)
        self.hudLayer_ = nil
    end
    self.layer_ = nil
end

function InGameState:OnPause()
    -- 玩法子状态 / 覆盖层在上方时场景与 HUD 仍保持显示
end

function InGameState:OnResume()
    -- 不允许单独停留在 IN_GAME 上；若栈顶变成自己，说明玩法子状态已全部退出
    local top = self.app:GetStates():GetActiveState()
    if top == self then
        log:Write(LOG_WARNING, "IN_GAME: 栈顶没有玩法子状态，返回主菜单")
        self.app:ExitToMainMenu()
    end
end

function InGameState:OnUpdate(dt)
end

function InGameState:OnKeyDown(key)
    return false
end

function InGameState:OnPointerDown(x, y, safeX, safeY)
    return false
end

return InGameState
