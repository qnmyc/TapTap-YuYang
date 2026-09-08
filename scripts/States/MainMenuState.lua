-- ============================================================================
-- MAIN_MENU 状态：开始菜单（IN_GAME 之外）
-- 四项功能：新游戏 / 读取存档 / 设置 / 退出游戏
-- 正式封面图层：0007 垫底，0006 / 0005 纯美术，0000-0003 按文件名接线。
-- 目录中没有 封面_0004；调试测试按钮入口已移除（StartStoryTest / AutoTest 内容保留）。
-- ============================================================================

local BaseState = require("States/BaseState")
local UI = require("urhox-libs/UI")

local MainMenuState = BaseState.New()
MainMenuState.stateId = "MAIN_MENU"

-- 资源路径：assets/ 是资源根，从下一级开始引用
local ASSET_DIR = "image/Assets/StartMenu/"
local ASSET = {
    bg = ASSET_DIR .. "封面_0007_图层2.png",
    leftArt = ASSET_DIR .. "封面_0006_图层13.png",
    title = ASSET_DIR .. "封面_0005_图层16.png",
    quit = ASSET_DIR .. "封面_0000_退出游戏.png",
    settings = ASSET_DIR .. "封面_0001_设置.png",
    load = ASSET_DIR .. "封面_0002_读档.png",
    newGame = ASSET_DIR .. "封面_0003_新游戏.png",
}

-- 书脊热区：alpha>=16 的不透明 bbox，相对 3840x2160。
-- 热区只覆盖真实书脊，空白不拦截点击。
local HOTSPOT = {
    quit = { left = 61.88, top = 57.41, width = 7.97, height = 37.64 },
    settings = { left = 70.89, top = 57.50, width = 7.97, height = 37.31 },
    load = { left = 80.13, top = 57.59, width = 7.99, height = 36.94 },
    newGame = { left = 89.53, top = 57.55, width = 7.19, height = 36.85 },
}

-- 文字框：贴合书脊内填色区（不含白边），不参与点击。
-- 字号按内填区宽度适配，四字竖排落在书脊内。
local TEXT_BOX = {
    quit = { left = 62.71, top = 58.80, width = 6.38, height = 33.80 },
    settings = { left = 71.61, top = 58.80, width = 6.41, height = 34.00 },
    load = { left = 80.86, top = 58.80, width = 6.41, height = 33.60 },
    newGame = { left = 89.87, top = 58.80, width = 6.41, height = 33.80 },
}

-- 书脊内填区约 6.4% 宽；fontSize=13（约 17px）可落进按钮，四字不溢出。
local SPINE_FONT_SIZE = 13

local CREAM = { 245, 228, 200, 255 }
local TITLE_STROKE = { 68, 45, 25, 255 }

--- 把「退出游戏」拆成纵向逐字文本（每字一行）
---@param text string
---@return string
local function VerticalText(text)
    local chars = {}
    for _, code in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(code)
    end
    return table.concat(chars, "\n")
end

---@param rect table
---@return string, string, string, string
local function RectStyle(rect)
    return string.format("%.2f%%", rect.left),
        string.format("%.2f%%", rect.top),
        string.format("%.2f%%", rect.width),
        string.format("%.2f%%", rect.height)
end

local function CreateArtLayer(imagePath)
    return UI.Panel {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        backgroundImage = imagePath,
        backgroundFit = "fill",
        pointerEvents = "none",
    }
end

--- 书脊单元：图 + 真实书脊热区 + 贴合内填区的纵向文字框
--- 外层 box-none，空白区域不拦截点击；只有 HOTSPOT 按钮可点。
---@param id string
---@param hotspot table
---@param textBox table
---@param imagePath string
---@param label string
---@param onClick function
---@return Widget
local function CreateSpineButton(id, hotspot, textBox, imagePath, label, onClick)
    local hl, ht, hw, hh = RectStyle(hotspot)
    local tl, tt, tw, th = RectStyle(textBox)
    return UI.Panel {
        id = id .. "Wrap",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                position = "absolute",
                left = 0,
                top = 0,
                right = 0,
                bottom = 0,
                backgroundImage = imagePath,
                backgroundFit = "fill",
                pointerEvents = "none",
            },
            UI.Button {
                id = id,
                text = "",
                position = "absolute",
                left = hl,
                top = ht,
                width = hw,
                height = hh,
                padding = 0,
                paddingHorizontal = 0,
                minWidth = 0,
                minHeight = 0,
                overflow = "visible",
                backgroundColor = { 0, 0, 0, 0 },
                hoverBackgroundColor = { 255, 255, 255, 36 },
                pressedBackgroundColor = { 0, 0, 0, 24 },
                borderWidth = 0,
                borderRadius = 0,
                boxShadow = false,
                onClick = onClick,
            },
            UI.Panel {
                id = id .. "LabelBox",
                position = "absolute",
                left = tl,
                top = tt,
                width = tw,
                height = th,
                padding = 0,
                overflow = "visible",
                justifyContent = "center",
                alignItems = "center",
                pointerEvents = "none",
                children = {
                    UI.Label {
                        text = VerticalText(label),
                        fontFamily = "sans",
                        fontSize = SPINE_FONT_SIZE,
                        fontWeight = "bold",
                        fontColor = CREAM,
                        textAlign = "center",
                        verticalAlign = "middle",
                        whiteSpace = "normal",
                        lineHeight = 1.15,
                        flexShrink = 0,
                        overflow = "visible",
                        textStroke = { width = 1.5, color = TITLE_STROKE },
                        pointerEvents = "none",
                    },
                },
            },
        },
    }
end

function MainMenuState:OnEnter(params)
    local app = self.app
    local hasSession = app:GetSession() ~= nil

    local layer = UI.Panel {
        id = "startMenuRoot",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        children = {
            -- 自下而上：0007 底 → 0006 左图 → 0005 标题 → 书脊（图+热区+文字框）
            CreateArtLayer(ASSET.bg),
            CreateArtLayer(ASSET.leftArt),
            CreateArtLayer(ASSET.title),
            CreateSpineButton("startMenuQuit", HOTSPOT.quit, TEXT_BOX.quit, ASSET.quit, "退出游戏", function()
                print("[MainMenu] 点击 退出游戏")
                app:ExitGame()
            end),
            CreateSpineButton("startMenuSettings", HOTSPOT.settings, TEXT_BOX.settings, ASSET.settings, "调整", function()
                print("[MainMenu] 点击 设置")
                app:GetStates():PushState("SETTINGS")
            end),
            CreateSpineButton("startMenuLoad", HOTSPOT.load, TEXT_BOX.load, ASSET.load, "读取进度", function()
                print("[MainMenu] 点击 读取存档")
                -- 主界面入口仅为读档，不提供存档切换交互
                app:GetStates():PushState("SAVE_LOAD", { mode = "LOAD" })
            end),
            CreateSpineButton("startMenuNewGame", HOTSPOT.newGame, TEXT_BOX.newGame, ASSET.newGame, "新游戏", function()
                print("[MainMenu] 点击 新游戏 → 正式第一幕")
                -- 正式入口：第一幕（ch01，统一规格）。章节未导入时回退原型探索场景。
                if not app:StartOfficialStory("ch01") then
                    app:StartNewGame()
                end
            end),
        },
    }
    self:MountLayer(layer)
    print("[State] MAIN_MENU 进入" .. (hasSession and "（已有内存进度）" or "") .. "（正式封面）")
end

return MainMenuState
