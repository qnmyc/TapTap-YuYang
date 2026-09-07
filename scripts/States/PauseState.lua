-- ============================================================================
-- PAUSE 状态：覆盖在当前游戏状态之上的暂停菜单（状态栈覆盖层）
-- 关闭后返回来源状态（PopState），不写死返回主菜单。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

local PauseState = BaseState.New()
PauseState.stateId = "PAUSE"
PauseState.isOverlay = true

function PauseState:OnEnter(params)
    local app = self.app
    local ui = app:GetUI()
    local overlay, card = ui:CreateOverlayCard("暂停", 420)
    card:AddChild(UI.Button {
        text = "继续游戏",
        variant = "primary",
        width = 240,
        onClick = function()
            app:GetStates():PopState()
        end,
    })
    card:AddChild(UI.Button {
        text = "设置",
        width = 240,
        onClick = function()
            app:GetStates():PushState("PLACEHOLDER", { title = "设置", message = "设置功能尚未实现" })
        end,
    })
    card:AddChild(UI.Button {
        text = "保存游戏",
        width = 240,
        onClick = function()
            app:GetStates():PushState("SAVE_LOAD", { mode = "SAVE" })
        end,
    })
    card:AddChild(UI.Button {
        text = "读取游戏",
        width = 240,
        onClick = function()
            app:GetStates():PushState("SAVE_LOAD", { mode = "LOAD" })
        end,
    })
    card:AddChild(UI.Button {
        text = "退出到主菜单",
        width = 240,
        onClick = function()
            app:ExitToMainMenu()
        end,
    })
    self:MountLayer(overlay)
    print("[State] PAUSE 进入")
end

function PauseState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self.app:GetStates():PopState()
        return true
    end
    return false
end

return PauseState
