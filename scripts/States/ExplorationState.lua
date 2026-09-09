-- ============================================================================
-- EXPLORATION 状态：探索玩法（摇杆移动 + 探索对话 + 场景交互）
-- 职责：
--   1. 激活 HUD 的 BottomModeView（虚拟摇杆 + 背包/线索/世界观入口）。
--   2. 探索对话：进入时若 session.currentStoryNode 有待播剧情，同步显示对话盒
--      （DialogueView）——场景、HUD、摇杆、对话同屏；对话只推进剧情。
--   3. 移动输入：摇杆与 WASD/方向键统一进入 PlayerController；MENU 模式 / 覆盖层 /
--      选择器打开时立即失效。
--   4. 场景交互：调查物 / 出口 / NPC 统一为「交互候选」（靠近才进候选，阴阳眼
--      门控），玩家点右下「调查」按钮：单候选直接调查，多候选打开中轴滑动选择器
--      （CenterSnapSelector）。世界坐标直点调查物保留为兼容路径（D-017）。
-- 归属边界：测试场景 / 角色立绘 / 跟随相机 / HP-SP 状态条 / 暂停按钮属于 IN_GAME。
-- 剧情/物品/线索/存档：全部由既有 StoryRunner / StoryRegistry / InventoryModel /
--   SaveSystem 承载；探索层只触发（BeginDialogue / 出口 node / set_scene），
--   不复制剧情文本、不新建平行系统。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")
local DialogueView = require("UI/DialogueView")
local HudView = require("UI/HudView")
local GameSceneView = require("UI/GameSceneView")
local InputDebug = require("Core/InputDebug")
local YinYangSystem = require("Core/YinYangSystem")
local CenterSnapSelector = require("UI/CenterSnapSelector")
local Registry = require("Data/StoryRegistry")
local OfficialStory = require("Data/OfficialStoryData")
local SceneData = require("Data/SceneData")
local HudLayout = require("UI/HudLayout")
local Display = require("Core/Display")

local ExplorationState = BaseState.New()
ExplorationState.stateId = "EXPLORATION"

-- 右下「调查」按钮（手动命中；safe-local 基准像素）
local INTERACT_BTN_W = 132
local INTERACT_BTN_H = 56
local INTERACT_BTN_RIGHT = 16
local INTERACT_BTN_BOTTOM = 166

-- 只有真正的探索待命选择允许玩家一边保留选项一边操作场景。
-- 事件选择（例如 NPC topic_menu）即使也使用 DialogueView，也不能被新交互覆盖。
local FREE_EXPLORE_CHOICE_NODES = {
    ch01_room_choice = true,
}

function ExplorationState:OnEnter(params)
    local ok, err = xpcall(function()
        self:EnterExploration(params)
    end, debug.traceback)
    if not ok then
        print("[EXPLORATION][ERROR] 进入探索失败: " .. tostring(err))
        error(err, 0)
    end
end

function ExplorationState:EnterExploration(params)
    local app = self.app
    if not app:GetSession() then
        app:GetStates():ReplaceState("MAIN_MENU")
        return
    end

    -- 角色控制器属于 IN_GAME（场景归属）；EXPLORATION 只绑定移动输入
    local ingame = app:GetStates():GetState("IN_GAME")
    self.controller_ = ingame and ingame:GetController() or nil
    if not self.controller_ then
        print("[EXPLORATION][ERROR] 未找到 IN_GAME 角色控制器")
        app:GetStates():ReplaceState("MAIN_MENU")
        return
    end

    -- ---- 探索对话（与场景/HUD 同屏；对话盒抬高右移避开左下摇杆） ----
    -- choiceModal=false：待命选项「穿透」——与自由探索同屏共存（可边探索边对话），
    -- 选项只捕获落在其上的点击，其余点击放行给世界交互/移动。
    self.dialogue_ = DialogueView.New({ choiceModal = false })
    local dialogueBox = self.dialogue_:Build()
    self.dialogue_:SetVisible(false)
    self.dialogue_.onClick = function()
        self:OnDialogueClick()
    end
    self.dialogue_.onChoice = function(index)
        self:OnChoiceSelected(index)
    end
    self.storyActive_ = false
    self.awaitingChoice_ = false
    ---@type string|nil 已触发边缘切换的来源场景；目标场景应用后自动清空
    self.edgeTransitionScene_ = nil
    ---@type string|nil 当前正在提示的受阻边缘；离开边缘后清空
    self.edgeBlockedId_ = nil
    -- 剧情分支选择器根（中轴滑动，与探索候选共用组件）
    local dialogueSelectorRoot = self.dialogue_:GetSelectorRoot()

    -- ---- 交互候选 / 阴阳眼注册（测试方块由本状态注册；调查物由 GameSceneView
    --      按 interaction_mode 注册，见 RefreshStoryItems） ----
    local yinyang = app:GetYinYang()
    self.yinyangBlocksRegistered_ = {}
    self.interactCandidates_ = {}
    self.interactSelected_ = nil
    local sceneView = ingame and ingame:GetSceneView() or nil
    if sceneView then
        sceneView:RefreshStoryItems(app:GetSession())
        -- 测试模式阴阳眼方块（current_scene=nil）由本状态注册显隐
        for _, block in ipairs(sceneView:GetYinYangBlocks()) do
            yinyang:RegisterYinYangObject(block, block.data.mode)
            self.yinyangBlocksRegistered_[#self.yinyangBlocksRegistered_ + 1] = block
        end
    end

    -- ---- 交互提示 + 右下「调查」按钮（单候选直接调查 / 多候选开选择器） ----
    self.interactHint_ = UI.Label {
        id = "explorationInteractHint",
        text = "",
        fontSize = 14,
        fontColor = { 200, 190, 255, 255 },
        position = "absolute",
        left = 230,
        bottom = INTERACT_BTN_BOTTOM + INTERACT_BTN_H + 8,
        width = 420,
        pointerEvents = "none",
        visible = false,
    }
    self.interactBtnLabel_ = UI.Label {
        id = "explorationInteractBtnLabel",
        text = "调查",
        fontSize = 18,
        fontColor = { 250, 250, 255, 255 },
        textAlign = "center",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "none",
    }
    self.interactBtn_ = UI.Panel {
        id = "explorationInteractBtn",
        position = "absolute",
        right = INTERACT_BTN_RIGHT,
        bottom = INTERACT_BTN_BOTTOM,
        width = INTERACT_BTN_W,
        height = INTERACT_BTN_H,
        backgroundColor = { 90, 130, 200, 235 },
        borderColor = { 160, 200, 255, 255 },
        borderWidth = 2,
        borderRadius = 10,
        pointerEvents = "none",   -- 手动命中（引擎 findWidgetAt 对挂载层子树失效）
        visible = false,
        children = { self.interactBtnLabel_ },
    }

    -- ---- 探索交互选择器（多候选中轴滑动；独立于剧情分支选择器） ----
    self.interactSelector_ = CenterSnapSelector.New({
        kind = "investigate",
        title = "选择交互目标",
        onConfirm = function(index, item)
            self:OnInteractConfirmed(item)
        end,
    })
    local interactSelectorRoot = self.interactSelector_:Build()
    self.interactSelector_:Hide()

    local children = {
        self.interactHint_,
        dialogueBox,
        self.interactBtn_,
        interactSelectorRoot,
    }
    if dialogueSelectorRoot then
        children[#children + 1] = dialogueSelectorRoot
    end
    local layer = UI.Panel {
        id = "explorationLayer",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "box-none",
        children = children,
    }
    self:MountLayer(layer)

    -- 交互按钮位于状态挂载层中，部分运行端的控件命中不会下钻该子树，因此继续
    -- 使用全局输入做确定性命中。监听优先级高于 StateStack，命中后停止传播，
    -- 避免同一次点击被状态栈再次处理；剧情/交互选择器的 priority=30 仍优先。
    self.interactInputEnabled_ = true
    self.interactPointerListenerId_ = UI.Input.On("PointerDown", function(event)
        if not self.interactInputEnabled_ then
            return
        end
        if event.pointerType == "mouse" and event.button ~= nil and event.button ~= MOUSEB_LEFT then
            return
        end
        local x, y = event.x, event.y
        local scale = UI.GetScale()
        if scale and scale > 0 and scale ~= 1 then
            x, y = x / scale, y / scale
        end
        if not Display.IsPointInSafeArea(x, y) then
            return
        end
        local safeX, safeY = Display.ToSafeLocal(x, y)
        if self:HitInteractButton(safeX, safeY) then
            self:OnInteractButton()
            if event.StopPropagation then
                event:StopPropagation()
            end
        end
    end, 20)

    -- 激活 HUD 的摇杆 + 三入口（BottomModeView）
    HudView.Get():SetMovementTarget(self.controller_)

    -- ---- 播放探索对话（若有待播剧情节点） ----
    local session = app:GetSession()
    local nodeId = session.currentStoryNode or "exploration_start"
    if not self:BeginDialogue(nodeId) then
        print("[State] EXPLORATION 进入（无对话，纯探索，node=" .. nodeId .. "）")
    end
end

-- ---------------------------------------------------------------------------
-- 生命周期
-- ---------------------------------------------------------------------------

function ExplorationState:OnExit()
    self.awaitingSystemMessage_ = false
    if self.interactPointerListenerId_ then
        UI.Input.Off("PointerDown", self.interactPointerListenerId_)
        self.interactPointerListenerId_ = nil
    end
    self.interactInputEnabled_ = false
    HudView.Get():SetMovementTarget(nil)
    local yinyang = self.app:GetYinYang()
    yinyang:Disable(YinYangSystem.REASON.LEAVE_EXPLORATION)
    for _, block in ipairs(self.yinyangBlocksRegistered_ or {}) do
        yinyang:UnregisterYinYangObject(block)
    end
    -- 释放选择器输入监听（UI.Input 全局）
    if self.interactSelector_ then
        self.interactSelector_:Destroy()
    end
    if self.dialogue_ and self.dialogue_.DestroySelector then
        self.dialogue_:DestroySelector()
    end
    self.yinyangBlocksRegistered_ = nil
    self.interactCandidates_ = nil
    self.interactSelected_ = nil
    self.interactHint_ = nil
    self.interactBtn_ = nil
    self.interactBtnLabel_ = nil
    self.interactSelector_ = nil
    self.dialogue_ = nil
    self.storyActive_ = false
    self.awaitingChoice_ = false
    self.edgeTransitionScene_ = nil
    self.edgeBlockedId_ = nil
    self.controller_ = nil
    self:UnmountLayer()
end

--- 当前剧情是否只是与自由探索同屏的待命选项。
---@return boolean
function ExplorationState:IsFreeExploreChoice()
    if not (self.storyActive_ and self.awaitingChoice_) then
        return false
    end
    local story = self.app:GetStory()
    local nodeId = story and story:GetCurrentNodeId() or nil
    return type(nodeId) == "string"
        and (FREE_EXPLORE_CHOICE_NODES[nodeId] == true or nodeId:match("_idle$") ~= nil)
end

--- 场景交互仅在无剧情，或明确的探索待命选项期间开放。
---@return boolean
function ExplorationState:CanUseWorldInteraction()
    return not self.storyActive_ or self:IsFreeExploreChoice()
end

function ExplorationState:OnPause()
    self.interactInputEnabled_ = false
    HudView.Get():SetInputBlocked(true)
    -- 覆盖层压入：禁用两个选择器全局监听（对话待命选项 + 交互选择器），
    -- 避免其 priority=30 监听拦截覆盖层（PAUSE/SAVE_LOAD/INVENTORY）点击
    if self.dialogue_ and self.dialogue_.SetSelectorEnabled then
        self.dialogue_:SetSelectorEnabled(false)
    end
    if self.interactSelector_ then
        self.interactSelector_:SetEnabled(false)
    end
end

function ExplorationState:OnResume()
    self.interactInputEnabled_ = true
    HudView.Get():SetInputBlocked(false)
    if self.dialogue_ and self.dialogue_.SetSelectorEnabled then
        self.dialogue_:SetSelectorEnabled(true)
    end
    if self.interactSelector_ then
        self.interactSelector_:SetEnabled(true)
    end
    print("[State] EXPLORATION 恢复（输入已恢复）")
end

--- 模态选择器（交互选择器 / 模态剧情选择器）是否打开——打开时暂停移动/镜头/
--- 场景点击。EXPLORATION 待命选项是「穿透」选择器（modal=false），不算打开：
--- 待命选项与自由探索同屏共存（可边探索边对话），不冻结移动/候选。
---@return boolean
function ExplorationState:IsSelectorOpen()
    if self.interactSelector_ and self.interactSelector_:IsVisible()
        and self.interactSelector_:IsModal() then
        return true
    end
    if self.dialogue_ and self.dialogue_.GetSelector then
        local sel = self.dialogue_:GetSelector()
        if sel and sel:IsVisible() and sel:IsModal() then
            return true
        end
    end
    return false
end

---@param dt number
function ExplorationState:OnUpdate(dt)
    if self.dialogue_ then
        self.dialogue_:Update(dt)
        self.dialogue_:UpdateSelector(dt)
    end
    if self.interactSelector_ then
        self.interactSelector_:Update(dt)
    end
    -- 阴阳眼：栈顶才耗（覆盖层压入时本方法不被调用，自然停耗）
    self.app:GetYinYang():Update(dt)

    local ingame = self.app:GetStates():GetState("IN_GAME")
    local sceneView = ingame and ingame:GetSceneView() or nil
    if sceneView then
        sceneView:RefreshStoryItems(self.app:GetSession())
        if self.edgeTransitionScene_ ~= nil
            and sceneView.currentScene_ ~= self.edgeTransitionScene_ then
            self.edgeTransitionScene_ = nil
        end
    end

    -- 选择器打开：暂停角色移动与候选刷新（避免列表跳动/与摇杆抢手势）
    if self:IsSelectorOpen() then
        if self.controller_ then
            self.controller_:ClearInput()
        end
        return
    end

    if self:CanUseWorldInteraction() then
        self:RefreshInteractCandidates()
    else
        self.interactCandidates_ = {}
        self.interactSelected_ = nil
        self:RefreshInteractUI({}, nil)
    end
    if not self.controller_ then
        return
    end
    self:UpdateKeyboardInput()
    self.controller_:Update(dt)
    if not self:CanUseWorldInteraction() then
        return
    end
    if not self:TryAutoExit(sceneView) then
        self:TryEdgeTransition(sceneView)
    end
end

--- 门与电梯的“朝前走入”切换。auto_enter 出口不进入交互候选，也不显示右下
--- 交互键；角色与入口横向/纵向对齐后，持续朝配置方向移动即可触发。
---@param sceneView table|nil GameSceneView
---@return boolean transitioned
function ExplorationState:TryAutoExit(sceneView)
    local controller = self.controller_
    local session = self.app:GetSession()
    if not controller or not session or not sceneView then
        return false
    end
    local sceneId = Registry.ResolveScene(session:GetFlagValue("current_scene"))
    if self.edgeTransitionScene_ == sceneId then
        return false
    end
    local moveX, moveY, magnitude = controller:GetMoveVector()
    if magnitude <= 0.05 then
        return false
    end

    for _, exit in ipairs(sceneView:GetExits()) do
        local data = exit.data or {}
        if data.auto_enter then
            local direction = data.auto_direction
            local movingForward = (direction == "up" and moveY < -0.05)
                or (direction == "down" and moveY > 0.05)
                or (direction == "left" and moveX < -0.05)
                or (direction == "right" and moveX > 0.05)
            local dx = math.abs(controller.x - exit.x)
            local dy = math.abs(controller.y - exit.y)
            local radius = exit.radius or SceneData.DEFAULT_INTERACT_RADIUS
            local aligned
            if direction == "up" or direction == "down" then
                aligned = dx <= (data.auto_width or radius * 0.5) and dy <= radius
            else
                aligned = dy <= (data.auto_width or radius * 0.5) and dx <= radius
            end
            local enabled = not data.enabled_if
                or self.app:GetStory():EvalCondition(data.enabled_if, session)
            if movingForward and aligned and enabled then
                self.edgeTransitionScene_ = sceneId
                if self.storyActive_ then
                    self:EndDialogue()
                end
                controller:ClearInput()
                print("[EXPLORATION] 走入出口: " .. tostring(exit.id))
                self:TriggerExit(exit)
                return true
            end
        end
    end
    return false
end

--- 角色持续朝已配置的场景边缘移动时自动切场景。边缘连接不进入交互候选，
--- 也不显示“调查/进入”按钮，用于相邻场景之间的连续步行。
---@param sceneView table|nil GameSceneView
---@return boolean transitioned
function ExplorationState:TryEdgeTransition(sceneView)
    local controller = self.controller_
    local session = self.app:GetSession()
    if not controller or not controller.bounds or not session or not sceneView then
        return false
    end
    local sceneId = Registry.ResolveScene(session:GetFlagValue("current_scene"))
    local cfg = SceneData.Get(sceneId)
    if not cfg or not cfg.edge_exits or self.edgeTransitionScene_ == sceneId then
        return false
    end
    local moveX = controller:GetMoveVector()
    local epsilon = 1.0
    local blockedId = nil
    for _, edgeExit in ipairs(cfg.edge_exits) do
        local reached = (edgeExit.edge == "left" and moveX < -0.05
                and controller.x <= controller.bounds.minX + epsilon)
            or (edgeExit.edge == "right" and moveX > 0.05
                and controller.x >= controller.bounds.maxX - epsilon)
        local allowed = (not edgeExit.required_flag or session:GetFlag(edgeExit.required_flag))
            and (not edgeExit.blocked_if_flag or not session:GetFlag(edgeExit.blocked_if_flag))
        if reached and not allowed then
            blockedId = edgeExit.id
            if self.edgeBlockedId_ ~= blockedId then
                UI.Toast.Show(edgeExit.locked_hint or "现在还不能从这里离开。",
                    { type = "info", duration = 1.8 })
                self.edgeBlockedId_ = blockedId
            end
        end
        if reached and allowed and (edgeExit.to_scene or edgeExit.node) then
            self.edgeTransitionScene_ = sceneId
            if self.storyActive_ then
                self:EndDialogue()
            end
            if edgeExit.to_scene then
                session:SetFlagValue("current_scene", Registry.ResolveScene(edgeExit.to_scene))
            end
            if edgeExit.spawn_id then
                sceneView:SetNextSpawn(edgeExit.spawn_id)
            end
            controller:ClearInput()
            local destination = edgeExit.to_scene and SceneData.Get(edgeExit.to_scene)
            local entryNode = edgeExit.node
            if destination and destination.entry_node
                and not session:GetFlag(destination.entry_once_flag) then
                entryNode = destination.entry_node
            end
            if entryNode then
                self:BeginDialogue(entryNode)
            end
            print("[EXPLORATION] 边缘切换: " .. tostring(edgeExit.id)
                .. " → " .. tostring(edgeExit.to_scene))
            return true
        end
    end
    if blockedId == nil then
        self.edgeBlockedId_ = nil
    end
    return false
end

-- ---------------------------------------------------------------------------
-- 输入：键盘与摇杆统一进入 PlayerController
-- ----------------------------------------------------------------------------

function ExplorationState:UpdateKeyboardInput()
    local controller = self.controller_
    if HudView.Get():GetBottomMode() ~= HudView.MODE_MOVEMENT then
        controller:SetKeyboardVector(0, 0)
        return
    end
    local kx, ky = 0, 0
    if input:GetKeyDown(KEY_W) or input:GetKeyDown(KEY_UP) then ky = ky - 1 end
    if input:GetKeyDown(KEY_S) or input:GetKeyDown(KEY_DOWN) then ky = ky + 1 end
    if input:GetKeyDown(KEY_A) or input:GetKeyDown(KEY_LEFT) then kx = kx - 1 end
    if input:GetKeyDown(KEY_D) or input:GetKeyDown(KEY_RIGHT) then kx = kx + 1 end
    controller:SetKeyboardVector(kx, ky)
end

---@param key number
---@return boolean
function ExplorationState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self:OpenPause()
        return true
    end
    -- 交互选择器打开：方向键滑动中心项，空格/回车确认，ESC 已上面处理
    if self.interactSelector_ and self.interactSelector_:IsVisible() then
        local sel = self.interactSelector_
        if key == KEY_UP or key == KEY_W then
            sel:SetSelectedIndex(sel:GetSelectedIndex() - 1)
            return true
        elseif key == KEY_DOWN or key == KEY_S then
            sel:SetSelectedIndex(sel:GetSelectedIndex() + 1)
            return true
        elseif key == KEY_SPACE or key == KEY_RETURN then
            sel:ConfirmSelected()
            return true
        end
    end
    if key == KEY_SPACE or key == KEY_RETURN then
        if self.storyActive_ then
            self:OnDialogueClick()
            return true
        end
    end
    if key == KEY_F1 then
        self:DebugSetHp(50)
        return true
    end
    if key == KEY_F2 then
        self:DebugSetSp(25)
        return true
    end
    if key == KEY_F3 then
        self:DebugRestoreResources()
        return true
    end
    return false
end

--- 触摸/鼠标点击（StateStack 全局转发）。命中优先级：
---   选择器打开（消费）> 调查按钮 > 世界出口/NPC/调查物直点 > 阴阳眼方块 > 对话盒。
---@param x number
---@param y number
---@param safeX number
---@param safeY number
---@return boolean
function ExplorationState:OnPointerDown(x, y, safeX, safeY)
    -- 模态选择器打开：其自身 UI.Input 监听（priority=30 + StopPropagation）已独占
    -- 手势；这里防御性消费，避免误推进对话/触发世界点击。
    if self:IsSelectorOpen() then
        return true
    end
    -- 调查/事件/NPC 对话不能被新的场景交互覆盖。待命选项仍保持穿透，
    -- 让玩家可以直接走向目标，不必先关闭提示。
    if self.storyActive_ and not self:IsFreeExploreChoice() then
        local safe = self.app:GetUI():GetSafeRect()
        local rect = HudLayout.ResolveRect(safe, HudLayout.DIALOGUE)
        if safeX >= rect.x and safeX <= rect.x + rect.w
            and safeY >= rect.y and safeY <= rect.y + rect.h then
            self:OnDialogueClick()
        end
        return true
    end
    -- 剧情等待选择：EXPLORATION 待命选项是「穿透」选择器——落在选项上的点击已被
    -- 选择器 StopPropagation 消费（不会走到这里），走到这里的都是「非选项」点击，
    -- 应放行给世界交互/移动（可边探索边对话）。故这里不拦截。
    -- 右下「调查」按钮（手动命中）
    if self:HitInteractButton(safeX, safeY) then
        self:OnInteractButton()
        return true
    end
    -- 世界直点（兼容路径 D-017）：出口 > NPC > 调查物
    if self:TryWorldInteract(safeX, safeY) then
        return true
    end
    -- 阴阳眼测试方块（测试模式）
    if self:TryInteractYinYangBlock(safeX, safeY) then
        return true
    end
    -- 测试「旧档案盒」
    if self:HitProbeItem(safeX, safeY) then
        self:BeginDialogue("exploration_item_probe")
        return true
    end
    if not self.storyActive_ then
        return false
    end
    local safe = self.app:GetUI():GetSafeRect()
    local rect = HudLayout.ResolveRect(safe, HudLayout.DIALOGUE)
    if safeX >= rect.x and safeX <= rect.x + rect.w
        and safeY >= rect.y and safeY <= rect.y + rect.h then
        self:OnDialogueClick()
        return true
    end
    return false
end

--- 「调查」按钮命中判定（safe-local；按钮右下固定位置）
---@param safeX number
---@param safeY number
---@return boolean
function ExplorationState:HitInteractButton(safeX, safeY)
    if not (self.interactBtn_ and self.interactBtn_:IsVisible()) then
        return false
    end
    local safe = self.app:GetUI():GetSafeRect()
    local x1 = safe.w - INTERACT_BTN_RIGHT - INTERACT_BTN_W
    local x2 = safe.w - INTERACT_BTN_RIGHT
    local y2 = safe.h - INTERACT_BTN_BOTTOM
    local y1 = y2 - INTERACT_BTN_H
    return safeX >= x1 and safeX <= x2 and safeY >= y1 and safeY <= y2
end

--- 世界坐标直点交互（出口 / NPC / 调查物；命中需在交互范围内）
---@param safeX number
---@param safeY number
---@return boolean
function ExplorationState:TryWorldInteract(safeX, safeY)
    local ingame = self.app:GetStates():GetState("IN_GAME")
    local scene = ingame and ingame:GetSceneView() or nil
    if not (scene and scene.currentScene_) then
        return false
    end
    local safe = self.app:GetUI():GetSafeRect()
    -- 出口
    local ex = scene:HitTestExit(safeX, safeY, safe)
    if ex and not (ex.data and ex.data.auto_enter)
        and scene:DistanceToTarget(ex) <= ex.radius then
        self:ConfirmInteract(ex)
        return true
    end
    -- NPC
    local npc = scene:HitTestNpc(safeX, safeY, safe)
    if npc and scene:DistanceToTarget(npc) <= npc.radius then
        self:ConfirmInteract(npc)
        return true
    end
    -- 调查物（仅可调查的：阴阳眼门控已在 HitTestStoryItem 内过滤）
    local item = scene:HitTestStoryItem(safeX, safeY, safe)
    if item and scene:DistanceToTarget(item) <= item.radius then
        self:InvestigateItem(item)
        return true
    end
    return false
end

--- 屏幕坐标命中测试「旧档案盒」
---@param safeX number
---@param safeY number
---@return boolean
function ExplorationState:HitProbeItem(safeX, safeY)
    local ingame = self.app:GetStates():GetState("IN_GAME")
    local scene = ingame and ingame:GetSceneView() or nil
    if not scene then
        return false
    end
    return scene:ScreenHitTest(safeX, safeY, self.app:GetUI():GetSafeRect())
end

-- ---------------------------------------------------------------------------
-- 交互候选（统一：调查物 / 出口 / NPC / 阴阳眼测试方块）
-- 规则：靠近（距离 ≤ radius）且可见/可调查才进候选；排序 = 距离升序 →
--   同档 priority → 稳定 id（避免列表跳动）；隐藏对象立即移出候选，选中目标
--   失效时自动切换下一个。
-- ----------------------------------------------------------------------------

-- 同距离档判定阈值（世界像素；D-017 ε=24）
local DIST_EPSILON = 24

---@param a table
---@param b table
---@return boolean a 应排在 b 前
local function CandidateLess(a, b)
    if math.abs(a.dist - b.dist) > DIST_EPSILON then
        return a.dist < b.dist
    end
    if a.priority ~= b.priority then
        return a.priority < b.priority
    end
    return a.sortId < b.sortId
end

---@param candidate table|nil
---@return string
local function CandidateActionText(candidate)
    if not candidate then
        return "交互"
    end
    if candidate.kind == "exit" then
        return (candidate.data and candidate.data.action_label) or "进入"
    elseif candidate.kind == "npc" then
        return "交谈"
    end
    return "调查"
end

--- 每帧刷新交互候选
function ExplorationState:RefreshInteractCandidates()
    local ingame = self.app:GetStates():GetState("IN_GAME")
    local scene = ingame and ingame:GetSceneView() or nil
    if not (scene and self.interactCandidates_) then
        return
    end
    local yinyang = self.app:GetYinYang()
    local candidates = {}
    local testMode = (scene.currentScene_ == nil)

    -- 测试模式阴阳眼方块（current_scene=nil；正式场景不纳入测试方块）
    if testMode then
        for _, block in ipairs(scene:GetYinYangBlocks()) do
            if yinyang:IsObjectVisible(block)
                and scene:DistanceToBlock(block) <= GameSceneView.YY_INTERACT_RADIUS then
                candidates[#candidates + 1] = {
                    kind = "yyblock", target = block,
                    label = block.data.label,
                    dist = scene:DistanceToBlock(block),
                    priority = 50, sortId = block.data.id,
                    data = block.data,
                }
            end
        end
    end
    -- 调查物（可调查 = 场景归属 + 阴阳眼门控满足）
    for _, item in ipairs(scene:GetStoryItems()) do
        if item.investigable then
            local d = scene:DistanceToTarget(item)
            if d <= item.radius then
                candidates[#candidates + 1] = {
                    kind = "item", target = item,
                    label = item.data.label,
                    dist = d, priority = item.priority or 100, sortId = item.id,
                    data = item.data,
                }
            end
        end
    end
    -- 出口
    for _, ex in ipairs(scene:GetExits()) do
        local d = scene:DistanceToTarget(ex)
        if not (ex.data and ex.data.auto_enter) and d <= ex.radius then
            candidates[#candidates + 1] = {
                kind = "exit", target = ex,
                label = ex.label,
                dist = d, priority = ex.priority or 1, sortId = ex.id,
                data = ex.data,
            }
        end
    end
    -- NPC
    for _, npc in ipairs(scene:GetNpcs()) do
        local d = scene:DistanceToTarget(npc)
        if d <= npc.radius then
            candidates[#candidates + 1] = {
                kind = "npc", target = npc,
                label = npc.label,
                dist = d, priority = npc.priority or 1, sortId = npc.id,
                data = npc.data,
            }
        end
    end

    table.sort(candidates, CandidateLess)
    self.interactCandidates_ = candidates

    -- 选中目标失效（隐藏/离开范围）→ 自动切换；无候选则清空
    local selected = self.interactSelected_
    if selected then
        local stillValid = false
        for _, c in ipairs(candidates) do
            if c.target == selected then
                stillValid = true
                break
            end
        end
        if not stillValid then
            selected = nil
        end
    end
    if not selected and #candidates > 0 then
        selected = candidates[1].target
    end
    self.interactSelected_ = selected

    self:RefreshInteractUI(candidates, selected)
end

--- 刷新交互提示 + 「调查」按钮（单候选显示名称；多候选显示计数）
---@param candidates table[]
---@param selected table|nil
function ExplorationState:RefreshInteractUI(candidates, selected)
    local n = #candidates
    local selectedCandidate = nil
    if self.interactHint_ then
        if n > 0 and selected then
            -- selected 是 target；找到其 label
            local label = nil
            for _, c in ipairs(candidates) do
                if c.target == selected then
                    label = c.label
                    selectedCandidate = c
                    break
                end
            end
            self.interactHint_:SetText("可交互：" .. tostring(label)
                .. (n > 1 and ("（候选 " .. n .. "）") or ""))
            self.interactHint_:SetVisible(true)
        else
            self.interactHint_:SetVisible(false)
        end
    end
    if self.interactBtn_ then
        self.interactBtn_:SetVisible(n > 0)
        if self.interactBtnLabel_ then
            self.interactBtnLabel_:SetText(n > 1 and ("选择 " .. n)
                or CandidateActionText(selectedCandidate or candidates[1]))
        end
    end
end

---@return table[] 当前可交互候选（原始 target 列表，兼容既有测试）
function ExplorationState:GetInteractCandidates()
    local out = {}
    for _, c in ipairs(self.interactCandidates_ or {}) do
        out[#out + 1] = c.target
    end
    return out
end

---@return table|nil 当前选中的交互目标（原始 target）
function ExplorationState:GetInteractSelected()
    return self.interactSelected_
end

--- 选中目标对应的候选包装（含 kind/data）
---@return table|nil
function ExplorationState:GetSelectedCandidate()
    local selected = self.interactSelected_
    if not selected then
        return nil
    end
    for _, c in ipairs(self.interactCandidates_ or {}) do
        if c.target == selected then
            return c
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- 「调查」按钮 / 选择器
-- ----------------------------------------------------------------------------

--- 点击「调查」按钮：单候选直接交互；多候选打开中轴滑动选择器。
function ExplorationState:OnInteractButton()
    local candidates = self.interactCandidates_ or {}
    if #candidates == 0 then
        return
    end
    if #candidates == 1 then
        self:ConfirmInteract(candidates[1].target, candidates[1])
        return
    end
    -- 多候选：打开选择器（暂停移动/场景点击由 OnUpdate/OnPointerDown 门控）
    local items = {}
    local initial = 1
    for i, c in ipairs(candidates) do
        items[i] = { text = c.label, enabled = true, payload = c }
        if c.target == self.interactSelected_ then
            initial = i
        end
    end
    HudView.Get():SetInputBlocked(true)
    self.interactSelector_:Show(items, initial)
    if InputDebug.IsEnabled() then
        InputDebug.Log("EXPLORATION 打开交互选择器 候选=%d 中心=%d", #items, initial)
    end
end

--- 选择器确认回调（多候选）。
--- ⚠️ 选择器 onConfirm(index, item) 传的是「选择器项」{ text, enabled, payload }，
--- 候选包装在 item.payload（不是 item 本身）。这里解包后再 ConfirmInteract，
--- 否则 item.target 恒 nil → 选中中心项确认无任何反应（探索多候选无法调查）。
---@param item table 选择器项 { text, enabled?, payload = 候选包装 }
function ExplorationState:OnInteractConfirmed(item)
    self.interactSelector_:Hide()
    HudView.Get():SetInputBlocked(false)
    local cand = item and item.payload or item
    if cand and cand.target then
        self:ConfirmInteract(cand.target, cand)
    end
end

--- 确认交互一个目标（调查物 / 出口 / NPC / 测试方块）
---@param target table
---@param cand table|nil 候选包装（缺省时按 target 推断）
function ExplorationState:ConfirmInteract(target, cand)
    if not target then
        return
    end
    local kind = cand and cand.kind or target.kind
    if kind == "exit" then
        self:TriggerExit(target)
    elseif kind == "npc" then
        self:TalkNpc(target)
    elseif kind == "item" then
        self:InvestigateItem(target)
    elseif kind == "yyblock" then
        UI.Toast.Show("交互：" .. tostring(target.data.label), { type = "info", duration = 1.2 })
    else
        -- 直接传入的 scene item/exit/npc（世界点击路径）
        if target.data and target.data.first_node then
            self:InvestigateItem(target)
        elseif target.data and (target.data.node or target.data.to_scene) then
            self:TriggerExit(target)
        end
    end
end

--- 调查一个剧情调查物（首次/重复分流；结果由既有 StoryRunner 承载）
---@param item table 场景视图调查物运行时项
function ExplorationState:InvestigateItem(item)
    local session = self.app:GetSession()
    if self.storyActive_ and session
        and session:GetFlagValue("current_scene") == "ch01_carport_loft" then
        return
    end
    local investigated = session and session:IsTargetInvestigated(item.id)
    local nodeId = investigated and item.data.repeat_node or item.data.first_node

    -- 原始文案未提供重复调查内容时，repeat_node 可省略；再次点击
    -- 保持在探索状态，不虚构台词，也不把 nil 传给 StoryRunner。
    if investigated and item.data.repeat_node == nil then
        print("[EXPLORATION] 调查物无重复内容: " .. tostring(item.id))
        return
    end

    -- 先确认注册的剧情节点可用，再写入已调查状态。这样数据断链时
    -- 不会把物品永久标成「已调查」，修复数据后玩家仍可正常触发。
    local story = self.app:GetStory()
    if type(nodeId) ~= "string" or not story or not story:GetNode(nodeId) then
        print("[Exploration][ERROR] 调查物节点缺失: " .. tostring(item.id)
            .. " -> " .. tostring(nodeId))
        return
    end

    if session and not investigated then
        session:MarkTargetInvestigated(item.id)
    end
    print("[EXPLORATION] 调查物品: " .. tostring(item.id)
        .. " → " .. tostring(nodeId) .. "（重复=" .. tostring(investigated) .. "）")
    self:BeginDialogue(nodeId)
end

--- 与 NPC 对话（触发既有剧情节点；台词由 StoryRunner 承载）
---@param npc table
function ExplorationState:TalkNpc(npc)
    local node = npc.data and npc.data.node
    if not node then
        return
    end
    print("[EXPLORATION] NPC 对话: " .. tostring(npc.id) .. " → " .. tostring(node))
    self:BeginDialogue(node)
end

--- 触发出口：enabled_if 门控（未满足 = 锁提示，不离开）；满足则触发剧情节点
--- 或直接切场景标记。出口只锁「是否可离开」，几何/门控本体在 SceneData + 剧情数据。
---@param exit table 场景视图出口运行时项
function ExplorationState:TriggerExit(exit)
    local data = exit.data or {}
    local session = self.app:GetSession()
    -- enabled_if 门控（StoryRunner 声明式 condition；不执行任意 Lua）
    if data.enabled_if and session then
        local story = self.app:GetStory()
        if not story:EvalCondition(data.enabled_if, session) then
            local hint = exit.locked_hint or data.locked_hint or "现在还不能离开这里。"
            print("[EXPLORATION] 出口锁定: " .. tostring(exit.id) .. "（" .. hint .. "）")
            UI.Toast.Show(hint, { type = "info", duration = 1.8 })
            return
        end
    end
    print("[EXPLORATION] 触发出口: " .. tostring(exit.id))
    if data.node then
        -- 走既有剧情节点（推荐：set_scene / enter_state 由剧情数据承载）
        if data.spawn_id then
            local ingame = self.app:GetStates():GetState("IN_GAME")
            local scene = ingame and ingame:GetSceneView() or nil
            if scene then
                scene:SetNextSpawn(data.spawn_id)
            end
        end
        self:BeginDialogue(data.node)
    elseif data.to_scene then
        -- 无剧情节点：直接切场景标记 + 回目标场景待命
        session:SetFlagValue("current_scene", Registry.ResolveScene(data.to_scene))
        local ingame = self.app:GetStates():GetState("IN_GAME")
        local scene = ingame and ingame:GetSceneView() or nil
        if scene and data.spawn_id then
            scene:SetNextSpawn(data.spawn_id)
        end
        local idle = OfficialStory.ResolveIdleNode(session)
        if idle then
            self:BeginDialogue(idle)
        end
    end
end

--- 点击阴阳眼测试方块（仅命中实际显示的候选对象；隐藏对象不响应）
---@param safeX number
---@param safeY number
---@return boolean
function ExplorationState:TryInteractYinYangBlock(safeX, safeY)
    local ingame = self.app:GetStates():GetState("IN_GAME")
    local scene = ingame and ingame:GetSceneView() or nil
    if not scene then
        return false
    end
    -- 测试方块只在测试模式（current_scene=nil）响应
    if scene.currentScene_ ~= nil then
        return false
    end
    local yinyang = self.app:GetYinYang()
    local hit = scene:HitTestYinYangBlock(safeX, safeY, self.app:GetUI():GetSafeRect())
    if not hit then
        return false
    end
    if not yinyang:IsObjectVisible(hit) then
        return false
    end
    if scene:DistanceToBlock(hit) > GameSceneView.YY_INTERACT_RADIUS then
        return false
    end
    print("[EXPLORATION] 交互方块: " .. tostring(hit.data.id)
        .. "（mode=" .. tostring(hit.data.mode)
        .. ", yinyang=" .. tostring(yinyang:IsActive()) .. "）")
    UI.Toast.Show("交互：" .. tostring(hit.data.label), { type = "info", duration = 1.2 })
    return true
end

-- ---------------------------------------------------------------------------
-- 探索对话（DialogueView + StoryRunner）
-- ----------------------------------------------------------------------------

---@param nodeId string
---@return boolean 是否成功开始
function ExplorationState:BeginDialogue(nodeId)
    self.awaitingSystemMessage_ = false
    local app = self.app
    local story = app:GetStory()
    local ok, err = xpcall(function()
        return story:Begin(nodeId)
    end, debug.traceback)
    if not ok then
        print("[EXPLORATION][ERROR] 对话开始失败: " .. tostring(err))
        return false
    end
    self.storyActive_ = true
    self.awaitingChoice_ = false
    self.dialogue_:SetVisible(true)
    self:ApplyDialogueEvent(story:GetEvent())
    print("[EXPLORATION] 探索对话开始 node=" .. nodeId)
    return true
end

function ExplorationState:OnDialogueClick()
    if not self.storyActive_ or self.awaitingChoice_ then
        return
    end
    local app = self.app
    local story = app:GetStory()
    if story:IsFinished() then
        self:EndDialogue()
        return
    end
    if self.dialogue_:IsTyping() then
        self.dialogue_:CompleteText()
        return
    end
    if self.dialogue_:AdvancePage() then
        return
    end
    if self.awaitingSystemMessage_ then
        self.awaitingSystemMessage_ = false
        self:ApplyDialogueEvent(story:ConfirmOverlay())
    else
        self:ApplyDialogueEvent(story:Advance())
    end
end

---@param index number
function ExplorationState:OnChoiceSelected(index)
    if not self.storyActive_ or not self.awaitingChoice_ then
        return
    end
    local story = self.app:GetStory()
    self:ApplyDialogueEvent(story:SelectChoice(index))
end

--- 处理剧情事件（line / choices / 状态切换 / 结束）
---@param event table|nil
function ExplorationState:ApplyDialogueEvent(event)
    if not event then
        return
    end
    local story = self.app:GetStory()
    if event.checkpointed then
        UI.Toast.Show("已自动保存", { duration = 1.5, variant = "success" })
    end
    if event.type == "line" then
        self.awaitingChoice_ = false
        self.dialogue_:ShowLine(story:GetCurrentLine())
    elseif event.type == "system_message" then
        -- 探索也会播放开场教程。Runner 正等待 ConfirmOverlay，不能用 Advance。
        -- 复用可分页对话框，读完最后一页后再确认，避免教程不可见导致永久等待。
        self.awaitingChoice_ = false
        self.awaitingSystemMessage_ = true
        self.dialogue_:ShowLine({ type = "system", speaker = "系统提示", text = event.text or "" })
    elseif event.type == "choices" then
        self.awaitingChoice_ = self.dialogue_:ShowChoices(story:GetChoices())
        -- EXPLORATION 待命选项是「穿透」选择器（modal=false）：与自由探索同屏，
        -- 不阻断摇杆/移动（可边探索边对话）。模态选择器才阻断输入。
        if self.awaitingChoice_ then
            local sel = self.dialogue_:GetSelector()
            if sel and sel:IsModal() then
                HudView.Get():SetInputBlocked(true)
            end
        end
    elseif event.type == "startInvestigation" then
        print("[EXPLORATION] 对话请求进入调查状态")
        self.app:GetStates():ReplaceState("INVESTIGATION")
    elseif event.type == "enterState" then
        print("[EXPLORATION] 对话请求切换状态 → " .. tostring(event.state))
        self.app:GetStates():ReplaceState(event.state,
            event.node and { node = event.node, source = "EXPLORATION" } or nil)
    elseif event.type == "finished" then
        local idleNode = OfficialStory.ResolveIdleNode(self.app:GetSession())
        if idleNode and story:GetCurrentNodeId() ~= idleNode then
            self:BeginDialogue(idleNode)
            return
        end
        self:EndDialogue()
    end
    -- 选择结算后（非 choices 事件）恢复摇杆
    if event.type ~= "choices" then
        HudView.Get():SetInputBlocked(false)
    end
end

--- 对话结束：收起对话盒，留在探索场景
function ExplorationState:EndDialogue()
    self.awaitingSystemMessage_ = false
    self.storyActive_ = false
    self.awaitingChoice_ = false
    if self.dialogue_ then
        self.dialogue_:SetVisible(false)
        self.dialogue_:HideChoices()
    end
    HudView.Get():SetInputBlocked(false)
    print("[EXPLORATION] 探索对话结束（留在探索场景）")
end

-- ---------------------------------------------------------------------------
-- 状态操作
-- ---------------------------------------------------------------------------

function ExplorationState:OpenPause()
    self.app:GetStates():PushState("PAUSE")
end

-- ---------------------------------------------------------------------------
-- 开发调试（仅供测试：F1/F2/F3 快捷键 + 受控调试函数）
-- ----------------------------------------------------------------------------

---@param value number
function ExplorationState:DebugSetHp(value)
    local session = self.app:GetSession()
    if not session then
        return
    end
    session:SetHp(value)
    print("[EXPLORATION][DEBUG] HP → " .. tostring(session.hp))
    UI.Toast.Show("调试：HP → " .. tostring(session.hp), { type = "info", duration = 1.2 })
end

---@param value number
function ExplorationState:DebugSetSp(value)
    local session = self.app:GetSession()
    if not session then
        return
    end
    session:SetSp(value)
    print("[EXPLORATION][DEBUG] SP → " .. tostring(session.sp))
    UI.Toast.Show("调试：SP → " .. tostring(session.sp), { type = "info", duration = 1.2 })
end

function ExplorationState:DebugRestoreResources()
    local session = self.app:GetSession()
    if not session then
        return
    end
    session:SetHp(session.maxHp)
    session:SetSp(session.maxSp)
    print("[EXPLORATION][DEBUG] HP/SP 恢复 → " .. tostring(session.hp) .. "/" .. tostring(session.sp))
    UI.Toast.Show("调试：HP/SP 已恢复", { type = "success", duration = 1.2 })
end

return ExplorationState
