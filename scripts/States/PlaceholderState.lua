-- ============================================================================
-- PLACEHOLDER 状态：通用占位面板（覆盖层）
-- 职责：为「设置 / 背包 / 线索推理 / 世界观」等尚未实现的功能提供统一占位，
--       展示「XX功能尚未实现」并提供返回按钮。
-- 作为覆盖层压入：打开时下层状态（EXPLORATION / PAUSE）自动暂停并阻断输入；
--       关闭时 PopState 返回来源状态，不写死返回路径。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

local PlaceholderState = BaseState.New()
PlaceholderState.stateId = "PLACEHOLDER"
PlaceholderState.isOverlay = true

---@param params table|nil { title: string, message: string }
function PlaceholderState:OnEnter(params)
    params = params or {}
    local title = params.title or "功能占位"
    local message = params.message or "该功能尚未实现"

    local app = self.app
    local ui = app:GetUI()
    local overlay, card = ui:CreateOverlayCard(title, 440)
    card:AddChild(UI.Label {
        text = message,
        fontSize = 16,
        fontColor = { 210, 214, 225, 255 },
        textAlign = "center",
    })
    card:AddChild(UI.Button {
        text = "返回",
        variant = "primary",
        width = 240,
        onClick = function()
            app:GetStates():PopState()
        end,
    })
    self:MountLayer(overlay)
    print("[State] PLACEHOLDER 进入 title=" .. title)
end

function PlaceholderState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self.app:GetStates():PopState()
        return true
    end
    return false
end

return PlaceholderState
