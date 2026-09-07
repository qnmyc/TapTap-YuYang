-- ============================================================================
-- INVENTORY 状态：背包覆盖界面（IN_GAME 上方的覆盖层）
-- 进入：EXPLORATION HUD「背包」入口（保留原入口，替换原 PLACEHOLDER 占位）。
-- 关闭：PopState 返回来源状态（不写死返回路径），不新增顶层 GameState。
-- 打开时下层状态（EXPLORATION）自动 OnPause → 移动输入阻断；
-- 关闭后 OnResume → 恢复探索输入。
-- ============================================================================

local BaseState = require("States/BaseState")
local InventoryView = require("UI/InventoryView")

local InventoryState = BaseState.New()
InventoryState.stateId = "INVENTORY"
InventoryState.isOverlay = true

function InventoryState:OnEnter(params)
    local model = self.app:GetInventory()
    ---@type InventoryView
    self.view_ = InventoryView.New(self, model)
    self:MountLayer(self.view_:Build())
    print("[State] INVENTORY 进入（占用 " .. model:GetUsedSlots()
        .. "/" .. model:GetCapacity() .. "）")
end

function InventoryState:OnExit()
    if self.view_ then
        self.view_:Destroy()
        self.view_ = nil
    end
    self:UnmountLayer()
end

function InventoryState:OnPause()
    -- 其他覆盖层压入：隐藏界面并取消触摸捕获
    self:SetLayerVisible(false)
    if self.view_ then
        self.view_:SetInputEnabled(false)
    end
end

function InventoryState:OnResume()
    self:SetLayerVisible(true)
    if self.view_ then
        self.view_:SetInputEnabled(true)
    end
end

---@param dt number
function InventoryState:OnUpdate(dt)
    if self.view_ then
        self.view_:Update(dt)
    end
end

function InventoryState:OnKeyDown(key)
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

return InventoryState
