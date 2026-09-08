-- ============================================================================
-- UIController：UI 统一管理
-- 职责：16:9 安全画面 + 纯黑留边、状态 UI 层挂载/卸载、
--       通用占位 UI 构建（背景 / 暂停按钮 / 浮层卡片）。
-- UI 只负责显示和输入转发，不直接修改剧情进度或存档数据。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Display = require("Core/Display")
local HudLayout = require("UI/HudLayout")

-- 阴阳眼滤色（临时占位表现）：淡蓝紫半透明，正式美术接入时替换
local YINYANG_TINT_COLOR = { 120, 100, 230, 60 }

local UIController = {}
UIController.__index = UIController
---@class UIController
---@param app table
---@return table
function UIController.New(app)
    local self = setmetatable({}, UIController)
    self.app = app
    ---@type Widget|nil
    self.root_ = nil
    ---@type Widget|nil
    self.safePanel_ = nil
    self.safeRect_ = nil
    self.safeDoubleTapInputId_ = nil
    self.safeDoubleTapHandler_ = nil
    self.safeDoubleTapRect_ = nil
    self.safeDoubleTapEnabled_ = nil
    self.lastSafeTap_ = nil
    return self
end

function UIController:Init()
    UI.Init({
        theme = "default-dark",
        -- 全局正文使用朝華標題A；开始页书脊选项额外注册 seal 篆书字体。
        fonts = {
            {
                family = "sans",
                weights = {
                    normal = "Fonts/ChaoHuaTitleA.ttf",
                    bold = "Fonts/ChaoHuaTitleA.ttf",
                },
            },
            {
                family = "seal",
                weights = {
                    normal = "Fonts/JFZSKSealScript_V3.ttf",
                    bold = "Fonts/JFZSKSealScript_V3.ttf",
                },
            },
        },
        replaceFonts = true,
        scale = UI.Scale.DEFAULT,
    })
    -- 全局开启文本适配：所有 Label / Button 在明确容器内超出时
    -- 自动缩小字号（库内下限 8pt），避免中文文案溢出按钮。
    UI.defaultAutoFitText = true

    self.safeRect_ = Display.GetSafeRect()
    local r = self.safeRect_

    -- 根：全屏纯黑（非 16:9 屏幕的剩余区域）
    self.root_ = UI.Panel {
        id = "screenRoot",
        width = "100%",
        height = "100%",
        backgroundColor = { 0, 0, 0, 255 },
    }

    -- 16:9 安全画面：所有游戏 UI 都挂在这下面，超出部分裁切
    self.safePanel_ = UI.Panel {
        id = "safePanel",
        position = "absolute",
        left = r.x,
        top = r.y,
        width = r.w,
        height = r.h,
        overflow = "hidden",
        pointerEvents = "box-none",
    }
    self.root_:AddChild(self.safePanel_)

    -- 分层容器（挂载顺序即渲染层级，从底到顶）：
    --   sceneContainer（IN_GAME 测试场景） < gameplayContainer（玩法层：
    --   STORY/EXPLORATION/INVESTIGATION） < hudContainer（HUD 常驻） <
    --   overlayContainer（PAUSE/SAVE_LOAD/PLACEHOLDER 覆盖层）
    -- ⚠️ 不使用 zIndex 分层：引擎 findWidgetAt 的 zIndex 排序缓存不会随
    --    AddChild 失效，后挂载的层会从 hit-test 中消失导致点击失效；
    --    容器嵌套 + 挂载顺序可以完全绕开该问题。
    local function layerContainer(id)
        return UI.Panel {
            id = id,
            position = "absolute",
            left = 0, top = 0, right = 0, bottom = 0,
            pointerEvents = "box-none",
        }
    end
    self.sceneContainer_ = layerContainer("sceneContainer")
    -- 阴阳眼滤色层：位于 scene 层之上、gameplay 层（对话盒等玩法 UI）之下，
    -- 铺满 16:9 安全画面（不覆盖黑边），pointerEvents=none 不拦截输入。
    local sceneStyle = HudLayout.RectStyle(HudLayout.SCENE_VIEW)
    self.yinyangTint_ = UI.Panel {
        id = "yinyangTint",
        position = "absolute",
        left = sceneStyle.left,
        top = sceneStyle.top,
        width = sceneStyle.width,
        height = sceneStyle.height,
        backgroundColor = YINYANG_TINT_COLOR,
        pointerEvents = "none",
        visible = false,
    }
    self.gameplayContainer_ = layerContainer("gameplayContainer")
    self.hudContainer_ = layerContainer("hudContainer")
    self.overlayContainer_ = layerContainer("overlayContainer")
    self.safePanel_:AddChild(self.sceneContainer_)
    self.safePanel_:AddChild(self.yinyangTint_)
    self.safePanel_:AddChild(self.gameplayContainer_)
    self.safePanel_:AddChild(self.hudContainer_)
    self.safePanel_:AddChild(self.overlayContainer_)

    -- 亮度蒙层：全屏最顶层，盖住所有游戏 UI；pointerEvents=none 不拦截输入。
    -- 由设置页的亮度滑杆驱动（SettingsManager → SetBrightness）。
    self.dimLayer_ = UI.Panel {
        id = "brightnessDim",
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        backgroundColor = { 0, 0, 0, 0 },
        pointerEvents = "none",
    }
    -- 最后挂载 → 渲染最上（不依赖 zIndex）
    self.root_:AddChild(self.dimLayer_)

    UI.SetRoot(self.root_)

    -- 菜单双击使用高优先级全局 PointerDown 识别，不依赖控件冒泡。
    -- 因此剧情选项的全局选择器正在工作时，右侧热区仍可呼出菜单。
    self.safeDoubleTapInputId_ = UI.Input.On("PointerDown", function(event)
        self:HandleSafeDoubleTapPointerDown(event)
    end, 100)

    print("[UIController] 16:9 安全画面: x=" .. r.x .. " y=" .. r.y .. " w=" .. r.w .. " h=" .. r.h)
end

--- 设置局内菜单双击处理器。IN_GAME 进入时注册、退出时清除，避免主菜单响应。
---@param handler function|nil
---@param designRect table|nil 3840x2160 设计坐标热区
---@param enabled function|nil 当前是否允许捕获热区输入
function UIController:SetSafeDoubleTapHandler(handler, designRect, enabled)
    self.safeDoubleTapHandler_ = handler
    self.safeDoubleTapRect_ = designRect
    self.safeDoubleTapEnabled_ = enabled
    self.lastSafeTap_ = nil
end

local function NowMs()
    if time and time.GetElapsedTime then
        return time:GetElapsedTime() * 1000
    elseif time and time.elapsedTime then
        return time.elapsedTime * 1000
    end
    return os.clock() * 1000
end

--- 高优先级小热区双击识别。命中热区的单击也会被吞掉，避免第一次点击
--- 同时触发场景/选项；热区外完全放行。
---@param event table
---@return boolean 是否捕获
function UIController:HandleSafeDoubleTapPointerDown(event)
    if not self.safeDoubleTapHandler_ or not self.safeDoubleTapRect_ then
        return false
    end
    if self.safeDoubleTapEnabled_ and not self.safeDoubleTapEnabled_() then
        self.lastSafeTap_ = nil
        return false
    end
    if event.pointerType == "mouse" and event.button ~= nil and event.button ~= MOUSEB_LEFT then
        return false
    end

    local x, y = event.x, event.y
    local scale = UI.GetScale()
    if scale and scale > 0 and scale ~= 1 then
        x, y = x / scale, y / scale
    end
    if not Display.IsPointInSafeArea(x, y) then
        return false
    end
    local safeX, safeY = Display.ToSafeLocal(x, y)
    local hit = HudLayout.ResolveRect(self.safeRect_, self.safeDoubleTapRect_)
    if safeX < hit.x or safeX > hit.x + hit.w or safeY < hit.y or safeY > hit.y + hit.h then
        self.lastSafeTap_ = nil
        return false
    end

    if event.StopPropagation then
        event:StopPropagation()
    end
    local now = NowMs()
    local last = self.lastSafeTap_
    local isDouble = last ~= nil
        and now - last.time <= 360
        and ((safeX - last.x) ^ 2 + (safeY - last.y) ^ 2) <= 36 ^ 2
    if isDouble then
        self.lastSafeTap_ = nil
        self.safeDoubleTapHandler_(event, safeX, safeY)
    else
        self.lastSafeTap_ = { time = now, x = safeX, y = safeY }
    end
    return true
end

--- 每帧调用：屏幕尺寸变化时重新计算安全画面
function UIController:UpdateSafeRect()
    local r = Display.GetSafeRect()
    local old = self.safeRect_
    if old and old.x == r.x and old.y == r.y and old.w == r.w and old.h == r.h then
        return
    end
    self.safeRect_ = r
    if self.safePanel_ then
        self.safePanel_:SetStyle({ left = r.x, top = r.y, width = r.w, height = r.h })
    end
end

--- 设置画面亮度（0-100，100 最亮）。通过全屏黑色蒙层叠加实现。
---@param value number 0-100
function UIController:SetBrightness(value)
    if not self.dimLayer_ then
        return
    end
    -- 亮度 100 → 无蒙层；亮度 0 → 最深蒙层（alpha 160 ≈ 63% 遮暗，避免全黑）
    local alpha = math.floor((100 - math.max(0, math.min(100, value))) * 1.6)
    self.dimLayer_:SetStyle({ backgroundColor = { 0, 0, 0, alpha } })
end

--- 显隐阴阳眼滤色层（由 YinYangSystem 状态变化驱动）。
--- 滤色层位于 scene 之上、gameplay 之下，不遮挡对话/暂停等 UI，也不覆盖黑边。
---@param visible boolean
function UIController:SetYinYangTint(visible)
    if self.yinyangTint_ then
        self.yinyangTint_:SetVisible(visible == true)
    end
end

--- 挂载一个状态 UI 层到指定分层容器。
---@param panel Widget
---@param kind string "scene" | "gameplay" | "hud" | "overlay"（默认 "gameplay"）
---@return Widget
function UIController:MountLayer(panel, kind)
    local container = self.gameplayContainer_
    if kind == "scene" then
        container = self.sceneContainer_
    elseif kind == "hud" then
        container = self.hudContainer_
    elseif kind == "overlay" then
        container = self.overlayContainer_
    end
    container:AddChild(panel)
    return panel
end

--- 卸载并销毁状态 UI 层
---@param panel Widget|nil
function UIController:UnmountLayer(panel)
    if panel then
        panel:Remove()
        panel:Destroy()
    end
end

---@return Widget|nil
function UIController:GetSafePanel()
    return self.safePanel_
end

---@return table|nil { x, y, w, h }
function UIController:GetSafeRect()
    return self.safeRect_
end

function UIController:Shutdown()
    if self.safeDoubleTapInputId_ then
        UI.Input.Off("PointerDown", self.safeDoubleTapInputId_)
        self.safeDoubleTapInputId_ = nil
    end
    UI.Shutdown()
end

-- ---------------------------------------------------------------------------
-- 通用占位 UI 构建（保持简单，不设计正式美术风格）
-- ---------------------------------------------------------------------------

--- 全安全画面的纯色背景
---@param color table RGBA
---@return Widget
function UIController:CreateBackground(color)
    return UI.Panel {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        backgroundColor = color,
        pointerEvents = "none",
    }
end

--- 右上角暂停按钮
---@param onClick function
---@return Widget
function UIController:CreatePauseButton(onClick)
    return UI.Button {
        text = "菜单",
        position = "absolute",
        top = 12,
        right = 12,
        paddingHorizontal = 18,
        onClick = onClick,
    }
end

--- 全安全画面的半透明遮罩 + 居中卡片（用于暂停 / 存读档等覆盖层）
--- 覆盖层会拦截安全画面内的全部指针输入，防止下层状态响应。
---@param title string
---@param cardWidth number|nil
---@return Widget overlay, Widget card
function UIController:CreateOverlayCard(title, cardWidth)
    ---@type RGBAColor
    local titleColor = UI.Theme.Color("text")
    ---@type Widget
    local titleLabel = UI.Label {
        text = title,
        fontSize = 22,
        fontWeight = "bold",
        textAlign = "center",
        fontColor = titleColor,
    }
    local card = UI.Panel {
        width = cardWidth or 520,
        padding = 20,
        backgroundColor = UI.Theme.Color("surface"),
        borderRadius = 12,
        flexDirection = "column",
        gap = 12,
        alignItems = "center",
        children = {
            titleLabel,
        },
    }
    local overlay = UI.Panel {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        backgroundColor = { 0, 0, 0, 140 },
        justifyContent = "center",
        alignItems = "center",
        children = { card },
    }
    return overlay, card
end

return UIController
