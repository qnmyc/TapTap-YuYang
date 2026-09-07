-- ============================================================================
-- REASONING：功能菜单中的线索簿覆盖层。
-- 左页为普通线索，右页为溯魂记忆；关闭后 Pop 回原探索状态。
-- ============================================================================

local BaseState = require("States/BaseState")
local ClueNotebookModel = require("Core/ClueNotebookModel")
local ReasoningNotebookView = require("UI/ReasoningNotebookView")

---@type any
local ReasoningState = BaseState.New()
ReasoningState.stateId = "REASONING"
ReasoningState.isOverlay = true

function ReasoningState:OnEnter(params)
    self.model_ = ClueNotebookModel.New(self.app:GetSession())
    self.view_ = ReasoningNotebookView.New(self, self.model_)
    self:MountLayer(self.view_:Build())
    print("[State] REASONING 进入（线索簿覆盖层）")
end

function ReasoningState:OnExit()
    if self.view_ then self.view_:Destroy(); self.view_ = nil end
    self.model_ = nil
    self:UnmountLayer()
end

function ReasoningState:OnPause()
    self:SetLayerVisible(false)
    if self.view_ then self.view_:SetInputEnabled(false) end
end

function ReasoningState:OnResume()
    self:SetLayerVisible(true)
    if self.view_ then self.view_:SetInputEnabled(true) end
end

function ReasoningState:OnUpdate(dt)
    if self.view_ then self.view_:Update(dt) end
end

function ReasoningState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        if self.view_ and self.view_:IsDetailOpen() then
            self.view_:CloseDetail()
            return true
        end
        self.app:GetStates():PopState()
        return true
    end
    return false
end

return ReasoningState
