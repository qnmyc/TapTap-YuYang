-- 基于 BootState 的全屏 UI 状态：第一章结束后停留，先黑屏，再淡入片尾文字。
local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

---@type any
local Ending = BaseState.New()
Ending.stateId = "TO_BE_CONTINUED"

function Ending:OnEnter(params)
    self.timer_ = 0
    UI.Toast.GetGlobal():SetVisible(false)
    self.title_ = UI.Label {
        text = "未完待续",
        fontFamily = "sans",
        fontSize = 32,
        fontColor = { 255, 255, 255, 255 },
        textAlign = "center",
        opacity = 0,
        pointerEvents = "none",
    }
    self:MountLayer(UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 0, 0, 0, 255 },
        justifyContent = "center",
        alignItems = "center",
        children = { self.title_ },
    })
    self.app:GetYinYang():Disable("TO_BE_CONTINUED")
    self.app:StopBackgroundMusic()
    print("[Ending] 第一章结束：未完待续")
end

function Ending:OnUpdate(dt)
    self.timer_ = self.timer_ + dt
    if self.title_ and self.timer_ < 1.8 then
        self.title_:SetStyle({ opacity = math.max(0, math.min(1, (self.timer_ - 0.5) / 1.0)) })
    elseif self.title_ then
        self.title_:SetStyle({ opacity = 1 })
        self.title_ = nil
    end
end

function Ending:OnExit()
    self.title_ = nil
    BaseState.OnExit(self)
    UI.Toast.GetGlobal():SetVisible(true)
end

return Ending
