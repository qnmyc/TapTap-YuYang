-- ============================================================================
-- SAVE_LOAD 状态：存读档界面（状态栈覆盖层）
-- 进入时接收 mode = "SAVE" | "LOAD"。
-- 关闭后返回来源状态（可能来自 PAUSE，也可能来自主菜单）。
-- 读取成功后由 GameApp:LoadGame → ResetTo 恢复到存档中的游戏状态。
-- ============================================================================

local BaseState = require("States/BaseState")
local SaveLoadView = require("UI/SaveLoadView")

local SaveLoadState = BaseState.New()
SaveLoadState.stateId = "SAVE_LOAD"
SaveLoadState.isOverlay = true

function SaveLoadState:OnEnter(params)
    params = params or {}
    ---@type table
    self.view_ = SaveLoadView.New(self, params)
    self:MountLayer(self.view_:Build())
    print("[State] SAVE_LOAD 进入 mode=" .. tostring(self.view_.mode))
end

function SaveLoadState:OnExit()
    if self.view_ then
        self.view_:Destroy()
        self.view_ = nil
    end
    self:UnmountLayer()
end

function SaveLoadState:OnUpdate(dt)
    if self.view_ then
        self.view_:Update(dt)
    end
end

function SaveLoadState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        if self.view_ and self.view_:IsSlotConfirmVisible() then
            self.view_:HideSlotConfirm()
            return true
        end
        if self.view_ and self.view_:IsExitConfirmVisible() then
            self.view_:HideExitConfirm()
            return true
        end
        if self.view_ and self.view_.dialogLayer_ and self.view_.dialogLayer_:IsVisible() then
            self.view_:CloseDialog()
            return true
        end
        self.view_:ShowExitConfirm()
        return true
    end
    return false
end

return SaveLoadState
