-- ============================================================================
-- BOOT 状态：启动画面，短暂展示后进入主菜单
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

local BootState = BaseState.New()
BootState.stateId = "BOOT"

local BOOT_DURATION = 0.8

function BootState:OnEnter(params)
    self.timer_ = 0
    self.ready_ = false

    local ui = self.app:GetUI()
    local layer = UI.Panel {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        children = {
            ui:CreateBackground({ 20, 22, 30, 255 }),
            UI.Panel {
                width = "100%",
                height = "100%",
                justifyContent = "center",
                alignItems = "center",
                pointerEvents = "box-none",
                children = {
                    UI.Label {
                        text = "游戏启动中……",
                        fontSize = 18,
                        fontColor = { 220, 222, 232, 255 },
                    },
                },
            },
        },
    }
    self:MountLayer(layer)
    print("[State] BOOT 进入")
end

function BootState:OnUpdate(dt)
    if self.ready_ then
        return
    end
    self.timer_ = self.timer_ + dt
    if self.timer_ >= BOOT_DURATION then
        self.ready_ = true
        self.app:GetStates():ReplaceState("MAIN_MENU")
    end
end

return BootState
