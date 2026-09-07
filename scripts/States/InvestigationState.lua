-- ============================================================================
-- INVESTIGATION 状态：静态调查流程测试
-- 职责：展示占位背景与调查目标，选择目标后驱动首次/重复调查剧情，
--       必要调查完成后自动进入结束剧情。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")
local InvData = require("Data/TestInvestigationData")

local InvestigationState = BaseState.New()
InvestigationState.stateId = "INVESTIGATION"

function InvestigationState:OnEnter(params)
    local app = self.app
    local session = app:GetSession()
    if not session then
        app:GetStates():ReplaceState("MAIN_MENU")
        return
    end

    local inv = app:GetInvestigation()
    -- 必要调查完成后自动进入结束剧情（只触发一次；仅旧格式主流程使用，
    -- 数据驱动剧情树的外层恢复走下方「继续剧情」按钮，不依赖此路径）
    if inv:IsFlowComplete() and not session:GetFlag(InvData.FLOW_DONE_FLAG)
        and not session.storyOuterReturnPending then
        print("[Investigation] 必要调查完成，播放结束剧情")
        app:GetStates():ReplaceState("STORY", { node = InvData.COMPLETION_NODE })
        return
    end

    -- ---- 构建 UI 层 ----
    self.targetsPanel_ = UI.Panel {
        flexDirection = "column",
        gap = 10,
        alignItems = "center",
    }
    self.statusLabel_ = UI.Label {
        text = "",
        fontSize = 13,
        fontColor = { 190, 195, 210, 255 },
    }
    local layer = UI.Panel {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        children = {
            app:GetUI():CreateBackground({ 43, 48, 64, 255 }),
            UI.Label {
                text = "调查模式（占位）",
                fontSize = 22,
                fontWeight = "bold",
                fontColor = { 255, 255, 255, 255 },
                position = "absolute",
                top = 14,
                left = 20,
            },
            -- 暂停按钮由 IN_GAME 常驻 HUD 提供（与所有玩法子状态共存）
            UI.Panel {
                position = "absolute",
                left = 0,
                right = 0,
                top = 120,
                bottom = 40,
                flexDirection = "column",
                alignItems = "center",
                gap = 12,
                children = {
                    self.targetsPanel_,
                    self.statusLabel_,
                },
            },
        },
    }
    self:MountLayer(layer)
    self:Refresh()
    print("[State] INVESTIGATION 进入")
end

function InvestigationState:OnResume()
    self:SetLayerVisible(true)
    self:Refresh()
end

function InvestigationState:OnExit()
    self:UnmountLayer()
end

function InvestigationState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self:OpenPause()
        return true
    end
    return false
end

function InvestigationState:OpenPause()
    self.app:GetStates():PushState("PAUSE")
end

-- ---------------------------------------------------------------------------
-- 调查流程
-- ---------------------------------------------------------------------------

function InvestigationState:Refresh()
    local inv = self.app:GetInvestigation()
    local session = self.app:GetSession()
    self.targetsPanel_:ClearChildren()
    for _, target in ipairs(inv:GetTargets()) do
        local investigated = session:IsTargetInvestigated(target.id)
        local label = investigated and (target.displayName .. "  ✓ 已调查") or target.displayName
        self.targetsPanel_:AddChild(UI.Button {
            text = label,
            width = 320,
            variant = investigated and "secondary" or "primary",
            onClick = function()
                self:OnTargetClick(target.id)
            end,
        })
    end

    -- 数据驱动剧情树：外层剧情等待恢复 → 必要目标调查完成后出现「继续剧情」按钮
    if session.storyOuterReturnPending then
        local canResume = inv:AreRequiredInvestigated()
        self.targetsPanel_:AddChild(UI.Button {
            text = canResume and "继续剧情 →" or "继续剧情（先完成必要调查）",
            width = 320,
            variant = canResume and "primary" or "secondary",
            disabled = not canResume,
            onClick = function()
                if canResume then
                    self:ResumeOuterStory()
                end
            end,
        })
        self.statusLabel_:SetText(canResume and "必要调查已完成，可以继续剧情。" or "调查所有必要目标后继续剧情。")
        return
    end

    local done = inv:IsFlowComplete()
    self.statusLabel_:SetText(done and "必要调查已完成，将进入结束剧情。" or "调查所有必要目标以推进剧情。")
end

--- 恢复外层剧情（数据驱动剧情树：enter_state 暂停点之后继续）
function InvestigationState:ResumeOuterStory()
    print("[Investigation] 继续外层剧情")
    self.app:GetStates():ReplaceState("STORY", { resumeOuter = true })
end

function InvestigationState:OnTargetClick(targetId)
    local inv = self.app:GetInvestigation()
    local nodeId = inv:Investigate(targetId)
    if not nodeId then
        print("[Investigation] 调查目标无效: " .. tostring(targetId))
        return
    end
    print("[Investigation] " .. targetId .. " → 播放剧情节点 " .. nodeId)
    self.app:GetStates():ReplaceState("STORY", { node = nodeId })
end

return InvestigationState
