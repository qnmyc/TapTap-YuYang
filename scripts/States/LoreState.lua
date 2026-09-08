-- ============================================================================
-- LORE：功能菜单中的世界观双页覆盖层。
-- 关闭后返回原探索状态，不改写 GameSession.currentState。
-- ============================================================================

local BaseState = require("States/BaseState")
local LoreBookModel = require("Core/LoreBookModel")
local LoreBookView = require("UI/LoreBookView")

---@type any
local LoreState = BaseState.New()
LoreState.stateId = "LORE"
LoreState.isOverlay = true

function LoreState:OnEnter(params)
    self.model_ = LoreBookModel.New(self.app:GetSession())
    self.view_ = LoreBookView.New(self, self.model_)
    self:MountLayer(self.view_:Build())
    print("[State] LORE 进入（世界观双页覆盖层）")
end

function LoreState:OnExit()
    if self.view_ then self.view_:Destroy(); self.view_ = nil end
    self.model_ = nil
    self:UnmountLayer()
end

function LoreState:OnPause()
    self:SetLayerVisible(false)
    if self.view_ then self.view_:SetInputEnabled(false) end
end

function LoreState:OnResume()
    self:SetLayerVisible(true)
    if self.view_ then self.view_:SetInputEnabled(true) end
end

---@param dt number
function LoreState:OnUpdate(dt)
    if self.view_ then self.view_:Update(dt) end
end

function LoreState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self.app:GetStates():PopState()
        return true
    elseif key == KEY_LEFT then
        if self.view_ then self.view_:Previous() end
        return true
    elseif key == KEY_RIGHT then
        if self.view_ then self.view_:Next() end
        return true
    end
    return false
end

return LoreState
