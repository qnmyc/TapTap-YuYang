-- ============================================================================
-- PAUSE：双击安全画面后，四个菜单按钮从右侧滑入。
-- 按钮之外任意位置关闭菜单；滑出完成后 PopState，底层玩法继续。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

---@type any
local PauseState = BaseState.New()
PauseState.stateId = "PAUSE"
PauseState.isOverlay = true

local HUD_DIR = "image/Assets/HUD/"
local DESIGN_W = 3840
local DESIGN_H = 2160
local ANIM_SECONDS = 0.22

-- 原始 3840x2160 图层的不透明包围框。顺序与设计稿一致：存档、读档、设置、退出。
local MENU = {
    { id = "pauseSave", label = "存档", image = "HUD_0003_存档.png",
        x = 3124, y = 406, w = 716, h = 222, action = "save" },
    { id = "pauseLoad", label = "读档", image = "HUD_0002_读档.png",
        x = 3128, y = 632, w = 712, h = 222, action = "load" },
    { id = "pauseSettings", label = "设置", image = "HUD_0001_设置.png",
        x = 3136, y = 894, w = 704, h = 222, action = "settings" },
    { id = "pauseQuit", label = "退出", image = "HUD_0000_退出.png",
        x = 3139, y = 1124, w = 701, h = 199, action = "quit" },
}

local function Pct(v, total)
    return string.format("%.4f%%", v / total * 100)
end

function PauseState:OnEnter(params)
    self.progress_ = 0
    self.closing_ = false
    self.popQueued_ = false
    self.menuItems_ = {}

    local root = UI.Panel {
        id = "pauseSlideOverlay",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 0, 0, 0, 36 },
        onClick = function()
            self:CloseMenu()
        end,
    }

    for _, def in ipairs(MENU) do
        local action = def.action
        local button = UI.Button {
            id = def.id,
            text = def.label,
            position = "absolute",
            left = "101%",
            top = Pct(def.y, DESIGN_H),
            width = Pct(def.w, DESIGN_W),
            height = Pct(def.h, DESIGN_H),
            padding = 0,
            paddingHorizontal = 0,
            minWidth = 0,
            minHeight = 0,
            fontSize = 18,
            fontWeight = "bold",
            fontColor = { 250, 239, 213, 255 },
            backgroundImage = HUD_DIR .. def.image,
            backgroundFit = "fill",
            backgroundColor = { 0, 0, 0, 0 },
            hoverBackgroundColor = { 255, 255, 255, 28 },
            pressedBackgroundColor = { 0, 0, 0, 30 },
            borderWidth = 0,
            borderRadius = 0,
            boxShadow = false,
            onClick = function()
                self:Activate(action)
            end,
        }
        root:AddChild(button)
        self.menuItems_[#self.menuItems_ + 1] = { widget = button, def = def }
    end

    self:MountLayer(root)
    print("[State] PAUSE 进入（右侧菜单滑入）")
end

---@param action string
function PauseState:Activate(action)
    if self.closing_ or self.progress_ < 0.98 then
        return
    end
    local states = self.app:GetStates()
    if action == "save" then
        states:PushState("SAVE_LOAD", { mode = "SAVE" })
    elseif action == "load" then
        states:PushState("SAVE_LOAD", { mode = "LOAD" })
    elseif action == "settings" then
        states:PushState("SETTINGS")
    elseif action == "quit" then
        self.app:ExitToMainMenu()
    end
end

function PauseState:CloseMenu()
    if self.progress_ >= 0.98 then
        self.closing_ = true
    end
end

---@param dt number
function PauseState:OnUpdate(dt)
    local delta = math.max(0, dt) / ANIM_SECONDS
    if self.closing_ then
        self.progress_ = math.max(0, self.progress_ - delta)
    else
        self.progress_ = math.min(1, self.progress_ + delta)
    end
    -- ease-out；关闭时同一函数反向运行。
    local eased = 1 - (1 - self.progress_) * (1 - self.progress_) * (1 - self.progress_)
    for _, item in ipairs(self.menuItems_ or {}) do
        local target = item.def.x / DESIGN_W * 100
        local left = 101 + (target - 101) * eased
        item.widget:SetStyle({ left = string.format("%.4f%%", left) })
    end
    if self.closing_ and self.progress_ <= 0 and not self.popQueued_ then
        self.popQueued_ = true
        self.app:GetStates():PopState()
    end
end

function PauseState:OnPointerDown(x, y, safeX, safeY)
    if self.progress_ < 0.98 or self.closing_ then
        return true
    end
    return BaseState.OnPointerDown(self, x, y, safeX, safeY)
end

function PauseState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self:CloseMenu()
        return true
    end
    return false
end

return PauseState
