-- ============================================================================
-- STORY 状态：剧情播放（全屏剧情）
-- 职责：展示背景 / 对话 / 选择 / 覆盖层（文档/系统模态框），驱动
--       StoryRunner 前进，处理剧情事件（进入状态、检查点、结束等）。
-- UI 只负责显示和转发输入，不包含剧情数据与逻辑。
--
-- 输入规则：
--   第一次点击：当前句仍在逐字显示 → 立即显示完整句子（不推进）；
--   第二次点击：进入下一条指令（带冷却，防止快速连点跳过多句）。
--   选择/文档/模态框打开时，普通继续输入暂停。
--   历史界面打开时剧情暂停（StoryRunner:Pause）。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")
local DialogueView = require("UI/DialogueView")
local SafehouseView = require("UI/SafehouseView")
local NightmareCinematicView = require("UI/NightmareCinematicView")
local InputDebug = require("Core/InputDebug")
local HudLayout = require("UI/HudLayout")

---@type any
local StoryState = BaseState.New()
StoryState.stateId = "STORY"

-- 推进冷却（帧数）：防止快速连点/合成事件在同帧内连续跳过多句。
-- 用帧数而非时间：headless 环境 dt 可能为 0，时间冷却会永久阻塞。
local ADVANCE_COOLDOWN_FRAMES = 2

local NIGHTMARE_LINE_1 = "赵叶被两双手死死扣住脸"
local NIGHTMARE_LINE_2 = "积善之家"
local NIGHTMARE_LINE_3 = "一只手掌缓缓握成拳头"
local NIGHTMARE_DISPLAY_1 = "赵叶被两双手死扣住脸，黄符缠住嘴巴，四周画满扭曲诡异的符号。"

local CORRIDOR_CG_IMAGE_CHANGE = "image/Assets/Story/ch01_corridor_door_change.png"
local CORRIDOR_CG_IMAGE_FACE = "image/Assets/Story/ch01_corridor_door_cg.png"
local CORRIDOR_CG_DELAY = 1.6
local CORRIDOR_LINE_1 = "血肉炸开后，灯突然又亮了"
local CORRIDOR_LINE_2 = "不是邻居大爷"
local CORRIDOR_LINE_3 = "总之，先离开这儿再说"
local CORRIDOR_LINE_4 = "他关闭阴阳眼"
local CORRIDOR_DISPLAY_CHANGE = "血肉炸开后，灯突然又亮了。隔壁大爷的家门不知何时开了一条缝。"
    .. "原本倒贴的「福」字已经看不清了，歪歪扭扭还在继续蠕动，最后变成了一个「死」字。"
local CORRIDOR_DISPLAY_FACE = "门缝里，半张脸贴了上来，又像液体一样顺流消失。"
    .. "屏幕突然扭曲，画面四角出现暗角。一个尖锐的杂音从耳机里划过。"

---@return boolean
local function IsHeadlessRun()
    local ok, args = pcall(GetArguments)
    if not ok or type(args) ~= "table" then return false end
    for _, arg in ipairs(args) do
        if arg == "-tool_mode" or arg == "-autotest" or arg == "-validate"
            or arg == "-graphicsheadless" or arg == "-graphicssurfaceless" then
            return true
        end
    end
    return false
end

local HEADLESS = IsHeadlessRun()

---@param line table|nil
---@return integer|nil
local function NightmareStageOf(line)
    local text = line and line.text or ""
    if text:find(NIGHTMARE_LINE_1, 1, true) then return 1 end
    if text:find(NIGHTMARE_LINE_2, 1, true) then return 2 end
    if text:find(NIGHTMARE_LINE_3, 1, true) then return 3 end
    return nil
end

---@param line table|nil
---@return integer|nil
local function CorridorCgStageOf(line)
    local text = line and line.text or ""
    if text:find(CORRIDOR_LINE_1, 1, true) then return 1 end
    if text:find(CORRIDOR_LINE_2, 1, true) then return 2 end
    if text:find(CORRIDOR_LINE_3, 1, true) then return 3 end
    if text:find(CORRIDOR_LINE_4, 1, true) then return 4 end
    return nil
end

function StoryState:OnEnter(params)
    local ok, err = xpcall(function()
        self:EnterStory(params)
    end, debug.traceback)
    if not ok then
        print("[STORY][ERROR] 进入剧情失败: " .. tostring(err))
        error(err, 0)
    end
end

--- 实际进入剧情（OnEnter 的 xpcall 保护体，出错时打印完整堆栈）
---@param params table|nil { node?, resumeOuter? }
function StoryState:EnterStory(params)
    local app = self.app
    local story = app:GetStory()
    local session = app:GetSession()

    -- 没有游戏进度时回到主菜单
    if not session then
        app:GetStates():ReplaceState("MAIN_MENU")
        return
    end

    self.awaitingChoice_ = false
    self.overlayActive_ = false
    self.historyOpen_ = false
    self.frame_ = 0
    self.lastAdvanceFrame_ = nil
    self.exited_ = false -- 状态复用：OnEnter 清除退出标记
    self.nightmareActive_ = false
    self.nightmareStage_ = 0
    self.nightmareView_ = nil
    self.nightmareLayer_ = nil
    self.corridorCgActive_ = false
    self.corridorCgPending_ = false
    self.corridorCgDelay_ = 0
    self.corridorCgStage_ = 0
    self.corridorCgBeat_ = 0
    self.corridorCgPendingLine_ = nil

    -- ---- 构建 UI 层（背景 + DialogueView + 覆盖层容器） ----
    self.backgroundPanel_ = UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        -- IN_GAME 已提供纸本 HUD 与右上场景框；剧情层保持透明，只负责接收推进。
        backgroundColor = { 0, 0, 0, 0 },
        pointerEvents = "auto",
        onClick = function()
            self:OnDialogueClick()
        end,
    }
    ---@type any
    local dialogue = DialogueView.New()
    self.dialogue_ = dialogue
    local dialogueBox = self.dialogue_:Build()
    self.dialogue_.onClick = function()
        self:OnDialogueClick()
    end
    self.dialogue_.onChoice = function(index)
        self:OnChoiceSelected(index)
    end
    self.safehouse_ = SafehouseView.New(self, session)
    self.safehouse_.onChoice = function(index)
        self:OnChoiceSelected(index)
    end
    local safehouseRoot = self.safehouse_:Build()
    -- 剧情分支选择器根（中轴滑动，铺满安全画面，渲染在最上）
    local selectorRoot = self.dialogue_:GetSelectorRoot()

    -- 覆盖层容器（文档/模态框/历史 挂载于此）
    self.overlayContainer_ = UI.Panel {
        id = "storyOverlayContainer",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "box-none",
    }

    -- 楼道异象 CG 只覆盖右上探索场景画布；普通 HUD 与对话框继续显示在其上。
    local corridorCgStyle = HudLayout.RectStyle(HudLayout.SCENE_VIEW)
    corridorCgStyle.id = "ch01CorridorDoorCG"
    corridorCgStyle.position = "absolute"
    corridorCgStyle.backgroundImage = CORRIDOR_CG_IMAGE_CHANGE
    corridorCgStyle.backgroundFit = "fill"
    corridorCgStyle.pointerEvents = "none"
    corridorCgStyle.visible = false
    self.corridorCgPanel_ = UI.Panel(corridorCgStyle)

    local children = {
        self.backgroundPanel_,
        self.corridorCgPanel_,
        dialogueBox,
        safehouseRoot,
        self.overlayContainer_,
    }
    if selectorRoot then
        children[#children + 1] = selectorRoot
    end
    local layer = UI.Panel {
        id = "storyLayer",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        children = children,
    }
    self:MountLayer(layer)

    -- ---- 开始 / 恢复剧情 ----
    if params and params.resumeOuter then
        -- 调查等状态完成后恢复外层剧情
        local event, err = story:ResumeOuterStory()
        if not event then
            print("[StoryState] 外层剧情恢复失败: " .. tostring(err))
            app:GetStates():ReplaceState("MAIN_MENU")
            return
        end
        self:ApplyEvent(event)
        print("[STORY] 外层剧情恢复")
        return
    end

    local nodeId = (params and params.node) or session.currentStoryNode or story:GetStartNode()

    -- 读档恢复判定：runner 未激活且存档中有该节点的指令进度 → 恢复播放
    if not story:IsActive() and session.currentCommandIndex ~= nil
        and session.currentStoryNode == nodeId then
        local event, err = story:ResumeFromSession()
        if event then
            self:ApplyEvent(event)
            print("[STORY] 读档恢复剧情 node=" .. nodeId)
            return
        end
        print("[StoryState] 恢复失败，重新开始: " .. tostring(err))
    end

    local ok2, err2 = story:Begin(nodeId, { source = params and params.source })
    if not ok2 then
        print("[StoryState] 剧情开始失败: " .. tostring(err2))
        app:GetStates():ReplaceState("MAIN_MENU")
        return
    end
    self:ApplyEvent(story:GetEvent())
    print("[State] STORY 进入 node=" .. nodeId)
end

function StoryState:OnExit()
    self:StopCorridorCg()
    self:StopNightmareCinematic()
    self:RemoveOverlayWidget()
    self.awaitingChoice_ = false
    self.overlayActive_ = false
    self.historyOpen_ = false
    -- 释放选择器输入监听（UI.Input 全局；不释放会悬挂累积）
    if self.dialogue_ and self.dialogue_.DestroySelector then
        self.dialogue_:DestroySelector()
    end
    if self.safehouse_ then
        self.safehouse_:Destroy()
        self.safehouse_ = nil
    end
    self.dialogue_ = nil
    -- 🔴 auto_reload（死亡回退）会在指令执行中途替换状态层：旧 STORY 实例的
    -- 宿主循环还可能把后续事件派发到已退出的实例。置位后所有输入/事件入口短路。
    self.exited_ = true
    self:UnmountLayer()
end

function StoryState:OnPause()
    self:SetLayerVisible(false)
    -- 覆盖层（PAUSE/SAVE_LOAD/…）压入：禁用剧情选择器全局监听，避免其拦截覆盖层点击
    if self.dialogue_ and self.dialogue_.SetSelectorEnabled then
        self.dialogue_:SetSelectorEnabled(false)
    end
    if self.safehouse_ then self.safehouse_:SetInputEnabled(false) end
end

function StoryState:OnResume()
    self:SetLayerVisible(true)
    -- 覆盖层关闭：恢复选择器输入（仅在仍处于等待选择态时才真正生效）
    if self.dialogue_ and self.dialogue_.SetSelectorEnabled then
        self.dialogue_:SetSelectorEnabled(true)
    end
    if self.safehouse_ then self.safehouse_:SetInputEnabled(true) end
end

---@param dt number
function StoryState:OnUpdate(dt)
    self.frame_ = (self.frame_ or 0) + 1
    if self.nightmareActive_ and self.nightmareView_ then
        self.nightmareView_:Update(dt)
        return
    end
    if self.corridorCgPending_ then
        self.corridorCgDelay_ = self.corridorCgDelay_ - math.max(0, dt or 0)
        if self.corridorCgDelay_ <= 0 then self:StartPendingCorridorCg() end
        return
    end
    if self.dialogue_ then
        self.dialogue_:Update(dt)
        self.dialogue_:UpdateSelector(dt)
    end
end

function StoryState:OnKeyDown(key)
    if self.nightmareActive_ then
        if self.nightmareView_ then self.nightmareView_:SkipCurrentPhase() end
        return true
    end
    if self.corridorCgPending_ then
        self:StartPendingCorridorCg()
        return true
    end
    if key == KEY_ESCAPE then
        self:OpenPause()
        return true
    end
    if key == KEY_H then
        self:ToggleHistory()
        return true
    end
    -- 等待选择：方向键滑动中心项，空格/回车确认中心项（与中轴滑动组件一致）
    if self.awaitingChoice_ then
        if self.safehouse_ and self.safehouse_:IsVisible() then
            if key == KEY_UP or key == KEY_W then
                self.safehouse_:MoveSelection(-1)
                return true
            elseif key == KEY_DOWN or key == KEY_S then
                self.safehouse_:MoveSelection(1)
                return true
            elseif key == KEY_SPACE or key == KEY_RETURN then
                self.safehouse_:ConfirmSelection()
                return true
            end
        end
        local sel = self.dialogue_ and self.dialogue_:GetSelector()
        if sel then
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
    end
    if key == KEY_SPACE or key == KEY_RETURN then
        if self.historyOpen_ then
            self:CloseHistory()
            return true
        end
        if self.overlayActive_ then
            self:ConfirmCurrentOverlay()
            return true
        end
        self:OnDialogueClick()
        return true
    end
    return false
end

--- 触摸/鼠标点击推进剧情（StateStack 全局转发）
---@param x number
---@param y number
---@param safeX number
---@param safeY number
---@return boolean
function StoryState:OnPointerDown(x, y, safeX, safeY)
    if self.nightmareActive_ then
        if self.nightmareView_ then self.nightmareView_:SkipCurrentPhase() end
        return true
    end
    if self.corridorCgPending_ then
        self:StartPendingCorridorCg()
        return true
    end
    -- 历史界面打开时：点击关闭
    if self.historyOpen_ then
        self:CloseHistory()
        return true
    end
    -- 覆盖层（文档/模态框）打开时：手动命中确认按钮/遮罩
    if self.overlayActive_ then
        return BaseState.OnPointerDown(self, x, y, safeX, safeY)
    end
    -- 等待选择：中轴滑动选择器（CenterSnapSelector）走自身 UI.Input 全局监听
    --（priority=30 + StopPropagation，正常点击不会转发到这里）。若点击落在黑边
    -- 或被拒绝（选择器未捕获），本状态消费该事件避免误推进对话，不在此手动命中。
    if self.awaitingChoice_ then
        -- 安全屋使用普通按钮而非中轴选择器，沿用 BaseState 的挂载层手动命中兜底。
        if self.safehouse_ and self.safehouse_:IsVisible() then
            return BaseState.OnPointerDown(self, x, y, safeX, safeY)
        end
        if InputDebug.IsEnabled() then
            InputDebug.Log("STORY 等待选择，选择器独占手势（消费点击）")
        end
        return true
    end
    -- 右上角 HUD 暂停按钮区域由 HUD 处理，不推进剧情
    local safe = self.app:GetUI():GetSafeRect()
    if safeX >= safe.w - 140 and safeY <= 60 then
        return false
    end
    self:OnDialogueClick()
    return true
end

function StoryState:OpenPause()
    self.app:GetStates():PushState("PAUSE")
end

-- ---------------------------------------------------------------------------
-- 剧情驱动
-- ---------------------------------------------------------------------------

--- 处理 StoryRunner 返回的事件
---@param event table|nil
function StoryState:ApplyEvent(event)
    if not event or self.exited_ then
        return
    end
    -- 片尾先拆掉玩法/HUD；同批自动保存和章节横幅不盖住黑屏。
    if event.type == "finished" and event.state == "TO_BE_CONTINUED" then
        self.app:GetStates():ResetTo("TO_BE_CONTINUED")
        return
    end
    -- 瞬时事件（toast / banner / checkpoint）
    if event.transients then
        for _, t in ipairs(event.transients) do
            if t.kind == "toast" then
                UI.Toast.Show(t.text or "", { duration = 2.0, variant = "info" })
            elseif t.kind == "banner" then
                UI.Toast.Show(t.text or "", { duration = 4.0, variant = "warning" })
            elseif t.kind == "checkpoint" then
                UI.Toast.Show("已自动保存", { duration = 1.5, variant = "success" })
            end
        end
    end

    if event.type == "line" then
        self:ShowLine(self.app:GetStory():GetCurrentLine())
    elseif event.type == "choices" then
        self:ShowChoices()
    elseif event.type == "system_message" then
        self:ShowModal(event.text or "")
    elseif event.type == "document" then
        self:ShowDocument(event.data)
    elseif event.type == "enterState" then
        print("[StoryState] 剧情请求切换状态 → " .. tostring(event.state))
        -- event.node 可选：进入目标状态后要播放的剧情节点
        --（探索→STORY 完整流程入口由 EXPLORATION 侧附带 source，此处防御性转发）
        local enterParams = event.params or (event.node and { node = event.node } or nil)
        self.app:GetStates():ReplaceState(event.state, enterParams)
    elseif event.type == "finished" then
        local target = event.state
        if target and target ~= "" then
            -- STORY 完整流程以 end source 回到 EXPLORATION 时，把剧情节点恢复为
            -- 探索待命节点：StoryRunner:LoadNode 会把 session.currentStoryNode 改写为
            -- 剧情树的结束节点（如 test_ending），导致回探索后重播结束句一句就收起
            -- （storyActive=false），玩家点对话框无响应、「结束游戏」选项彻底出不来。
            -- 这里重置为待命节点，使玩家随时可点对话框出选项。
            -- 正式流程按当前场景解析待命节点（OfficialStoryData.ResolveIdleNode），
            -- 未设置场景（测试流程）回退 exploration_idle，行为不变。
            if target == "EXPLORATION" then
                local session = self.app:GetSession()
                if session then
                    local OfficialStory = require("Data/OfficialStoryData")
                    session.currentStoryNode =
                        OfficialStory.ResolveIdleNode(session) or "exploration_idle"
                end
            end
            print("[StoryState] 剧情结束 → " .. tostring(target))
            self.app:GetStates():ReplaceState(target)
        else
            print("[StoryState] 剧情结束 → 主菜单")
            self.app:GetStates():ReplaceState("MAIN_MENU")
        end
    elseif event.type == "error" then
        print("[StoryState][ERROR] 剧情数据错误: " .. tostring(event.message))
        self.app:GetStates():ReplaceState("MAIN_MENU")
    end
end

---@param line table|nil
function StoryState:ShowLine(line)
    if not line then
        -- 🔴 事件与数据不一致时（如 auto_reload 恢复点为 choices）不得递归
        -- Advance——ShowLine(nil)→Advance→ApplyEvent→ShowLine(nil) 会栈溢出。
        print("[StoryState][WARN] ShowLine 收到 nil 行（事件与数据不一致），跳过")
        return
    end
    local nightmareStage = not HEADLESS and NightmareStageOf(line) or nil
    if nightmareStage then
        self:ShowNightmareStage(nightmareStage, line.text or "")
        return
    end
    local corridorStage = not HEADLESS and CorridorCgStageOf(line) or nil
    if corridorStage then
        if corridorStage == 1 and not self.corridorCgActive_ then
            self:QueueCorridorCg(line)
        else
            if not self.corridorCgActive_ then self:StartCorridorCg() end
            self:ShowCorridorCgLine(corridorStage, line)
        end
        return
    end
    self:RefreshBackground()
    if self.safehouse_ then self.safehouse_:Hide() end
    self.dialogue_:ShowLine(line)
    self.awaitingChoice_ = false
end

function StoryState:ShowChoices()
    local story = self.app:GetStory()
    local nodeId = story:GetCurrentNodeId()
    local choices = story:GetChoices() or {}
    if self.safehouse_ and SafehouseView.SupportsNode(nodeId) then
        self.dialogue_:HideChoices()
        self.safehouse_:Show(nodeId, choices)
        self.awaitingChoice_ = #choices > 0
    else
        if self.safehouse_ then self.safehouse_:Hide() end
        self.awaitingChoice_ = self.dialogue_:ShowChoices(choices)
    end
end

function StoryState:OnDialogueClick()
    if self.nightmareActive_ then
        if self.nightmareView_ then self.nightmareView_:SkipCurrentPhase() end
        return
    end
    if self.corridorCgPending_ then
        self:StartPendingCorridorCg()
        return
    end
    if self.overlayActive_ or self.historyOpen_ then
        return
    end
    if self.awaitingChoice_ then
        return
    end
    local story = self.app:GetStory()
    if story:IsFinished() then
        self.app:GetStates():ReplaceState("MAIN_MENU")
        return
    end
    if story:IsPaused() then
        return
    end
    -- 第一次点击：当前句仍在逐字显示 → 立即显示完整句子（不推进）
    if self.dialogue_:IsTyping() then
        self.dialogue_:CompleteText()
        return
    end
    if self.dialogue_:AdvancePage() then
        return
    end
    -- 合并在同一条数据里的门变化旁白，在这里拆成两个可点击推进的 CG 节拍。
    if self.corridorCgActive_ and self.corridorCgStage_ == 1
        and self.corridorCgBeat_ == 1 then
        self:ShowCorridorFaceBeat()
        return
    end
    -- 帧冷却：防止快速连点/同帧重复事件连续跳过多句
    local frame = self.frame_ or 0
    if self.lastAdvanceFrame_ and (frame - self.lastAdvanceFrame_) < ADVANCE_COOLDOWN_FRAMES then
        return
    end
    self.lastAdvanceFrame_ = frame
    if self.corridorCgActive_ and self.corridorCgStage_ == 4 then
        local yinyang = self.app.GetYinYang and self.app:GetYinYang() or nil
        if yinyang then yinyang:Disable("STORY") end
        self:StopCorridorCg()
    end
    local event = story:Advance()
    self:ApplyEvent(event)
end

-- ---------------------------------------------------------------------------
-- 第一章开场噩梦 CG
-- ---------------------------------------------------------------------------

---@param stage integer
---@param text string
function StoryState:ShowNightmareStage(stage, text)
    if not self.nightmareView_ then
        self.nightmareView_ = NightmareCinematicView.New({
            onStageComplete = function(completedStage)
                self:AdvanceNightmareStage(completedStage)
            end,
        })
        self.nightmareLayer_ = self.app:GetUI():MountLayer(
            self.nightmareView_:Build(), "overlay")
    end
    self.nightmareActive_ = true
    self.nightmareStage_ = stage
    self.awaitingChoice_ = false
    if self.dialogue_ then self.dialogue_:SetVisible(false) end
    self.nightmareView_:PlayStage(stage, stage == 1 and NIGHTMARE_DISPLAY_1 or text)
end

---@param completedStage integer
function StoryState:AdvanceNightmareStage(completedStage)
    if not self.nightmareActive_ or completedStage ~= self.nightmareStage_ then return end
    local story = self.app:GetStory()
    if completedStage == 3 then
        -- CG 结束直接进入场景1探索。后续醒来、短信与教程从 ch01_wake_01
        -- 起改由 EXPLORATION 的普通对话框继续播放，不丢失原剧情内容。
        local session = self.app:GetSession()
        if session then
            session:SetFlagValue("current_scene", "ch01_rental_room")
            session.currentStoryNode = "ch01_wake_01"
        end
        self:StopNightmareCinematic()
        self.app:GetStates():ReplaceState("EXPLORATION")
        return
    end
    self.lastAdvanceFrame_ = self.frame_ or 0
    self:ApplyEvent(story:Advance())
end

function StoryState:StopNightmareCinematic()
    self.nightmareActive_ = false
    self.nightmareStage_ = 0
    if self.nightmareLayer_ and self.app and self.app.GetUI then
        self.app:GetUI():UnmountLayer(self.nightmareLayer_)
    end
    self.nightmareLayer_ = nil
    self.nightmareView_ = nil
end

-- ---------------------------------------------------------------------------
-- 楼道门缝异象：场景2内嵌 CG（HUD / 对话框保持常规布局）
-- ---------------------------------------------------------------------------

---@param line table
function StoryState:QueueCorridorCg(line)
    self.corridorCgPending_ = true
    self.corridorCgDelay_ = CORRIDOR_CG_DELAY
    self.corridorCgPendingLine_ = line
    self.awaitingChoice_ = false
    if self.dialogue_ then self.dialogue_:SetVisible(false) end
end

function StoryState:StartPendingCorridorCg()
    if not self.corridorCgPending_ then return end
    local line = self.corridorCgPendingLine_
    self.corridorCgPending_ = false
    self.corridorCgPendingLine_ = nil
    self:StartCorridorCg()
    if line then self:ShowCorridorCgLine(1, line) end
end

function StoryState:StartCorridorCg()
    local session = self.app:GetSession()
    if session then
        -- 击杀提示结束后强制回到场景2，并使用场景2默认入口重置角色位置。
        session:SetFlagValue("current_scene", "ch01_apartment_corridor")
        local ingame = self.app:GetStates():GetState("IN_GAME")
        local sceneView = ingame and ingame:GetSceneView() or nil
        if sceneView then
            sceneView:SetNextSpawn("enter")
            sceneView:RefreshStoryItems(session)
        end
    end
    self.corridorCgActive_ = true
    if self.corridorCgPanel_ then
        self.corridorCgPanel_:SetBackgroundImage(CORRIDOR_CG_IMAGE_CHANGE)
        self.corridorCgPanel_:SetVisible(true)
    end
end

---@param stage integer
---@param line table
function StoryState:ShowCorridorCgLine(stage, line)
    self.corridorCgStage_ = stage
    self.corridorCgBeat_ = stage == 1 and 1 or 2
    if self.corridorCgPanel_ then
        self.corridorCgPanel_:SetBackgroundImage(
            stage == 1 and CORRIDOR_CG_IMAGE_CHANGE or CORRIDOR_CG_IMAGE_FACE)
    end
    if self.safehouse_ then self.safehouse_:Hide() end
    local displayLine = {
        type = line.type,
        speaker = line.speaker,
        text = stage == 1 and CORRIDOR_DISPLAY_CHANGE or line.text,
    }
    self.dialogue_:ShowLine(displayLine)
    self.awaitingChoice_ = false
end

function StoryState:ShowCorridorFaceBeat()
    self.corridorCgBeat_ = 2
    if self.corridorCgPanel_ then
        self.corridorCgPanel_:SetBackgroundImage(CORRIDOR_CG_IMAGE_FACE)
    end
    self.dialogue_:ShowLine({
        type = "narration",
        text = CORRIDOR_DISPLAY_FACE,
    })
end

function StoryState:StopCorridorCg()
    self.corridorCgActive_ = false
    self.corridorCgPending_ = false
    self.corridorCgDelay_ = 0
    self.corridorCgStage_ = 0
    self.corridorCgBeat_ = 0
    self.corridorCgPendingLine_ = nil
    if self.corridorCgPanel_ then self.corridorCgPanel_:SetVisible(false) end
end

function StoryState:OnChoiceSelected(index)
    if not self.awaitingChoice_ then
        return
    end
    local story = self.app:GetStory()
    -- 选择提交消耗推进冷却：手动命中路径在 PointerDown 结算选择，而 widget 路径
    -- 会在 PointerUp 对「背景面板」触发一次 onClick（选项区域位于对话盒矩形之外，
    -- findWidgetAt 命中背景面板）→ 同帧内会把刚跳转到的分支台词再推进一格。
    -- 这里复用既有 ADVANCE_COOLDOWN_FRAMES 机制拦截该同帧双击，保证选择后
    -- 分支台词完整显示；下一次独立点击正常推进。
    self.lastAdvanceFrame_ = self.frame_ or 0
    if self.safehouse_ then self.safehouse_:Hide() end
    self:ApplyEvent(story:SelectChoice(index))
end

-- ---------------------------------------------------------------------------
-- 覆盖层：文档 / 系统模态框 / 对话历史
-- ---------------------------------------------------------------------------

--- 确认当前覆盖层（文档/模态框）→ 继续剧情
function StoryState:ConfirmCurrentOverlay()
    if not self.overlayActive_ then
        return
    end
    self:HideOverlay()
    local story = self.app:GetStory()
    self:ApplyEvent(story:ConfirmOverlay())
end

function StoryState:HideOverlay()
    self.overlayActive_ = false
    self:RemoveOverlayWidget()
end

--- 仅销毁当前文档/系统提示，不推进剧情。
function StoryState:RemoveOverlayWidget()
    if self.overlayWidget_ then
        if self.overlayMountedAboveHud_ then
            self.app:GetUI():UnmountLayer(self.overlayWidget_)
        else
            self.overlayWidget_:Remove()
            self.overlayWidget_:Destroy()
        end
        self.overlayWidget_ = nil
    end
    self.overlayMountedAboveHud_ = false
end

--- 通用覆盖层构建（半透明遮罩 + 居中卡片 + 确认按钮）
---@param title string
---@param bodyText string
---@param confirmText string
---@return Widget
function StoryState:BuildOverlay(title, bodyText, confirmText)
    local selfRef = self
    local overlay = UI.Panel {
        id = "storyOverlay",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 0, 0, 0, 150 },
        justifyContent = "center",
        alignItems = "center",
        pointerEvents = "auto",
        onClick = function()
            selfRef:ConfirmCurrentOverlay()
        end,
        children = {
            UI.Panel {
                width = 460,
                padding = 20,
                backgroundColor = { 30, 33, 45, 250 },
                borderRadius = 12,
                flexDirection = "column",
                gap = 12,
                alignItems = "center",
                pointerEvents = "auto",
                onClick = function()
                    selfRef:ConfirmCurrentOverlay()
                end,
                children = {
                    UI.Label {
                        text = title,
                        fontSize = 18,
                        fontWeight = "bold",
                        fontColor = { 255, 220, 120, 255 },
                        pointerEvents = "none",
                    },
                    UI.Label {
                        text = bodyText,
                        fontSize = 15,
                        fontColor = { 230, 233, 240, 255 },
                        whiteSpace = "normal",
                        wordBreak = "break-word",
                        textAlign = "center",
                        pointerEvents = "none",
                    },
                    UI.Button {
                        text = confirmText,
                        variant = "primary",
                        onClick = function()
                            selfRef:ConfirmCurrentOverlay()
                        end,
                    },
                },
            },
        },
    }
    return overlay
end

--- 显示文档覆盖层（单页；数据结构预留 pages 多页扩展）
---@param data table { docId, title, body, pages? }
function StoryState:ShowDocument(data)
    if not data then
        self:ApplyEvent(self.app:GetStory():ConfirmOverlay())
        return
    end
    local title = "📄 " .. (data.title or "文档")
    self.overlayWidget_ = self:BuildOverlay(title, data.body or "", "关闭文档")
    self.overlayContainer_:AddChild(self.overlayWidget_)
    self.overlayMountedAboveHud_ = false
    self.overlayActive_ = true
end

--- 显示系统模态框（需要玩家确认）
---@param text string
function StoryState:ShowModal(text)
    self.overlayWidget_ = self:BuildOverlay("系统提示", text, "确认")
    -- 系统提示单独挂到 overlayContainer，渲染层级高于常驻 HUD。
    self.app:GetUI():MountLayer(self.overlayWidget_, "overlay")
    self.overlayMountedAboveHud_ = true
    self.overlayActive_ = true
end

-- ---------------------------------------------------------------------------
-- 对话历史
-- ---------------------------------------------------------------------------

function StoryState:ToggleHistory()
    if self.historyOpen_ then
        self:CloseHistory()
    else
        self:OpenHistory()
    end
end

function StoryState:OpenHistory()
    if self.historyOpen_ or self.overlayActive_ then
        return
    end
    local story = self.app:GetStory()
    story:Pause()
    self.historyOpen_ = true

    local session = self.app:GetSession()
    local history = session and session:GetDialogueHistory() or {}

    local entries = {}
    for i = #history, 1, -1 do
        local item = history[i]
        local prefix = ""
        if item.type == "say" or item.type == "dialogue" then
            prefix = (item.speaker or "???") .. "："
        elseif item.type == "thought" or item.type == "monologue" then
            prefix = (item.speaker or "???") .. "（内心）："
        else
            prefix = "【旁白】"
        end
        entries[#entries + 1] = UI.Label {
            text = prefix .. (item.text or ""),
            fontSize = 13,
            fontColor = { 220, 224, 235, 255 },
            whiteSpace = "normal",
            wordBreak = "break-word",
            pointerEvents = "none",
        }
    end

    local selfRef = self
    self.historyWidget_ = UI.Panel {
        id = "storyHistory",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 10, 12, 18, 240 },
        flexDirection = "column",
        padding = 24,
        pointerEvents = "auto",
        onClick = function()
            selfRef:CloseHistory()
        end,
        children = {
            UI.Label {
                text = "对话历史（点击任意处关闭）",
                fontSize = 16,
                fontWeight = "bold",
                fontColor = { 255, 220, 120, 255 },
                pointerEvents = "none",
            },
            UI.ScrollView {
                flexGrow = 1,
                flexBasis = 0,
                scrollY = true,
                marginTop = 12,
                pointerEvents = "box-none",
                children = {
                    UI.Panel {
                        flexDirection = "column",
                        gap = 8,
                        children = entries,
                    },
                },
            },
        },
    }
    self.overlayContainer_:AddChild(self.historyWidget_)
end

function StoryState:CloseHistory()
    if not self.historyOpen_ then
        return
    end
    self.historyOpen_ = false
    if self.historyWidget_ then
        self.historyWidget_:Remove()
        self.historyWidget_:Destroy()
        self.historyWidget_ = nil
    end
    local story = self.app:GetStory()
    story:Resume()
end

-- ---------------------------------------------------------------------------
-- 背景
-- ---------------------------------------------------------------------------

--- 剧情阶段保持 IN_GAME 提供的笔记本背景与右侧场景可见。
--- backgroundId 仍由 StoryRunner 保存，待正式场景资产接入后可用于换景；
--- 当前不能用全屏纯色把主界面结构遮掉。
function StoryState:RefreshBackground()
    if self.backgroundPanel_ then
        self.backgroundPanel_:SetStyle({ backgroundColor = { 0, 0, 0, 0 } })
    end
end

return StoryState
