-- ============================================================================
-- GameSceneView：探索场景视图（归属 IN_GAME 状态）
-- 职责：构建并持续显示探索场景（正式分层场景或 graybox 回退 + 出生点 +
--       角色立绘 + 调查物 / 出口 / NPC），每帧把 PlayerController 的位置投影到
--       表现层；室内一屏场景适配视口，大场景使用跟随相机。
-- 数据与表现分离：
--   · 场景几何（尺寸/出生点/调查物坐标/出口/NPC/配色）全部来自 Data/SceneData.lua
--     （graybox 配置，唯一出处）；本模块不写死任何坐标 —— 以后替换美术地图
--     只改 SceneData，不动这里与玩法代码。
--   · 调查物「剧情结果」（first/repeat 节点、线索、物品）来自 StoryRegistry +
--     StoryRunner；本模块只负责显隐/命中/距离，不复制剧情文本。
--   · 位置/移动逻辑在 PlayerController（IN_GAME 持有），本模块只切换角色方向立绘。
-- 阴阳眼显隐：调查物按 StoryRegistry.interaction_mode 注册进 YinYangSystem
--   （normal / yinyang_only / yinyang_reveal）；可见性 = 场景归属 AND 阴阳眼显隐，
--   可调查性 = 场景归属 AND（普通 或 阴阳眼开启）。yinyang_reveal 物理本体常显
--   （暗色环境细节），阴阳眼下变亮且可调查。
-- 移动输入归属：角色只有在 EXPLORATION 状态下才被摇杆/键盘控制。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Registry = require("Data/StoryRegistry")
local SceneData = require("Data/SceneData")
local HudLayout = require("UI/HudLayout")

local HUD_DIR = "image/Assets/HUD/"
local PLAYER_DIR = "image/Assets/小立绘/"

local function HudArt(path, rect)
    local style = rect and HudLayout.RectStyle(rect) or {
        left = 0, top = 0, right = 0, bottom = 0,
    }
    return UI.Panel {
        position = "absolute",
        left = style.left,
        top = style.top,
        right = style.right,
        bottom = style.bottom,
        width = style.width,
        height = style.height,
        backgroundImage = HUD_DIR .. path,
        backgroundFit = "fill",
        pointerEvents = "none",
    }
end

local GameSceneView = {}
GameSceneView.__index = GameSceneView
---@class GameSceneView

-- 默认世界尺寸（逻辑像素；未登记场景 / 测试模式回退，与旧 graybox 一致）
GameSceneView.WORLD_W = 2400
GameSceneView.WORLD_H = 1350
-- 角色碰撞参考尺寸仍沿用原白块，立绘仅替换表现，不扩大碰撞体。
GameSceneView.PLAYER_SIZE = 44
-- 角色在世界中的统一显示高度（逻辑像素）。1290x790 探索框中约占 23% 高度，
-- 与门、家具等场景物件尺度相称；其他场景沿用同一世界尺度。
GameSceneView.PLAYER_HEIGHT = 180
GameSceneView.PLAYER_FRAMES = {
    left = { image = PLAYER_DIR .. "赵叶_往左.png", width = 1127, height = 1571 },
    right = { image = PLAYER_DIR .. "赵叶_往右.png", width = 1096, height = 1528 },
    up = { image = PLAYER_DIR .. "赵叶_往前.png", width = 1015, height = 1568 },
    idle = { image = PLAYER_DIR .. "赵叶_待机.png", width = 1119, height = 1570 },
}

-- 测试「旧档案盒」调查物品（current_scene 未设置时显示；向后兼容既有测试）
GameSceneView.ITEM_SIZE = 56
GameSceneView.ITEM_COLOR = { 90, 200, 160, 255 }

-- 剧情调查物 / 出口 / NPC 占位块视觉尺寸（graybox）
GameSceneView.STORY_ITEM_SIZE = 48
GameSceneView.EXIT_W = 46
GameSceneView.EXIT_H = 96
GameSceneView.NPC_SIZE = 48
-- reveal（物理本体，普通状态暗色环境细节）
GameSceneView.REVEAL_DIM_COLOR = { 70, 72, 84, 180 }
-- 出口 / NPC 占位配色
GameSceneView.EXIT_COLOR = { 210, 170, 80, 255 }
GameSceneView.NPC_COLOR = { 90, 190, 170, 255 }

-- 阴阳眼测试方块（测试用；current_scene 未设置时显示）：三种显隐模式。
-- 显隐由 YinYangSystem 统一控制（EXPLORATION 负责注册），这里只定义数据与外观。
GameSceneView.YY_BLOCK_SIZE = 60
GameSceneView.YY_BLOCKS = {
    { id = "block_white",  label = "白色方块", mode = "NORMAL",         color = { 255, 255, 255, 255 }, x = 1200, y = 650 },
    { id = "block_purple", label = "紫色方块（阴阳眼）", mode = "YINYANG_ONLY", color = { 170, 90, 220, 255 }, x = 1200, y = 650 },
    { id = "block_yellow", label = "黄色方块（普通）",   mode = "NORMAL_ONLY",  color = { 235, 200, 80, 255 }, x = 1000, y = 550 },
}
-- 交互半径（世界像素）：测试方块靠近此距离进入交互候选列表
GameSceneView.YY_INTERACT_RADIUS = 140

-- 网格背景 / 世界边框配色（graybox）
local GRID_CELL = 100
local BG_COLOR = { 38, 42, 52, 255 }
local GRID_COLOR = { 56, 62, 76, 255 }
local BORDER_COLOR = { 214, 132, 60, 255 }
local SPAWN_COLOR = { 255, 210, 80, 255 }
-- 测试「旧档案盒」世界坐标（出生点右方，方便走到）
local ITEM_WORLD_X = 1360
local ITEM_WORLD_Y = 675

---@param controller table PlayerController（位置数据源）
---@return GameSceneView
function GameSceneView.New(controller)
    local self = setmetatable({}, GameSceneView)
    self.controller_ = controller
    ---@type table|nil YinYangSystem（由 EXPLORATION 进入时注入，用于调查物显隐注册）
    self.yinyang_ = nil
    ---@type Widget|nil
    self.worldRoot_ = nil
    ---@type Widget|nil 右上游戏可视框（裁切现有 graybox）
    self.viewport_ = nil
    ---@type Widget|nil
    self.decor_ = nil            -- 背景 + 网格 + 边框容器（随场景重建）
    ---@type Widget|nil 分层场景资产与角色共用的深度排序容器
    self.depthRoot_ = nil
    ---@type Widget[] 当前场景分层资产
    self.artWidgets_ = {}
    ---@type table[] 分层资产运行时显隐项 { widget, visibility }
    self.artVisibility_ = {}
    ---@type Widget|nil
    self.playerWidget_ = nil
    self.playerFrame_ = "idle"
    self.lastHorizontalDirection_ = "right"
    ---@type Widget|nil
    self.spawnMarker_ = nil
    ---@type Widget|nil
    self.itemWidget_ = nil       -- 测试「旧档案盒」
    ---@type Widget|nil
    self.itemHint_ = nil
    ---@type table[] 阴阳眼测试方块运行时 { data, widget }
    self.yinYangBlocks_ = {}
    ---@type table[] 剧情调查物运行时
    self.storyItems_ = {}
    ---@type table[] 出口运行时
    self.exits_ = {}
    ---@type table[] NPC 运行时
    self.npcs_ = {}
    ---@type table[] 当前注册进阴阳眼系统的调查物 yyObj（换场景时反注册）
    self.registeredYY_ = {}
    -- 当前场景（nil = 测试模式，只显示测试方块 + 旧档案盒）
    ---@type string|nil
    self.currentScene_ = nil
    self.worldW_ = GameSceneView.WORLD_W
    self.worldH_ = GameSceneView.WORLD_H
    -- 测试「旧档案盒」默认可见可点（current_scene 未设置 = 测试模式）
    self.testProbeVisible_ = true
    self.showSceneMarkers_ = true
    self.fitToViewport_ = false
    return self
end

--- 注入阴阳眼系统（EXPLORATION 进入时调用），用于调查物显隐注册。
---@param yinyang table|nil YinYangSystem
function GameSceneView:SetYinYangSystem(yinyang)
    self.yinyang_ = yinyang
end

-- ---------------------------------------------------------------------------
-- 构建
-- ---------------------------------------------------------------------------

--- 构建场景层（世界容器 + 装饰 + 出生点 + 角色立绘 + 测试对象）。
--- 初始为测试模式（scene=nil，默认尺寸）；首个 RefreshStoryItems 应用真实场景。
---@return Widget
function GameSceneView:Build()
    local world = GameSceneView
    local c = self.controller_
    local idleFrame = world.PLAYER_FRAMES.idle
    local playerHeight = world.PLAYER_HEIGHT
    local playerWidth = playerHeight * idleFrame.width / idleFrame.height
    local footY = c.GetFootY and c:GetFootY() or c.y + world.PLAYER_SIZE * 0.5

    self.playerWidget_ = UI.Panel {
        id = "playerSprite",
        position = "absolute",
        left = c.x - playerWidth * 0.5,
        top = footY - playerHeight,
        width = playerWidth,
        height = playerHeight,
        backgroundImage = idleFrame.image,
        backgroundFit = "contain",
        zIndex = math.floor(footY),
        pointerEvents = "none",
    }
    self.spawnMarker_ = UI.Panel {
        id = "spawnMarker",
        position = "absolute",
        left = c.x - 6,
        top = c.y - 6,
        width = 12,
        height = 12,
        backgroundColor = SPAWN_COLOR,
        borderRadius = 6,
        pointerEvents = "none",
    }

    -- 测试「旧档案盒」（世界固定点；仅测试模式显示，点击由 EXPLORATION 命中）
    self.itemWidget_ = UI.Panel {
        id = "probeItem",
        position = "absolute",
        left = ITEM_WORLD_X - world.ITEM_SIZE * 0.5,
        top = ITEM_WORLD_Y - world.ITEM_SIZE * 0.5,
        width = world.ITEM_SIZE,
        height = world.ITEM_SIZE,
        backgroundColor = world.ITEM_COLOR,
        borderRadius = 8,
        pointerEvents = "none",
    }
    self.itemHint_ = UI.Label {
        text = "旧档案盒",
        fontSize = 13,
        fontColor = { 90, 200, 160, 255 },
        position = "absolute",
        left = ITEM_WORLD_X - 40,
        top = ITEM_WORLD_Y - world.ITEM_SIZE * 0.5 - 24,
        width = 80,
        textAlign = "center",
        pointerEvents = "none",
    }

    -- 阴阳眼测试方块（仅测试模式显示）
    for _, b in ipairs(world.YY_BLOCKS) do
        local half = world.YY_BLOCK_SIZE * 0.5
        local hint = UI.Label {
            text = b.label,
            fontSize = 12,
            fontColor = b.color,
            position = "absolute",
            left = -30, top = -22,
            width = 120,
            textAlign = "center",
            pointerEvents = "none",
        }
        local block = UI.Panel {
            id = b.id,
            position = "absolute",
            left = b.x - half,
            top = b.y - half,
            width = world.YY_BLOCK_SIZE,
            height = world.YY_BLOCK_SIZE,
            backgroundColor = b.color,
            borderRadius = 8,
            pointerEvents = "none",
            children = { hint },
        }
        self.yinYangBlocks_[#self.yinYangBlocks_ + 1] = { data = b, widget = block }
    end

    -- 装饰容器（背景/网格/边框，随场景尺寸重建）
    self.decor_ = UI.Panel {
        id = "sceneDecor",
        position = "absolute",
        left = 0, top = 0,
        width = self.worldW_, height = self.worldH_,
        pointerEvents = "none",
    }
    self.depthRoot_ = UI.Panel {
        id = "sceneDepthRoot",
        position = "absolute",
        left = 0, top = 0,
        width = self.worldW_, height = self.worldH_,
        pointerEvents = "none",
        children = { self.playerWidget_ },
    }
    -- 动态对象容器（调查物/出口/NPC，随场景重建）
    self.objectRoot_ = UI.Panel {
        id = "sceneObjects",
        position = "absolute",
        left = 0, top = 0,
        width = self.worldW_, height = self.worldH_,
        pointerEvents = "none",
    }

    self.worldRoot_ = UI.Panel {
        id = "testWorld",
        position = "absolute",
        left = 0, top = 0,
        width = self.worldW_,
        height = self.worldH_,
        pointerEvents = "none",
        children = {
            self.decor_,
            self.depthRoot_,
            self.objectRoot_,
            -- 测试对象（旧档案盒 + 阴阳眼方块）
            self.itemWidget_,
            self.itemHint_,
            self.spawnMarker_,
        },
    }
    -- 阴阳眼测试方块逐个 AddChild（避免 children 嵌套数组）
    for _, blk in ipairs(self.yinYangBlocks_) do
        self.worldRoot_:AddChild(blk.widget)
    end
    self:BuildDecor()

    local viewStyle = HudLayout.RectStyle(HudLayout.SCENE_VIEW)
    self.sceneDebugLabel_ = UI.Label {
        text = "EXPLORATION  移动:WASD/方向键/左下摇杆",
        fontSize = 13,
        fontColor = { 200, 205, 220, 255 },
        position = "absolute",
        left = 0, right = 0, top = 10,
        textAlign = "center",
        pointerEvents = "none",
    }
    self.viewport_ = UI.Panel {
        id = "gameSceneViewport",
        position = "absolute",
        left = viewStyle.left,
        top = viewStyle.top,
        width = viewStyle.width,
        height = viewStyle.height,
        overflow = "hidden",
        backgroundColor = { 17, 22, 28, 255 },
        pointerEvents = "none",
        children = {
            self.worldRoot_,
            self.sceneDebugLabel_,
        },
    }

    local frameStyle = HudLayout.RectStyle(HudLayout.SCENE_FRAME)
    local layer = UI.Panel {
        id = "gameSceneLayer",
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        pointerEvents = "none",
        children = {
            -- HUD 纸本底板在场景下方；不接入任何正式探索场景/人物/物品素材。
            HudArt("HUD_0030_背景.png"),
            HudArt("HUD_0029_笔记本背景.png", { x = 991, y = 33, w = 2821, h = 2104 }),
            HudArt("HUD_0028_页面.png", { x = 1078, y = 86, w = 2661, h = 1911 }),
            -- 笔记本中缝属于底层纸本结构，不应覆盖探索画面。
            HudArt("HUD_0027_笔记本缝.png", { x = 2404, y = 84, w = 66, h = 2020 }),
            UI.Panel {
                position = "absolute",
                left = frameStyle.left, top = frameStyle.top,
                width = frameStyle.width, height = frameStyle.height,
                backgroundColor = { 13, 19, 25, 255 },
                pointerEvents = "none",
            },
            self.viewport_,
            HudArt("HUD_0025_坐标大边框.png", { x = 28, y = 47, w = 947, h = 2077 }),
        },
    }
    return layer
end

--- 重建装饰（背景 + 网格 + 边框）以匹配当前世界尺寸
function GameSceneView:BuildDecor()
    if not self.decor_ then
        return
    end
    self:DestroyChildren(self.decor_)
    local w, h = self.worldW_, self.worldH_
    self.decor_:SetStyle({ width = w, height = h })
    local art = SceneData.GetArt(self.currentScene_)
    if art then
        -- 正式分层场景本身包含完整底图，不再叠加 graybox 网格。
        self.decor_:AddChild(UI.Panel {
            position = "absolute", left = 0, top = 0, right = 0, bottom = 0,
            backgroundColor = { 17, 22, 28, 255 }, pointerEvents = "none",
        })
        return
    end
    self.decor_:AddChild(UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = BG_COLOR,
        pointerEvents = "none",
    })
    for x = GRID_CELL, w - GRID_CELL, GRID_CELL do
        self.decor_:AddChild(UI.Panel {
            position = "absolute", left = x, top = 0, width = 1, height = h,
            backgroundColor = GRID_COLOR, pointerEvents = "none",
        })
    end
    for y = GRID_CELL, h - GRID_CELL, GRID_CELL do
        self.decor_:AddChild(UI.Panel {
            position = "absolute", left = 0, top = y, width = w, height = 1,
            backgroundColor = GRID_COLOR, pointerEvents = "none",
        })
    end
    self.decor_:AddChild(UI.Panel {
        position = "absolute", left = 0, top = 0, right = 0, bottom = 0,
        borderColor = BORDER_COLOR, borderWidth = 6, pointerEvents = "none",
    })
end

--- 销毁一个容器的所有子 widget（释放 Yoga 节点）
---@param container Widget
function GameSceneView:DestroyChildren(container)
    if not container then
        return
    end
    local kids = container:GetChildren()
    for i = #kids, 1, -1 do
        local kid = kids[i]
        if kid.Remove then kid:Remove() end
        if kid.Destroy then kid:Destroy() end
    end
    if container.ClearChildren then
        container:ClearChildren()
    end
end

-- ---------------------------------------------------------------------------
-- 场景应用（尺寸 / 出生点 / 边界 / 动态对象重建）
-- ---------------------------------------------------------------------------

--- 应用当前场景几何（scene 变化时重建装饰与动态对象、更新控制器边界与出生点）。
---@param sceneId string|nil
function GameSceneView:ApplyScene(sceneId)
    if sceneId == self.currentScene_ then
        return
    end
    self.currentScene_ = sceneId
    local cfg = SceneData.Get(sceneId)
    local art = SceneData.GetArt(sceneId)
    self.fitToViewport_ = art ~= nil and art.fit_to_viewport == true
    local w, h = SceneData.GetSize(sceneId)
    self.worldW_ = w
    self.worldH_ = h
    if self.worldRoot_ then
        self.worldRoot_:SetStyle({ width = w, height = h })
    end
    if self.objectRoot_ then
        self.objectRoot_:SetStyle({ width = w, height = h })
    end
    if self.depthRoot_ then
        self.depthRoot_:SetStyle({ width = w, height = h })
    end
    self:BuildDecor()
    self:BuildSceneArt(sceneId)
    self.showSceneMarkers_ = not (cfg and cfg.show_markers == false)
    if self.sceneDebugLabel_ then
        self.sceneDebugLabel_:SetVisible(SceneData.GetArt(sceneId) == nil)
    end
    if self.spawnMarker_ then
        self.spawnMarker_:SetVisible(self.showSceneMarkers_)
    end
    -- 控制器边界随场景尺寸更新
    if self.controller_ then
        local half = GameSceneView.PLAYER_SIZE * 0.5
        self.controller_.bounds = SceneData.GetWalkBounds(sceneId) or {
            minX = half, maxX = w - half,
            minY = half, maxY = h - half,
        }
        self.controller_:SetCollisionRects(SceneData.GetCollisionRects(sceneId))
        -- 切场景放置到出生点（真实场景才移动；测试模式保持原位不打扰测试）。
        -- nextSpawnId_：出口交互指定的命名出生点（一次性，用后清除）。
        if sceneId ~= nil then
            local sx, sy = SceneData.ResolveSpawn(sceneId, self.nextSpawnId_)
            self.nextSpawnId_ = nil
            self.controller_:SetSpawn(sx, sy)
            if self.spawnMarker_ then
                self.spawnMarker_:SetStyle({ left = sx - 6, top = sy - 6 })
            end
        end
        self.controller_:ClampToBounds()
    end
    -- 反注册旧场景调查物的阴阳眼显隐
    self:UnregisterSceneYY()
    -- 重建动态对象
    self:BuildSceneObjects(sceneId, cfg)
    print("[GameSceneView] 应用场景 " .. tostring(sceneId)
        .. "（" .. w .. "x" .. h .. " 调查物=" .. #self.storyItems_
        .. " 出口=" .. #self.exits_ .. " NPC=" .. #self.npcs_ .. "）")
end

--- 反注册当前场景调查物（换场景 / 退出时调用）
function GameSceneView:UnregisterSceneYY()
    if not self.yinyang_ then
        self.registeredYY_ = {}
        return
    end
    for _, obj in ipairs(self.registeredYY_) do
        self.yinyang_:UnregisterYinYangObject(obj)
    end
    self.registeredYY_ = {}
end

--- 构建当前场景的调查物 / 出口 / NPC 占位块（坐标来自 SceneData）
---@param sceneId string|nil
---@param cfg table|nil SceneData 场景配置
function GameSceneView:BuildSceneObjects(sceneId, cfg)
    self:DestroyChildren(self.objectRoot_)
    self.storyItems_ = {}
    self.exits_ = {}
    self.npcs_ = {}
    if sceneId == nil or not cfg then
        return
    end
    local palette = SceneData.GetPalette(sceneId)

    -- 调查物（仅本场景登记且 SceneData 有坐标的）
    for id, def in pairs(Registry.investigate_items) do
        if def.scene == sceneId then
            local pos = SceneData.GetItemPos(sceneId, id)
            if pos then
                self:CreateStoryItem(id, def, pos, palette)
            end
        end
    end
    -- 出口
    for _, ex in ipairs(cfg.exits or {}) do
        self:CreateExit(ex, palette)
    end
    -- NPC
    for _, npc in ipairs(cfg.npcs or {}) do
        self:CreateNpc(npc, palette)
    end
    -- 注册调查物阴阳眼显隐
    self:RegisterSceneYY()
end

---@param id string
---@param def table StoryRegistry.investigate_items 条目
---@param pos table { x, y, radius?, priority? }
---@param palette table RGBA
function GameSceneView:CreateStoryItem(id, def, pos, palette)
    local mode = Registry.GetInteractionMode(id)
    local size = GameSceneView.STORY_ITEM_SIZE
    local markerImage = pos.marker_image
    local visualW = markerImage and (pos.marker_w or 42) or size
    local visualH = markerImage and (pos.marker_h or 30) or size
    local markerX = pos.marker_x or pos.x
    local markerY = pos.marker_y or pos.y
    local hint = UI.Label {
        text = def.label,
        fontSize = 12,
        fontColor = palette,
        position = "absolute",
        left = -36, top = -22,
        width = 120,
        textAlign = "center",
        pointerEvents = "none",
        visible = self.showSceneMarkers_ and markerImage == nil,
    }
    local w = UI.Panel {
        id = "storyItem_" .. id,
        position = "absolute",
        left = markerX - visualW * 0.5,
        top = markerY - visualH * 0.5,
        width = visualW,
        height = visualH,
        backgroundImage = markerImage,
        backgroundFit = markerImage and "contain" or nil,
        backgroundColor = markerImage and nil
            or (self.showSceneMarkers_ and palette or { 0, 0, 0, 0 }),
        borderRadius = markerImage and 0 or 6,
        pointerEvents = "none",
        visible = false,
        children = { hint },
    }
    self.objectRoot_:AddChild(w)
    local item = {
        kind = "item",
        id = id,
        data = def,
        visible_if_flag = pos.visible_if_flag,
        hidden_if_flag = pos.hidden_if_flag,
        x = pos.x,
        y = pos.y,
        radius = pos.radius or SceneData.DEFAULT_INTERACT_RADIUS,
        priority = pos.priority or 100,
        mode = mode,
        widget = w,
        hint = hint,
        palette = palette,
        markerWidth = visualW,
        markerHeight = visualH,
        markerX = markerX,
        markerY = markerY,
        inScene = true,
        yyVisible = true,
        yyActive = false,
        visible = false,
        investigable = false,
    }
    self.storyItems_[#self.storyItems_ + 1] = item
    return item
end

---@param ex table SceneData 出口配置
---@param palette table
function GameSceneView:CreateExit(ex, palette)
    local markerImage = ex.marker_image
    local w = markerImage and (ex.marker_w or 42) or GameSceneView.EXIT_W
    local h = markerImage and (ex.marker_h or 30) or GameSceneView.EXIT_H
    local markerX = ex.marker_x or ex.x
    local markerY = ex.marker_y or ex.y
    local hint = UI.Label {
        text = ex.label or "出口",
        fontSize = 12,
        fontColor = GameSceneView.EXIT_COLOR,
        position = "absolute",
        left = -60, top = -24,
        width = 160,
        textAlign = "center",
        pointerEvents = "none",
        visible = self.showSceneMarkers_ and markerImage == nil,
    }
    local panel = UI.Panel {
        id = "exit_" .. tostring(ex.id),
        position = "absolute",
        left = markerX - w * 0.5,
        top = markerY - h * 0.5,
        width = w,
        height = h,
        backgroundImage = markerImage,
        backgroundFit = markerImage and "contain" or nil,
        backgroundColor = markerImage and nil
            or (self.showSceneMarkers_ and GameSceneView.EXIT_COLOR or { 0, 0, 0, 0 }),
        borderRadius = markerImage and 0 or 4,
        pointerEvents = "none",
        children = { hint },
    }
    self.objectRoot_:AddChild(panel)
    local exit = {
        kind = "exit",
        id = ex.id,
        label = ex.label or "出口",
        data = ex,
        x = ex.x,
        y = ex.y,
        radius = ex.radius or SceneData.DEFAULT_INTERACT_RADIUS,
        priority = ex.priority or 1,
        widget = panel,
        markerWidth = w,
        markerHeight = h,
        markerX = markerX,
        markerY = markerY,
        visible = true,
    }
    self.exits_[#self.exits_ + 1] = exit
    return exit
end

---@param npc table SceneData NPC 配置
---@param palette table
function GameSceneView:CreateNpc(npc, palette)
    local size = GameSceneView.NPC_SIZE
    local half = size * 0.5
    local hint = UI.Label {
        text = npc.label or "NPC",
        fontSize = 12,
        fontColor = GameSceneView.NPC_COLOR,
        position = "absolute",
        left = -40, top = -24,
        width = 120,
        textAlign = "center",
        pointerEvents = "none",
        visible = self.showSceneMarkers_,
    }
    local panel = UI.Panel {
        id = "npc_" .. tostring(npc.id),
        position = "absolute",
        left = npc.x - half,
        top = npc.y - half,
        width = size,
        height = size,
        backgroundColor = self.showSceneMarkers_ and GameSceneView.NPC_COLOR or { 0, 0, 0, 0 },
        borderRadius = 24,
        pointerEvents = "none",
        children = { hint },
    }
    self.objectRoot_:AddChild(panel)
    local obj = {
        kind = "npc",
        id = npc.id,
        label = npc.label or "NPC",
        data = npc,
        x = npc.x,
        y = npc.y,
        radius = npc.radius or SceneData.DEFAULT_INTERACT_RADIUS,
        priority = npc.priority or 1,
        widget = panel,
        visible = true,
    }
    self.npcs_[#self.npcs_ + 1] = obj
    return obj
end

--- 注册当前场景调查物的阴阳眼显隐（不传 widget，由本模块统一合成「场景 AND 阴阳眼」可见性）
function GameSceneView:RegisterSceneYY()
    if not self.yinyang_ then
        return
    end
    for _, item in ipairs(self.storyItems_) do
        local vis = Registry.ResolveYinYangVis(item.id)
        local yyObj = {
            item = item,
            -- YinYangSystem.ApplyToEntry 调用 OnYinYangChanged(obj, visible, active)
            OnYinYangChanged = function(o, visible, active)
                o.item.yyVisible = visible
                o.item.yyActive = active
                GameSceneView.RefreshItemVisibility(o.item)
            end,
        }
        self.yinyang_:RegisterYinYangObject(yyObj, vis)
        self.registeredYY_[#self.registeredYY_ + 1] = yyObj
        -- 初始化（注册即应用一次）
        item.yyVisible = self.yinyang_:IsObjectVisible(yyObj)
        item.yyActive = self.yinyang_:IsActive()
    end
end

--- 合成单个调查物的最终可见性 / 可调查性并刷新 widget（仅在状态变化时触碰
--- widget，避免每帧冗余 SetStyle/SetVisible —— RefreshStoryItems 每帧调用）。
---@param item table
function GameSceneView.RefreshItemVisibility(item)
    local mode = item.mode
    -- widget 是否显示：场景归属 AND（yinyang_only 需阴阳眼开；其余常显物理本体）
    local showWidget = item.inScene and (mode ~= "yinyang_only" or item.yyActive)
    -- 是否可调查：场景归属 AND（普通/story_reveal 恒可；阴阳眼专属需开启）
    local canInvestigate = item.inScene
        and (not Registry.RequiresYinYangToInvestigate(item.id) or item.yyActive)
    item.visible = showWidget
    item.investigable = canInvestigate
    if item.widget then
        if item._lastShow ~= showWidget then
            item._lastShow = showWidget
            item.widget:SetVisible(showWidget)
        end
        -- reveal：普通状态暗色环境细节；阴阳眼下图鉴色（显出意义）
        if mode == "yinyang_reveal" then
            local col = item.yyActive and item.palette or GameSceneView.REVEAL_DIM_COLOR
            if item._lastCol ~= col then
                item._lastCol = col
                item.widget:SetStyle({ backgroundColor = col })
            end
        end
    end
end

--- 指定下一次切场景使用的出生点（出口交互携带 spawn_id）。
---@param spawnId string|nil
function GameSceneView:SetNextSpawn(spawnId)
    self.nextSpawnId_ = spawnId
end

-- ---------------------------------------------------------------------------
-- 每帧投影 / 相机
-- ---------------------------------------------------------------------------

--- 每帧更新：把控制器位置投影到表现层（跟随相机，边缘钳制）
---@param safeRect table|nil { x, y, w, h } 16:9 安全画面
function GameSceneView:Update(safeRect)
    if not self.worldRoot_ or not self.controller_ then
        return
    end
    local c = self.controller_
    local renderScaleX, renderScaleY = 1, 1
    if safeRect then
        local view = HudLayout.ResolveRect(safeRect, HudLayout.SCENE_VIEW)
        if self.fitToViewport_ then
            renderScaleX, renderScaleY = view.w / self.worldW_, view.h / self.worldH_
            self.worldRoot_:SetStyle({ left = 0, top = 0, width = view.w, height = view.h })
            self.decor_:SetStyle({ width = view.w, height = view.h })
            self.depthRoot_:SetStyle({ width = view.w, height = view.h })
            self.objectRoot_:SetStyle({ width = view.w, height = view.h })
            -- 分层图可能已裁掉透明空白。每帧按原始画布坐标同时缩放
            -- 位置与尺寸；不能沿用旧版“所有层都铺满场景框”的处理。
            local art = SceneData.GetArt(self.currentScene_)
            local sourceW = art and art.source_size and art.source_size.w or self.worldW_
            local sourceH = art and art.source_size and art.source_size.h or self.worldH_
            for index, widget in ipairs(self.artWidgets_) do
                local layer = art and art.layers and art.layers[index] or nil
                if layer then
                    widget:SetStyle({
                        left = (layer.x or 0) * view.w / sourceW,
                        top = (layer.y or 0) * view.h / sourceH,
                        width = (layer.w or sourceW) * view.w / sourceW,
                        height = (layer.h or sourceH) * view.h / sourceH,
                    })
                end
            end
            local markerScale = math.min(renderScaleX, renderScaleY)
            for _, item in ipairs(self.storyItems_) do
                local markerW = (item.markerWidth or GameSceneView.STORY_ITEM_SIZE) * markerScale
                local markerH = (item.markerHeight or GameSceneView.STORY_ITEM_SIZE) * markerScale
                item.widget:SetStyle({
                    left = (item.markerX or item.x) * renderScaleX - markerW * 0.5,
                    top = (item.markerY or item.y) * renderScaleY - markerH * 0.5,
                    width = markerW,
                    height = markerH,
                })
            end
            for _, exit in ipairs(self.exits_) do
                local markerW = (exit.markerWidth or GameSceneView.EXIT_W) * markerScale
                local markerH = (exit.markerHeight or GameSceneView.EXIT_H) * markerScale
                exit.widget:SetStyle({
                    left = (exit.markerX or exit.x) * renderScaleX - markerW * 0.5,
                    top = (exit.markerY or exit.y) * renderScaleY - markerH * 0.5,
                    width = markerW,
                    height = markerH,
                })
            end
        else
            local camX = math.max(0, math.min(self.worldW_ - view.w, c.x - view.w * 0.5))
            local camY = math.max(0, math.min(self.worldH_ - view.h, c.y - view.h * 0.5))
            self.worldRoot_:SetStyle({ left = -camX, top = -camY,
                width = self.worldW_, height = self.worldH_ })
        end
    end
    local moveX, moveY, magnitude = c:GetMoveVector()
    local nextFrame = "idle"
    if magnitude > 0 then
        if moveY < 0 then
            nextFrame = "up"
        else
            if moveX < 0 then
                self.lastHorizontalDirection_ = "left"
            elseif moveX > 0 then
                self.lastHorizontalDirection_ = "right"
            end
            -- 向下直走没有独立立绘，沿用最近一次左右朝向；斜向下按 X 方向判断。
            nextFrame = self.lastHorizontalDirection_
        end
    end
    local frame = GameSceneView.PLAYER_FRAMES[nextFrame]
    if nextFrame ~= self.playerFrame_ then
        self.playerFrame_ = nextFrame
        self.playerWidget_:SetBackgroundImage(frame.image)
    end

    local half = GameSceneView.PLAYER_SIZE * 0.5
    local footY = c.GetFootY and c:GetFootY() or c.y + half
    local renderHeight = GameSceneView.PLAYER_HEIGHT * math.min(renderScaleX, renderScaleY)
    local renderWidth = renderHeight * frame.width / frame.height
    self.playerWidget_:SetStyle({
        left = c.x * renderScaleX - renderWidth * 0.5,
        top = footY * renderScaleY - renderHeight,
        width = renderWidth,
        height = renderHeight,
        zIndex = math.floor(footY),
    })
end

--- 当前跟随相机偏移（与 Update 完全相同的确定性公式，不依赖布局读数）
---@param safeRect table|nil
---@return number camX, number camY
function GameSceneView:GetCameraOffset(safeRect)
    local c = self.controller_
    if not c then
        return 0, 0
    end
    if self.fitToViewport_ then
        return 0, 0
    end
    local view = safeRect and HudLayout.ResolveRect(safeRect, HudLayout.SCENE_VIEW) or nil
    local vw = view and view.w or self.worldW_
    local vh = view and view.h or self.worldH_
    local camX = math.max(0, math.min(self.worldW_ - vw, c.x - vw * 0.5))
    local camY = math.max(0, math.min(self.worldH_ - vh, c.y - vh * 0.5))
    return camX, camY
end

--- 清除当前正式场景资产，不触碰同容器中的角色控件。
function GameSceneView:ClearSceneArt()
    if not self.depthRoot_ then
        self.artWidgets_ = {}
        self.artVisibility_ = {}
        return
    end
    for _, widget in ipairs(self.artWidgets_) do
        self.depthRoot_:RemoveChild(widget)
        if widget.Destroy then
            widget:Destroy()
        end
    end
    self.artWidgets_ = {}
    self.artVisibility_ = {}
end

--- 将同原点透明图层按配置叠入场景；zIndex 与角色脚底使用同一世界 Y 标尺。
---@param sceneId string|nil
function GameSceneView:BuildSceneArt(sceneId)
    self:ClearSceneArt()
    local art = SceneData.GetArt(sceneId)
    if not art or not self.depthRoot_ then
        return
    end
    local sourceW = art.source_size and art.source_size.w or self.worldW_
    local sourceH = art.source_size and art.source_size.h or self.worldH_
    for index, layer in ipairs(art.layers or {}) do
        local depth = math.floor((layer.depth_y or 0) * self.worldH_ / sourceH)
        -- 优化场景层会裁掉透明空白；按原始画布坐标还原位置与尺寸。
        local sourceX = layer.x or 0
        local sourceY = layer.y or 0
        local sourceLayerW = layer.w or sourceW
        local sourceLayerH = layer.h or sourceH
        local widget = UI.Panel {
            id = "sceneArt_" .. tostring(index),
            position = "absolute",
            left = sourceX * self.worldW_ / sourceW,
            top = sourceY * self.worldH_ / sourceH,
            width = sourceLayerW * self.worldW_ / sourceW,
            height = sourceLayerH * self.worldH_ / sourceH,
            backgroundImage = not layer.crop and (layer.image_path or (art.directory .. layer.file)) or nil,
            backgroundFit = "fill",
            zIndex = depth,
            pointerEvents = "none",
        }
        -- 非破坏性裁切：原图保留，子图按像素裁切框复位，父容器只显示有效区域。
        if layer.crop then
            local crop = layer.crop
            local sx = sourceLayerW * self.worldW_ / sourceW / crop.w
            local sy = sourceLayerH * self.worldH_ / sourceH / crop.h
            widget:SetStyle({ overflow = "hidden" })
            widget:AddChild(UI.Panel {
                position = "absolute", left = -crop.x * sx, top = -crop.y * sy,
                width = crop.source_w * sx, height = crop.source_h * sy,
                backgroundImage = layer.image_path or (art.directory .. layer.file),
                backgroundFit = "fill", pointerEvents = "none",
            })
        end
        self.depthRoot_:AddChild(widget)
        self.artWidgets_[#self.artWidgets_ + 1] = widget
        self.artVisibility_[#self.artVisibility_ + 1] = {
            widget = widget,
            visibility = layer.visibility,
            visible_if_flag = layer.visible_if_flag,
            hidden_if_flag = layer.hidden_if_flag,
        }
    end
end

--- 安全画面坐标转换为右上游戏框内的局部坐标。
---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return number, number
function GameSceneView:ToViewportLocal(safeX, safeY, safeRect)
    -- nil 是既有测试/工具 API 的“已是局部坐标”约定。
    if not safeRect then
        return safeX, safeY
    end
    local view = HudLayout.ResolveRect(safeRect, HudLayout.SCENE_VIEW)
    local localX, localY = safeX - view.x, safeY - view.y
    if self.fitToViewport_ then
        return localX * self.worldW_ / view.w, localY * self.worldH_ / view.h
    end
    return localX, localY
end

--- 判断安全画面坐标是否落在右上游戏可视框内。
---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return boolean
function GameSceneView:IsInsideViewport(safeX, safeY, safeRect)
    if not safeRect then
        return true
    end
    local view = HudLayout.ResolveRect(safeRect, HudLayout.SCENE_VIEW)
    return safeX >= view.x and safeX <= view.x + view.w
        and safeY >= view.y and safeY <= view.y + view.h
end

--- 当前世界尺寸（动态，随场景）
---@return number w, number h
function GameSceneView:GetWorldSize()
    return self.worldW_, self.worldH_
end

-- ---------------------------------------------------------------------------
-- 测试「旧档案盒」（current_scene 未设置时显示）
-- ---------------------------------------------------------------------------

---@return number, number, number 世界 X, 世界 Y, 交互半径
function GameSceneView:GetProbeWorld()
    return ITEM_WORLD_X, ITEM_WORLD_Y, GameSceneView.ITEM_SIZE * 1.5
end

---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return boolean
function GameSceneView:ScreenHitTest(safeX, safeY, safeRect)
    if not self.controller_ then
        return false
    end
    if not self.testProbeVisible_ then
        return false
    end
    if not self:IsInsideViewport(safeX, safeY, safeRect) then
        return false
    end
    local camX, camY = self:GetCameraOffset(safeRect)
    safeX, safeY = self:ToViewportLocal(safeX, safeY, safeRect)
    local wx, wy, radius = self:GetProbeWorld()
    local dx = safeX - (wx - camX)
    local dy = safeY - (wy - camY)
    return (dx * dx + dy * dy) <= radius * radius
end

-- ---------------------------------------------------------------------------
-- 场景刷新（每帧轻量：scene 变化时重建；否则只更新可见性）
-- ---------------------------------------------------------------------------

--- 按当前场景标记刷新（scene 变化 → ApplyScene 重建；每帧合成调查物可见性）。
---@param session GameSession|nil
function GameSceneView:RefreshStoryItems(session)
    local scene = session and session:GetFlagValue("current_scene") or nil
    if type(scene) ~= "string" then
        scene = nil
    else
        scene = Registry.ResolveScene(scene)
    end
    -- 场景变化：重建几何与对象
    if scene ~= self.currentScene_ then
        self:ApplyScene(scene)
    end
    -- 测试模式（scene=nil）：显示旧档案盒 + 阴阳眼测试方块；否则隐藏
    self.testProbeVisible_ = (scene == nil)
    if self.itemWidget_ then
        self.itemWidget_:SetStyle({ visible = self.testProbeVisible_ })
    end
    if self.itemHint_ then
        self.itemHint_:SetStyle({ visible = self.testProbeVisible_ })
    end
    for _, blk in ipairs(self.yinYangBlocks_) do
        if not self.testProbeVisible_ then
            blk.widget:SetVisible(false)
        elseif self.yinyang_ then
            -- 测试模式：交回阴阳眼系统决定显隐
            blk.widget:SetVisible(self.yinyang_:IsObjectVisible(blk))
        else
            blk.widget:SetVisible(true)
        end
    end
    -- 合成调查物可见性（场景归属 + 阴阳眼）
    local yyActive = self.yinyang_ and self.yinyang_:IsActive() or false
    for _, layer in ipairs(self.artVisibility_) do
        local visible = layer.visibility ~= "yinyang_only" or yyActive
        visible = visible and (not layer.visible_if_flag or session:GetFlag(layer.visible_if_flag))
            and (not layer.hidden_if_flag or not session:GetFlag(layer.hidden_if_flag))
        layer.widget:SetVisible(visible)
    end
    for _, item in ipairs(self.storyItems_) do
        item.inScene = (not item.visible_if_flag or session:GetFlag(item.visible_if_flag))
            and (not item.hidden_if_flag or not session:GetFlag(item.hidden_if_flag))
        item.yyActive = yyActive
        -- yyVisible 由注册回调维护；未注册（无 yinyang_）时按模式推断
        if not self.yinyang_ then
            item.yyVisible = (item.mode ~= "yinyang_only") or yyActive
        end
        GameSceneView.RefreshItemVisibility(item)
    end
    -- 出口 / NPC 属于场景，恒可见（本场景）
    for _, ex in ipairs(self.exits_) do
        ex.visible = true
    end
    for _, npc in ipairs(self.npcs_) do
        npc.visible = true
    end
end

--- 场景归属调查物数量（与阴阳眼显隐无关；测试断言 3/4/8 用）
---@return integer
function GameSceneView:GetStoryItemCount()
    local n = 0
    for _, it in ipairs(self.storyItems_) do
        if it.inScene then
            n = n + 1
        end
    end
    return n
end

--- 当前实际可见（含阴阳眼门控）的调查物数量
---@return integer
function GameSceneView:GetVisibleStoryItemCount()
    local n = 0
    for _, it in ipairs(self.storyItems_) do
        if it.visible then
            n = n + 1
        end
    end
    return n
end

--- 当前可调查（可见 + 阴阳眼满足）的调查物数量
---@return integer
function GameSceneView:GetInvestigableItemCount()
    local n = 0
    for _, it in ipairs(self.storyItems_) do
        if it.investigable then
            n = n + 1
        end
    end
    return n
end

--- 按 id 取调查物运行时项
---@param id string
---@return table|nil
function GameSceneView:GetStoryItem(id)
    for _, it in ipairs(self.storyItems_) do
        if it.id == id then
            return it
        end
    end
    return nil
end

--- 屏幕坐标命中哪个「可调查」的剧情调查物（确定性相机公式，与投影同公式）。
--- 只命中当前可见且可调查（阴阳眼满足）的物品。
---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return table|nil 命中物品运行时项
function GameSceneView:HitTestStoryItem(safeX, safeY, safeRect)
    if not (self.controller_ and self.currentScene_) then
        return nil
    end
    if not self:IsInsideViewport(safeX, safeY, safeRect) then
        return nil
    end
    local camX, camY = self:GetCameraOffset(safeRect)
    safeX, safeY = self:ToViewportLocal(safeX, safeY, safeRect)
    local half = GameSceneView.STORY_ITEM_SIZE * 0.5 * 1.5
    for _, it in ipairs(self.storyItems_) do
        if it.visible and it.investigable then
            local dx = safeX - ((it.markerX or it.x) - camX)
            local dy = safeY - ((it.markerY or it.y) - camY)
            if math.abs(dx) <= half and math.abs(dy) <= half then
                return it
            end
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- 出口 / NPC / 统一交互目标
-- ---------------------------------------------------------------------------

---@return table[]
function GameSceneView:GetExits()
    return self.exits_
end

---@return table[]
function GameSceneView:GetNpcs()
    return self.npcs_
end

---@return table[]
function GameSceneView:GetStoryItems()
    return self.storyItems_
end

--- 角色到某交互目标（含 data.x/y 或 x/y）的世界距离
---@param target table
---@return number
function GameSceneView:DistanceToTarget(target)
    if not (self.controller_ and target) then
        return math.huge
    end
    local tx = target.x or (target.data and target.data.x)
    local ty = target.y or (target.data and target.data.y)
    if not tx then
        return math.huge
    end
    local dx = self.controller_.x - tx
    local dy = self.controller_.y - ty
    return math.sqrt(dx * dx + dy * dy)
end

--- 兼容旧接口：角色到某阴阳眼测试方块的距离
---@param block table
---@return number
function GameSceneView:DistanceToBlock(block)
    return self:DistanceToTarget(block)
end

--- 屏幕坐标命中哪个出口（可交互范围内由调用方判定）
---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return table|nil
function GameSceneView:HitTestExit(safeX, safeY, safeRect)
    if not (self.controller_ and self.currentScene_) then
        return nil
    end
    if not self:IsInsideViewport(safeX, safeY, safeRect) then
        return nil
    end
    local camX, camY = self:GetCameraOffset(safeRect)
    safeX, safeY = self:ToViewportLocal(safeX, safeY, safeRect)
    for _, ex in ipairs(self.exits_) do
        local hw = GameSceneView.EXIT_W * 0.5 * 1.4
        local hh = GameSceneView.EXIT_H * 0.5 * 1.2
        local dx = safeX - (ex.x - camX)
        local dy = safeY - (ex.y - camY)
        if math.abs(dx) <= hw and math.abs(dy) <= hh then
            return ex
        end
    end
    return nil
end

--- 屏幕坐标命中哪个 NPC
---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return table|nil
function GameSceneView:HitTestNpc(safeX, safeY, safeRect)
    if not (self.controller_ and self.currentScene_) then
        return nil
    end
    if not self:IsInsideViewport(safeX, safeY, safeRect) then
        return nil
    end
    local camX, camY = self:GetCameraOffset(safeRect)
    safeX, safeY = self:ToViewportLocal(safeX, safeY, safeRect)
    local half = GameSceneView.NPC_SIZE * 0.5 * 1.5
    for _, npc in ipairs(self.npcs_) do
        local dx = safeX - (npc.x - camX)
        local dy = safeY - (npc.y - camY)
        if math.abs(dx) <= half and math.abs(dy) <= half then
            return npc
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- 阴阳眼测试方块（测试用）
-- ---------------------------------------------------------------------------

---@return table[] { data = { id, label, mode, color, x, y }, widget }
function GameSceneView:GetYinYangBlocks()
    return self.yinYangBlocks_
end

--- 屏幕坐标命中哪个阴阳眼测试方块（命中半径放大 1.5x）。
--- ⚠️ 只做命中判定；对象是否「可交互」由调用方先过滤显隐（YinYangSystem）。
---@param safeX number
---@param safeY number
---@param safeRect table|nil
---@return table|nil
function GameSceneView:HitTestYinYangBlock(safeX, safeY, safeRect)
    if not self.controller_ then
        return nil
    end
    if not self:IsInsideViewport(safeX, safeY, safeRect) then
        return nil
    end
    local camX, camY = self:GetCameraOffset(safeRect)
    safeX, safeY = self:ToViewportLocal(safeX, safeY, safeRect)
    local half = GameSceneView.YY_BLOCK_SIZE * 0.5 * 1.5
    for _, block in ipairs(self.yinYangBlocks_) do
        local dx = safeX - (block.data.x - camX)
        local dy = safeY - (block.data.y - camY)
        if math.abs(dx) <= half and math.abs(dy) <= half then
            return block
        end
    end
    return nil
end

--- 场景视图销毁（IN_GAME 退出）：反注册阴阳眼对象
function GameSceneView:Shutdown()
    self:UnregisterSceneYY()
    self.yinyang_ = nil
end

return GameSceneView
