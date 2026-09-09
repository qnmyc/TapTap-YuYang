-- ============================================================================
-- SceneData：探索场景 graybox 配置（第一至第四章全场景）
-- 职责：场景尺寸 / 出生点（命名 spawn 表）/ 调查物坐标与交互参数 /
--       出口（含剧情 flag 锁定 enabled_if）/ NPC 交互入口 / 场景配色。
-- 🔴 全部地图为 temporary graybox：本文件是「场景几何与交互布局」的唯一配置
--   出处。以后替换正式美术地图时只改这里（或换成美术资产引用），玩法代码
--   （ExplorationState / GameSceneView / StoryRunner）不得写死任何坐标。
--
-- 字段约定：
--   size      { w, h }        场景世界尺寸（逻辑像素）；缺省 DEFAULT_SIZE
--   palette   { r,g,b,a }     场景调查物/出口占位配色（graybox 色板）
--   spawns    { [spawn_id] = { x, y } }  命名出生点表；exit.spawn_id 引用
--   spawn     spawn_id        默认出生点（切场景 SetSpawn 用；缺省 "enter"）
--   items     { [investigate_item_id] = { x, y, radius?, priority? } }
--             调查物坐标（id 必须已登记 StoryRegistry.investigate_items）；
--             radius 缺省 DEFAULT_INTERACT_RADIUS；priority 同距离档排序用
--   exits     { { id, label, x, y, node?, to_scene?, spawn_id?,
--                 enabled_if?, locked_hint?, auto_enter?, auto_direction?,
--                 auto_width? } }
--             出口 = 特殊交互物（门形色块占位）：
--               node       触发既有剧情节点（推荐：set_scene 由剧情承载，
--                          探索层不复制剧情文本/分支）
--               to_scene   无剧情节点时直接切场景标记（+ BeginDialogue(idle)）
--               enabled_if 条件说明（StoryRunner:EvalCondition 兼容声明式
--                          op：exists/is_true/…/all/any）；未满足 = 出口可见
--                          可选但「不可离开」，确认时提示 locked_hint
--               spawn_id   目标场景出生点（缺省用目标场景默认 spawn）
--               auto_enter 门/电梯走入触发；不进入交互候选、不显示交互键
--               auto_direction 触发所需移动方向（up/down/left/right）
--               auto_width 与入口轴向对齐的容差（缺省 radius * 0.5）
--   edge_exits { { id, edge="left"|"right", to_scene, spawn_id? } }
--             无按钮的场景边缘连接；角色持续朝对应边缘移动时自动切场景。
--   npcs      { { id, label, x, y, node, radius?, priority? } }
--             NPC 对话入口（靠近交互 → BeginDialogue(node)；台词仍由
--             StoryRunner/既有节点承载，探索层只触发）
--   art       正式分层场景图；所有 layer 使用同一源画布原点；layer.visibility
--             可设为 "yinyang_only"，只在阴阳眼开启时显示。
--   walk_bounds_source / colliders_source
--             以 art.source_size 为坐标系的可行走边界与静态碰撞矩形；查询时
--             统一换算到世界坐标，避免表现层和碰撞层各维护一套位置。
--
-- 交互簇布置原则（用户规格）：主线目标位于玩家自然路径的一至两个屏幕范围
-- 内；单个局部区域同时可交互目标最多 2-3 个。
-- ============================================================================

local M = {}

-- 缺省世界尺寸（与既有 graybox 一致；未登记场景/测试模式回退用）
M.DEFAULT_SIZE = { w = 2400, h = 1350 }
-- 缺省交互半径（世界像素；调查物视觉 48px，命中/靠近判定统一用半径门控）
M.DEFAULT_INTERACT_RADIUS = 160
-- 缺省出生点（未配置 spawns 的场景回退世界中心）
M.DEFAULT_SPAWN_ID = "enter"

-- ---------------------------------------------------------------------------
-- 场景表（scene_id = StoryRegistry.scenes 统一规格全名）
-- ---------------------------------------------------------------------------
M.scenes = {
    -- ================= 第一章（第一幕 周家父女） =================
    ch01_rental_room = {
        title = "出租屋",
        -- 与右上探索框的 1080P 逻辑尺寸一致，整间屋子保持一屏显示。
        size = { w = 1290, h = 790 },
        palette = { 190, 150, 90, 255 },
        spawns = {
            enter = { 720, 650 },
            door = { 975, 315 }, -- 从楼道返回时落在房门内侧
        },
        show_markers = false,
        art = {
            directory = "image/OptimizedScenes/scene1/",
            source_size = { w = 5000, h = 3000 },
            fit_to_viewport = true,
            -- depth_y 是物件与地面接触处的源图 Y；角色脚底越靠下，层级越高。
            -- 17.png 是人物层，本阶段按用户要求不接入。
            layers = {
                { file = "1.png",  depth_y = 0 },
                { file = "2.png",  depth_y = 120, x = 303, y = 44, w = 4420, h = 2849 },
                { file = "3.png",  depth_y = 160, x = 3440, y = 131, w = 685, h = 779 },
                { file = "4.png",  depth_y = 2010, x = 458, y = 726, w = 450, h = 1302 },
                { file = "5.png",  depth_y = 2520, x = 4058, y = 1113, w = 541, h = 1415 },
                { file = "6.png",  depth_y = 1070, x = 4170, y = 233, w = 438, h = 845 },
                { file = "7.png",  depth_y = 1425, x = 652, y = 540, w = 1666, h = 925 },
                { file = "8.png",  depth_y = 2830, x = 4141, y = 1992, w = 454, h = 843 },
                { file = "9.png",  depth_y = 2275, x = 653, y = 1478, w = 1705, h = 805 },
                -- 桌面摆件必须明确高于茶几层，避免同 zIndex 下被桌面覆盖。
                { file = "10.png", depth_y = 2350, x = 1084, y = 1605, w = 282, h = 343 },
                { file = "11.png", depth_y = 2350, x = 1535, y = 1708, w = 212, h = 313 },
                { file = "12.png", depth_y = 2350, x = 1920, y = 1792, w = 289, h = 272 },
                { file = "13.png", depth_y = 2350, x = 1854, y = 1732, w = 250, h = 163 },
                { file = "14.png", depth_y = 2155, x = 400, y = 1019, w = 345, h = 1144 },
                { file = "15.png", depth_y = 1095, x = 2831, y = 280, w = 570, h = 819 },
                { file = "16.png", depth_y = 1110, x = 3997, y = 890, w = 226, h = 224 },
            },
        },
        -- 房间外框与墙面区域不可进入；角色活动在木地板范围内。
        walk_bounds_source = { minX = 365, maxX = 4640, minY = 930, maxY = 2880 },
        colliders_source = {
            { id = "sofa",      x = 660,  y = 620,  w = 1650, h = 805 },
            { id = "tea_table", x = 660,  y = 1485, w = 1690, h = 790 },
            { id = "plant",     x = 4180, y = 880,  w = 420,  h = 210 },
            { id = "coat_rack", x = 2840, y = 850,  w = 555,  h = 260 },
            { id = "divider",   x = 4065, y = 1120, w = 525,  h = 1400 },
            { id = "boxes",     x = 4150, y = 2000, w = 440,  h = 830 },
            { id = "floor_lamp",x = 500,  y = 1920, w = 190,  h = 235 },
        },
        items = {
            -- 红色眼睛大幅缩小为 42x30，并以交互中心附着在三个物品上。
            room_sofa     = { x = 390, y = 285, radius = 135, priority = 1,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            room_notebook = { x = 315, y = 475, radius = 120, priority = 2,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            room_candle   = { x = 425, y = 505, radius = 120, priority = 3,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
        },
        exits = {
            -- 房门 → 楼道（触发既有剧情节点：内含 set_scene，探索层不复制）
            { id = "exit_to_corridor", label = "房门（出去）", x = 975, y = 255,
              -- 唯一空间离开节点；待命选项只提示方向，不再切换场景。
              -- 从实际房门离开时统一结算 ch01_room_choice_done。
              node = "ch01_room_exit", spawn_id = "room_door", radius = 150,
              auto_enter = true, auto_direction = "up", auto_width = 90 },
        },
    },
    ch01_apartment_corridor = {
        title = "楼道",
        -- 场景2：同一张 5000x3000 画布等比压入右上探索框。
        size = { w = 1290, h = 790 },
        palette = { 120, 140, 180, 255 },
        spawns = {
            -- 从赵叶家出来时位于画面最右；本场景 Y 被锁在底部通道。
            enter = { 1175, 553 },
            room_door = { 1175, 553 },
            elevator = { 653, 553 },
        },
        show_markers = false,
        art = {
            directory = "image/OptimizedScenes/scene2/",
            source_size = { w = 5000, h = 3000 },
            fit_to_viewport = true,
            -- 5.png 只有效果图中的红眼标注，按用户要求不接入；
            -- 统一改用项目探索标记资产。3/4 是门框前景层。
            layers = {
                { file = "1.png", depth_y = 0 },
                { file = "2.png", depth_y = 80, x = 0, y = 567, w = 5000, h = 1669 },
                { file = "3.png", depth_y = 2300, x = 1344, y = 87, w = 2377, h = 2913 },
                { file = "4.png", depth_y = 2320, x = 0, y = 928, w = 5000, h = 1533 },
            },
        },
        -- 只能在 2.png 最底部横向移动：minY=maxY 从几何上锁死纵轴。
        walk_bounds_source = { minX = 150, maxX = 4800, minY = 2100, maxY = 2100 },
        items = {
            -- 场景2三个红眼从左到右：邻居的门、传单、电梯。
            -- 调查中心放在角色行走线上，marker_x/y 单独贴到墙面对应红点。
            corr_door = { x = 45, y = 553, radius = 145, priority = 2,
                marker_x = 33, marker_y = 444,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            corr_ad = { x = 169, y = 553, radius = 145, priority = 3,
                marker_x = 169, marker_y = 403,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
        },
        exits = {
            -- 中央电梯通往邮箱所在的一楼区域；视觉标记对应 5.png 第三个红点。
            { id = "exit_to_mailbox_landing", label = "电梯", x = 653, y = 553,
              to_scene = "ch01_mailbox_landing", spawn_id = "elevator", radius = 190,
              auto_enter = true, auto_direction = "up", auto_width = 90,
              marker_x = 653, marker_y = 382,
              marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            -- 画面右端是赵叶家房门，允许沿原路返回。
            { id = "exit_to_rental_room", label = "赵叶家房门（回去）",
              x = 1220, y = 553, to_scene = "ch01_rental_room",
              spawn_id = "door", radius = 150,
              auto_enter = true, auto_direction = "right" },
        },
    },
    -- 场景3：3/4/5 为背包物品；7/8/9 按出现、扩大、击杀切换。
    ch01_mailbox_landing = {
        title = "一楼邮箱区",
        size = { w = 1290, h = 790 },
        palette = { 120, 140, 180, 255 },
        spawns = {
            enter = { 1160, 553 },
            elevator = { 1160, 553 },
            from_yard = { 55, 553 },
        },
        show_markers = false,
        art = {
            directory = "image/OptimizedScenes/scene3/",
            source_size = { w = 5000, h = 3000 },
            fit_to_viewport = true,
            layers = {
                { file = "1.png", depth_y = 0 },
                { file = "2.png", depth_y = 80, x = 0, y = 557, w = 5000, h = 1673 },
                { file = "7png.png", depth_y = 3100, visible_if_flag = "ch01_mailbox_ghost_1" },
                { file = "8.png", depth_y = 3100, visible_if_flag = "ch01_mailbox_ghost_2" },
                { file = "9.png", depth_y = 3100, visible_if_flag = "ch01_mailbox_ghost_3" },
            },
        },
        -- 沿 2.png 底部通道横向移动；调查中心仍位于行走线上，红眼单独贴到 302
        -- 邮箱格位置。剧情文本按原文继续指向赵叶的 306 邮箱。
        walk_bounds_source = { minX = 150, maxX = 4800, minY = 2100, maxY = 2100 },
        items = {
            corr_mailbox = { x = 371, y = 553, radius = 185, priority = 1,
                marker_x = 371, marker_y = 406,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
        },
        exits = {
            { id = "exit_to_upper_corridor", label = "电梯（上楼）",
              x = 1090, y = 553, to_scene = "ch01_apartment_corridor",
              spawn_id = "elevator", radius = 185,
              auto_enter = true, auto_direction = "up", auto_width = 90 },
        },
        -- 从最左边继续向左移动，无按钮切换到楼外空地的最右侧。
        edge_exits = {
            { id = "edge_to_building_yard", edge = "left",
              required_flag = "ch01_talisman_used",
              locked_hint = "先检查一楼的邮箱。",
              to_scene = "ch01_building_yard", spawn_id = "from_mailbox" },
        },
    },
    -- 场景5：楼外空地。场景5.png 仅为合成效果参考，运行时使用 1-6.png。
    ch01_building_yard = {
        title = "楼外空地",
        entry_node = "ch01_yard_enter",
        entry_once_flag = "ch01_yard_sealed_done",
        size = { w = 1290, h = 790 },
        palette = { 165, 145, 88, 255 },
        spawns = {
            -- 位于右侧楼梯落地点；Y 略低于栏杆 depth，使角色落地后显示在前景。
            enter = { 965, 680 },
            from_mailbox = { 965, 680 },
        },
        show_markers = false,
        art = {
            directory = "image/OptimizedScenes/scene5/",
            source_size = { w = 5000, h = 3000 },
            fit_to_viewport = true,
            layers = {
                { file = "1.png", depth_y = 0 },
                { file = "2.png", depth_y = 80, x = 0, y = 1556, w = 5000, h = 1444 },
                { file = "3.png", depth_y = 100, x = 3864, y = 78, w = 1136, h = 2485 },
                { file = "4.png", depth_y = 120, x = 3918, y = 562, w = 1082, h = 1667 },
                -- 楼梯与栏杆在人物前景，人物经过入口时获得正确遮挡。
                { file = "5.png", depth_y = 2556, x = 3049, y = 505, w = 887, h = 2059 },
                { file = "6.png", depth_y = 140, x = 4012, y = 217, w = 988, h = 157 },
                { image_path = "image/Characters/zhou_ghost.png", depth_y = 2370,
                  x = -180, y = 1190, w = 1180, h = 1180,
                  crop = { x = 94, y = 650, w = 1386, h = 1422, source_w = 2600, source_h = 3600 } },
            },
        },
        -- 可在室外地面活动；右侧楼梯/楼体以可行走边界截断。
        walk_bounds_source = { minX = 150, maxX = 3800, minY = 1900, maxY = 2700 },
        items = {},
        exits = {},
        -- 到最右边继续向右移动，原路回到场景3最左侧。
        edge_exits = {
            { id = "edge_back_to_mailbox", edge = "right",
              to_scene = "ch01_mailbox_landing", spawn_id = "from_yard" },
            { id = "edge_to_carport", edge = "left",
              required_flag = "ch01_yard_sealed_done",
              node = "ch01_yard_to_carport" },
        },
    },
    ch01_abandoned_carport = {
        title = "废弃车棚",
        -- 场景6：4800x2700 原画布整体适配探索框；透明图层裁切后仍按原坐标复位。
        size = { w = 1290, h = 790 },
        palette = { 150, 100, 190, 255 },
        spawns = { enter = { 323, 673 }, ladder = { 390, 460 } },
        show_markers = false,
        art = {
            directory = "image/OptimizedScenes/scene6/",
            source_size = { w = 4800, h = 2700 },
            fit_to_viewport = true,
            -- 完整梯子与断梯按剧情进度切换。
            -- 12.png 是合成稿中的红眼标注，13/2601 及最后三张均为预览合成图，
            -- 不作为运行时图层。调查标记统一复用项目红色眼睛素材。
            layers = {
                { file = "1.png",    depth_y = 0 },
                { file = "2.png",    depth_y = 100,  x = 1074, y = 260,  w = 2584, h = 2218 },
                { file = "4.png",    depth_y = 600,  x = 1133, y = 463,  w = 844,  h = 127 },
                { file = "7.png",    depth_y = 610,  x = 1152, y = 358,  w = 628,  h = 110 },
                { file = "2064.png", depth_y = 700,  x = 1718, y = 434,  w = 115,  h = 38 },
                { file = "10.png",   depth_y = 990,  x = 1125, y = 940,  w = 1817, h = 49 },
                { file = "3.png",    depth_y = 1127, x = 2864, y = 687,  w = 609,  h = 440 },
                { file = "5.png", depth_y = 1083, hidden_if_flag = "ch01_ladder_broken" },
                { file = "6.png",    depth_y = 1083, x = 1075, y = 868,  w = 535,  h = 215,
                  visible_if_flag = "ch01_ladder_broken" },
                { file = "11.png",   depth_y = 1288, x = 1948, y = 706,  w = 910,  h = 582 },
                { file = "8.png",    depth_y = 1460, x = 1674, y = 727,  w = 1980, h = 733 },
                { file = "9.png",    depth_y = 2437, x = 3265, y = 1332, w = 380,  h = 1105 },
                { image_path = "image/Characters/zhou_ghost.png", depth_y = 1570,
                  x = 1020, y = 800, w = 820, h = 770,
                  crop = { x = 94, y = 650, w = 1386, h = 1422, source_w = 2600, source_h = 3600 } },
                -- 阴阳眼效果直接使用独立透明层，关闭时完全隐藏。
                { file = "2602.png", depth_y = 740,  x = 2184, y = 310,  w = 1462, h = 426,
                  visibility = "yinyang_only" },
                { file = "2603.png", depth_y = 1090, x = 1075, y = 778,  w = 535,  h = 305,
                  visible_if_flag = "ch01_ladder_broken",
                  visibility = "yinyang_only" },
            },
        },
        -- 角色在车棚下半部地面活动；碰撞体只覆盖物件落地占位，不挡住调查路径。
        walk_bounds_source = { minX = 1150, maxX = 3550, minY = 1400, maxY = 2350 },
        colliders_source = {
            { id = "broken_ladder", x = 1100, y = 1050, w = 560, h = 250 },
            { id = "bike",          x = 1940, y = 1180, w = 930, h = 190 },
            { id = "middle_boxes",  x = 1660, y = 1320, w = 720, h = 180 },
            { id = "right_boxes",   x = 2900, y = 1300, w = 700, h = 180 },
            { id = "tool_rack",     x = 3260, y = 1900, w = 390, h = 560 },
        },
        items = {
            -- 12.png 中五个标记的位置分别对应断梯、烟头、自行车、纸箱、工具架；
            -- marker 坐标按原画布换算，并全部复用统一红眼图标。
            shed_ladder = { x = 390, y = 410, radius = 145, priority = 5,
                visible_if_flag = "ch01_ladder_broken",
                marker_x = 381, marker_y = 235,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            shed_cig = { x = 586, y = 630, radius = 135, priority = 6,
                marker_x = 587, marker_y = 643,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            shed_bike = { x = 645, y = 440, radius = 155, priority = 2,
                marker_x = 643, marker_y = 282,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            shed_box = { x = 885, y = 455, radius = 155, priority = 4,
                marker_x = 885, marker_y = 311,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            shed_tools = { x = 914, y = 615, radius = 150, priority = 3,
                marker_x = 931, marker_y = 563,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            -- 阴阳眼专属：血字与蛇影只在开启后显示；纸角本体常驻但开启后才可调查。
            shed_blood = { x = 780, y = 410, radius = 165, priority = 7,
                marker_x = 783, marker_y = 153,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
            -- 与断梯共享同一视觉位置，但交互中心略向左错开，避免两个候选热区重叠。
            shed_shadow = { x = 315, y = 410, radius = 145, priority = 8,
                visible_if_flag = "ch01_ladder_broken",
                marker_x = 376, marker_y = 249,
                marker_image = "image/Assets/探索标记/红色眼睛.png", marker_w = 42, marker_h = 30 },
        },
        npcs = {
            -- 周大伟鬼魂（进入车棚即在；对话入口 = 既有五问 intro 节点，
            -- 台词/topic_menu 门控全部由 StoryRunner 承载）
            { id = "npc_zhou_dawei", label = "周大伟", x = 380, y = 500,
              -- 适配节点会在取得纸角前给方向提示，取得后才开放五问。
              node = "ch01_zhou_interact", priority = 1 },
        },
        -- 收束为剧情驱动（五问完成 topic_menu 自动汇合→匿名短信→回家）；
        -- 无自由出口（避免绕过五问门控产生第二收束路径）。
        exits = {
            { id = "ladder_up", label = "爬上夹层", x = 390, y = 410, radius = 40,
              auto_enter = true, auto_direction = "up", auto_width = 65,
              wait_for_dialogue = true,
              node = "ch01_ladder_search", spawn_id = "enter",
              enabled_if = { all = {
                  { flag = "ch01_ladder_unlocked", op = "is_true" },
                  { flag = "ch01_ladder_broken", op = "not_exists" },
              } } },
        },
    },
    ch01_carport_loft = {
        title = "车棚夹层", size = { w = 1290, h = 790 },
        palette = { 150, 100, 190, 255 }, show_markers = false,
        spawns = { enter = { 645, 720 } },
        art = {
            directory = "image/CarportLoft/", source_size = { w = 3840, h = 2160 },
            fit_to_viewport = true,
            layers = {
                { file = "1.png", depth_y = 0 },
                { file = "2.png", depth_y = 100 },
                { file = "4.png", depth_y = 200 },
                { file = "6.png", depth_y = 200 },
                { file = "场景7.png", depth_y = 200 },
                { file = "5.png", depth_y = 210, visible_if_flag = "ch01_loft_box_open" },
                { file = "3.png", depth_y = 220, visible_if_flag = "ch01_loft_box_open",
                  hidden_if_flag = "ch01_loft_scrap_taken" },
            },
        },
        walk_bounds_source = { minX = 180, maxX = 3650, minY = 1830, maxY = 2080 },
        items = {
            loft_left = { x = 240, y = 670, radius = 170, marker_x = 230, marker_y = 520,
                marker_image = "image/Assets/探索标记/红色眼睛.png" },
            loft_middle = { x = 630, y = 670, radius = 170, marker_x = 630, marker_y = 520,
                marker_image = "image/Assets/探索标记/红色眼睛.png" },
            loft_right = { x = 1010, y = 670, radius = 170, marker_x = 1010, marker_y = 520,
                marker_image = "image/Assets/探索标记/红色眼睛.png" },
            shed_scrap = { x = 410, y = 670, radius = 130, priority = 1,
                marker_x = 410, marker_y = 600, visible_if_flag = "ch01_loft_box_open",
                hidden_if_flag = "ch01_loft_scrap_taken",
                marker_image = "image/Assets/探索标记/红色眼睛.png" },
        },
        exits = {
            { id = "ladder_down", label = "下梯", x = 645, y = 756, radius = 24,
              auto_enter = true, auto_direction = "down", auto_width = 90,
              wait_for_dialogue = true,
              node = "ch01_loft_descend", spawn_id = "ladder" },
        },
    },
    ch01_safehouse = {
        title = "安全屋",
        size = { w = 1920, h = 1080 },   -- 复用出租屋资源（安全屋模式无敌袭）
        palette = { 190, 150, 90, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},                       -- 安全屋菜单由剧情对话驱动（既定规则）
        exits = {},
    },
    ch01_rental_room_next_day = {
        title = "出租屋（次日下午）",
        size = { w = 1920, h = 1080 },
        palette = { 235, 200, 130, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},
        exits = {},
    },

    -- ================= 第二章（第二幕 市一中异常事件） =================
    ch02_school_office = {
        title = "教务处",
        size = { w = 1920, h = 1080 },   -- 线性 STORY 场景（无探索调查物）
        palette = { 140, 150, 170, 255 },
        spawns = { enter = { 960, 700 } },
        items = {},
        exits = {},
    },
    ch02_school_campus = {
        title = "市一中校园",
        size = { w = 2400, h = 1350 },
        palette = { 110, 170, 140, 255 },
        spawns = { enter = { 300, 1050 } }, -- 校门（左下）
        items = {
            -- 区域一·教学楼后过道簇（左上；含阴阳眼 2 项：扫帚锚点/水管阴液）
            sch_notice    = { x = 620,  y = 430, priority = 2 },
            sch_broom     = { x = 830,  y = 540, priority = 1 },
            sch_pipe      = { x = 660,  y = 680, priority = 3 },
            -- 区域二·旧仓库外围簇（中上；含阴阳眼 1 项：蛇形涂鸦）
            sch_desks     = { x = 1240, y = 460, priority = 4 },
            sch_graffiti  = { x = 1450, y = 580, priority = 5 },
            -- 区域三·自行车棚簇（右；含阴阳眼 1 项：灰白脚印）
            sch_bike      = { x = 1860, y = 460, priority = 6 },
            sch_vending   = { x = 2080, y = 580, priority = 7 },
            sch_footprint = { x = 1920, y = 720, priority = 8 },
            -- 区域四·操场一角簇（右下）
            sch_gate      = { x = 2100, y = 980, priority = 9 },
            sch_vine      = { x = 2240, y = 1120, priority = 10 },
        },
        exits = {
            -- 旧仓库门（中部，校门→各区域自然路径交汇处）：触发既有待命
            -- 同款节点（enter_state STORY terminal → ch02_wh_approach，
            -- 内含 set_scene ch02_old_warehouse）
            { id = "exit_to_warehouse", label = "旧仓库的门", x = 1250, y = 920,
              node = "ch02_enter_wh_story" },
        },
    },
    ch02_old_warehouse = {
        title = "旧仓库内部",
        size = { w = 2400, h = 1350 },
        palette = { 170, 130, 110, 255 },
        spawns = { enter = { 400, 950 } }, -- 仓库侧门（左下）
        items = {
            -- 仓库内部痕迹簇（自然路径一屏内；wh_bar 为 yinyang_reveal）
            wh_bar    = { x = 900,  y = 650, priority = 1 },
            wh_corner = { x = 1450, y = 850, priority = 2 },
        },
        exits = {
            -- 后窗（右上）：主线战斗入口（触发既有确认链，battle_stub 占位）
            { id = "exit_back_window", label = "仓库后窗", x = 2100, y = 420,
              node = "ch02_enter_battle_story" },
            -- 返回校园（左下近 spawn）：触发既有 set_scene 回校园节点
            { id = "exit_to_campus", label = "返回校园", x = 320, y = 1080,
              node = "ch02_wh_back_campus", spawn_id = "enter" },
        },
    },
    ch02_guard_room = {
        title = "传达室",
        size = { w = 1920, h = 1080 },   -- 老孙支线内嵌于 STORY 链（预留场景）
        palette = { 150, 160, 130, 255 },
        spawns = { enter = { 960, 700 } },
        items = {},
        exits = {},
    },
    ch02_safehouse_night = {
        title = "安全屋（第二幕当晚）",
        size = { w = 1920, h = 1080 },   -- 复用出租屋资源
        palette = { 190, 150, 90, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},
        exits = {},
    },

    -- ================= 第三章（第三幕 线性 STORY；仅场景数据） =================
    -- 第三章战斗触发点（小巷巷战）由既有 battle_stub 占位承载；不生成额外
    -- 调查物（阴阳眼规格：第三、四章小巷只保留战斗入口，不提前伪造调查物）。
    ch03_safehouse = {
        title = "安全屋（审讯/试探）",
        size = { w = 1920, h = 1080 },
        palette = { 190, 150, 90, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},
        exits = {},
    },
    ch03_residential_alley = {
        title = "小区楼下小巷",
        size = { w = 2400, h = 1350 },
        palette = { 110, 120, 150, 255 },
        spawns = { enter = { 400, 900 } },
        items = {},
        exits = {},
    },
    ch03_street_corner = {
        title = "巷口街角",
        size = { w = 2400, h = 1350 },
        palette = { 130, 120, 140, 255 },
        spawns = { enter = { 400, 900 } },
        items = {},
        exits = {},
    },
    ch03_safehouse_return = {
        title = "安全屋（返回/深夜）",
        size = { w = 1920, h = 1080 },
        palette = { 190, 150, 90, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},
        exits = {},
    },

    -- ================= 第四章（第四幕 图书馆与知情人） =================
    ch04_safehouse_morning = {
        title = "安全屋（次日上午）",
        size = { w = 1920, h = 1080 },
        palette = { 235, 200, 130, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},
        exits = {},
    },
    ch04_library_archive_room = {
        title = "市图书馆旧报刊阅览室",
        size = { w = 1920, h = 1080 },   -- 地下室小房间：一屏无相机滚动
        palette = { 150, 130, 100, 255 },
        spawns = { enter = { 300, 820 } }, -- 阅览室入口（左下）
        items = {
            -- 书架两列簇（入口自然路径一至两个屏幕内；线索 A-E 全部主线必需）
            lib_register  = { x = 620,  y = 520, priority = 1 },
            lib_newspaper = { x = 880,  y = 430, priority = 2 },
            lib_archive   = { x = 1160, y = 560, priority = 3 },
            lib_locker    = { x = 1460, y = 470, priority = 4 },
            lib_seat      = { x = 1660, y = 720, priority = 5 },
        },
        exits = {
            -- 出口（门）：受剧情 flag 控制，只锁「是否可离开」。enabled_if 复用
            -- 剧情同款门控（线索 A-E 全 is_true）——未集齐时点击给锁提示不离开；
            -- 集齐后触发既有 ch04_lib_exit_go（旁白 → enter_state 小花园坦白段）。
            -- 对话待命选项 opt_lib_leave 仍走 condition 链（同一组 flag，两路一致）。
            { id = "exit_to_garden", label = "阅览室出口", x = 200, y = 620,
              node = "ch04_lib_exit_go",
              enabled_if = { all = {
                  { flag = "clue_ch04_clue_a", op = "is_true" },
                  { flag = "clue_ch04_clue_b", op = "is_true" },
                  { flag = "clue_ch04_clue_c", op = "is_true" },
                  { flag = "clue_ch04_clue_d", op = "is_true" },
                  { flag = "clue_ch04_clue_e", op = "is_true" },
              } },
              locked_hint = "还有地方没查完。灵灵留下的线索，一条都不能漏。" },
        },
    },
    ch04_library_garden = {
        title = "图书馆外小花园",
        size = { w = 2400, h = 1350 },   -- 线性 STORY 过场（无调查物）
        palette = { 170, 160, 110, 255 },
        spawns = { enter = { 600, 900 } },
        items = {},
        exits = {},
    },
    ch04_return_alley = {
        title = "归途小巷",
        size = { w = 2400, h = 1350 },   -- 知情人战触发入口（battle_stub 占位）
        palette = { 100, 110, 140, 255 },
        spawns = { enter = { 400, 900 } },
        items = {},
        exits = {},
    },
    ch04_safehouse_evening = {
        title = "安全屋（整理线索/深夜）",
        size = { w = 1920, h = 1080 },
        palette = { 190, 150, 90, 255 },
        spawns = { enter = { 500, 720 } },
        items = {},
        exits = {},
    },
}

-- ---------------------------------------------------------------------------
-- 查询接口
-- ---------------------------------------------------------------------------

--- 场景配置（未登记场景返回 nil → 调用方回退默认 graybox）
---@param sceneId string|nil
---@return table|nil
function M.Get(sceneId)
    if type(sceneId) ~= "string" then
        return nil
    end
    return M.scenes[sceneId]
end

--- 场景世界尺寸（未登记回退默认）
---@param sceneId string|nil
---@return number w, number h
function M.GetSize(sceneId)
    local cfg = M.Get(sceneId)
    local size = cfg and cfg.size or M.DEFAULT_SIZE
    return size.w, size.h
end

--- 场景配色（未登记回退灰蓝 graybox 色）
---@param sceneId string|nil
---@return table RGBA
function M.GetPalette(sceneId)
    local cfg = M.Get(sceneId)
    return cfg and cfg.palette or { 130, 140, 160, 255 }
end

--- 解析场景出生点坐标（spawn_id 缺省用场景默认 spawn；再缺省世界中心）。
---@param sceneId string|nil
---@param spawnId string|nil
---@return number x, number y
function M.ResolveSpawn(sceneId, spawnId)
    local cfg = M.Get(sceneId)
    local w, h = M.GetSize(sceneId)
    local id = spawnId or (cfg and cfg.spawn) or M.DEFAULT_SPAWN_ID
    local spawns = cfg and cfg.spawns
    local p = spawns and spawns[id]
    if p then
        return p[0 + 1], p[1 + 1]
    end
    -- 未配置出生点：世界中心（与旧 IN_GAME 默认一致）
    return w * 0.5, h * 0.5
end

--- 调查物在场景内的坐标/交互参数（未配置返回 nil）
---@param sceneId string|nil
---@param itemId string
---@return table|nil { x, y, radius?, priority? }
function M.GetItemPos(sceneId, itemId)
    local cfg = M.Get(sceneId)
    return cfg and cfg.items and cfg.items[itemId] or nil
end

local function ScaleSourceRect(cfg, rect)
    local source = cfg and cfg.art and cfg.art.source_size
    local size = cfg and cfg.size
    if not source or not size or not rect then
        return nil
    end
    local sx, sy = size.w / source.w, size.h / source.h
    return {
        minX = rect.x and rect.x * sx or rect.minX * sx,
        minY = rect.y and rect.y * sy or rect.minY * sy,
        maxX = rect.x and (rect.x + rect.w) * sx or rect.maxX * sx,
        maxY = rect.y and (rect.y + rect.h) * sy or rect.maxY * sy,
        id = rect.id,
    }
end

--- 当前场景正式分层美术配置。
---@param sceneId string|nil
---@return table|nil
function M.GetArt(sceneId)
    local cfg = M.Get(sceneId)
    return cfg and cfg.art or nil
end

--- 换算到世界坐标的角色可行走边界（角色中心边界）。
---@param sceneId string|nil
---@return table|nil
function M.GetWalkBounds(sceneId)
    local cfg = M.Get(sceneId)
    local rect = cfg and cfg.walk_bounds_source
    if not cfg or not rect or not cfg.art then
        return nil
    end
    local source, size = cfg.art.source_size, cfg.size
    return {
        minX = rect.minX * size.w / source.w,
        maxX = rect.maxX * size.w / source.w,
        minY = rect.minY * size.h / source.h,
        maxY = rect.maxY * size.h / source.h,
    }
end

--- 换算到世界坐标的静态碰撞矩形。
---@param sceneId string|nil
---@return table[]
function M.GetCollisionRects(sceneId)
    local cfg = M.Get(sceneId)
    local result = {}
    if not cfg then
        return result
    end
    for _, rect in ipairs(cfg.colliders_source or {}) do
        result[#result + 1] = ScaleSourceRect(cfg, rect)
    end
    return result
end

return M
