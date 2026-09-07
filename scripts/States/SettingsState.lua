-- ============================================================================
-- SETTINGS 状态：设置页（位于开始菜单之外）
-- 由 MAIN_MENU Push 进入，Pop 返回来源；不写 GameSession.currentState。
-- 两个区域：
--   ① 调节区（卡片）：音乐音量 / 亮度 / 语音音量，滑杆 0-100 实时调节；
--   ② 关于我们（卡片）：纯文本，与调节区相互独立。
-- 退出：底部「退出」按钮 / ESC，均 PopState 回到上一层（与存读档一致）。
-- 数值经 SettingsManager 持久化到 saves/settings.json（拖动结束与退出时保存）。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

local SettingsState = BaseState.New()
SettingsState.stateId = "SETTINGS"

-- 关于我们文案（版本号与项目当前版本保持一致）
local ABOUT_TEXT = {
    "迷雾档案 是一款悬疑文字冒险游戏。",
    "在扑朔迷离的案件中收集线索、做出抉择，",
    "每一次选择都将影响故事的走向。",
    "感谢游玩，祝你好运。",
}

-- 调节项定义（key 对应 SettingsManager 的字段，label 为界面文案）
local SETTING_ITEMS = {
    { key = "musicVolume", label = "音乐音量" },
    { key = "brightness", label = "亮度" },
    { key = "voiceVolume", label = "语音音量" },
}

-- 退出按钮配色（与存读档返回按钮风格一致）
local CREAM = { 245, 228, 200, 255 }
local BTN_BROWN = { 113, 74, 58, 255 }
local BTN_HOVER = { 140, 94, 72, 255 }
local BTN_PRESS = { 88, 46, 45, 255 }

--- 构建单个调节行：标签 + 滑杆 + 数值
---@param label string
---@param slider Widget
---@param valueLabel Widget
---@return Widget
local function CreateSettingRow(label, slider, valueLabel)
    return UI.Panel {
        flexDirection = "row",
        alignItems = "center",
        width = "100%",
        gap = 12,
        children = {
            UI.Label {
                text = label,
                width = 76,
                fontSize = 15,
                fontColor = { 235, 235, 245, 255 },
            },
            slider,
            valueLabel,
        },
    }
end

--- 构建调节区卡片（三项调节共用一个区域）
---@param settings table SettingsManager
---@return Widget card
function SettingsState:BuildAdjustCard(settings)
    local rows = {}
    for _, item in ipairs(SETTING_ITEMS) do
        -- 数值标签：拖动时通过引用更新
        local valueLabel = UI.Label {
            text = tostring(settings:Get(item.key)),
            width = 36,
            fontSize = 14,
            fontColor = { 230, 230, 240, 255 },
            textAlign = "right",
        }
        local slider = UI.Slider {
            value = settings:Get(item.key),
            min = 0,
            max = 100,
            step = 1,
            flexGrow = 1,
            onChange = function(sliderSelf, value)
                settings:Set(item.key, value)
                valueLabel:SetText(tostring(value))
            end,
            onChangeEnd = function()
                settings:Save()
            end,
        }
        rows[#rows + 1] = CreateSettingRow(item.label, slider, valueLabel)
    end

    return UI.Panel {
        width = "100%",
        padding = 20,
        gap = 18,
        backgroundColor = UI.Theme.Color("surface"),
        borderRadius = 12,
        children = {
            UI.Label {
                text = "调节",
                fontSize = 17,
                fontWeight = "bold",
                fontColor = { 255, 255, 255, 255 },
            },
            table.unpack(rows),
        },
    }
end

--- 构建关于我们卡片（纯文本，与调节区独立）
---@return Widget card
function SettingsState:BuildAboutCard()
    return UI.Panel {
        width = "100%",
        padding = 20,
        gap = 6,
        backgroundColor = UI.Theme.Color("surface"),
        borderRadius = 12,
        children = {
            UI.Label {
                text = "关于我们",
                fontSize = 17,
                fontWeight = "bold",
                fontColor = { 255, 255, 255, 255 },
            },
            UI.Label {
                text = table.concat(ABOUT_TEXT, "\n"),
                fontSize = 13,
                lineHeight = 1.6,
                whiteSpace = "normal",
                fontColor = { 190, 195, 210, 255 },
            },
        },
    }
end

function SettingsState:OnEnter(params)
    local app = self.app
    local ui = app:GetUI()
    local settings = app:GetSettings()

    local layer = UI.Panel {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        children = {
            ui:CreateBackground({ 35, 40, 50, 255 }),
            UI.Panel {
                width = "100%",
                height = "100%",
                justifyContent = "center",
                alignItems = "center",
                pointerEvents = "box-none",
                children = {
                    UI.Label {
                        text = "设置",
                        fontSize = 26,
                        fontWeight = "bold",
                        fontColor = { 255, 255, 255, 255 },
                    },
                    UI.Panel {
                        width = 480,
                        gap = 16,
                        marginTop = 16,
                        children = {
                            self:BuildAdjustCard(settings),
                            self:BuildAboutCard(),
                        },
                    },
                },
            },
            -- 左上角退出按钮：绝对定位，不受内容列高度/裁切影响，保证始终可见
            UI.Button {
                text = "退出",
                position = "absolute",
                left = 16,
                top = 16,
                minWidth = 88,
                height = 40,
                fontSize = 16,
                fontColor = CREAM,
                backgroundColor = BTN_BROWN,
                hoverBackgroundColor = BTN_HOVER,
                pressedBackgroundColor = BTN_PRESS,
                borderRadius = 8,
                borderWidth = 0,
                boxShadow = false,
                onClick = function()
                    -- 与存读档一致：PopState 退出到上一层（来源状态）
                    app:GetStates():PopState()
                end,
            },
        },
    }
    self:MountLayer(layer)
    print("[State] SETTINGS 进入（调节 + 关于我们）")
end

function SettingsState:OnExit()
    local settings = self.app:GetSettings()
    if settings then
        settings:Save()
    end
    self:UnmountLayer()
end

function SettingsState:OnKeyDown(key)
    if key == KEY_ESCAPE then
        self.app:GetStates():PopState()
        return true
    end
    return false
end

return SettingsState
