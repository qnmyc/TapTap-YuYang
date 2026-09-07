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
--                 enabled_if?, locked_hint? } }
--             出口 = 特殊交互物（门形色块占位）：
--               node       触发既有剧情节点（推荐：set_scene 由剧情承载，
--                          探索层不复制剧情文本/分支）
--               to_scene   无剧情节点时直接切场景标记（+ BeginDialogue(idle)）
--               enabled_if 条件说明（StoryRunner:EvalCondition 兼容声明式
--                          op：exists/is_true/…/all/any）；未满足 = 出口可见
--                          可选但「不可离开」，确认时提示 locked_hint
--               spawn_id   目标场景出生点（缺省用目标场景默认 spawn）
--   npcs      { { id, label, x, y, node, radius?, priority? } }
--             NPC 对话入口（靠近交互 → BeginDialogue(node)；台词仍由
--             StoryRunner/既有节点承载，探索层只触发）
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
        size = { w = 1920, h = 1080 },   -- 室内小场景：一屏无相机滚动
        palette = { 190, 150, 90, 255 },
        spawns = { enter = { 500, 720 } }, -- bedside（床铺在左侧，沙发组在右）
        items = {
            -- 屋内生活簇（自然路径右侧一屏内，2-3 个/局部）
            room_sofa     = { x = 900,  y = 620, priority = 1 },
            room_notebook = { x = 1120, y = 720, priority = 2 },
            room_candle   = { x = 1320, y = 560, priority = 3 },
        },
        exits = {
            -- 房门 → 楼道（触发既有剧情节点：内含 set_scene，探索层不复制）
            { id = "exit_to_corridor", label = "房门（去楼道）", x = 260, y = 540,
              node = "ch01_corr_enter", spawn_id = "enter" },
        },
    },
    ch01_apartment_corridor = {
        title = "楼道",
        size = { w = 2400, h = 1350 },
        palette = { 120, 140, 180, 255 },
        spawns = { enter = { 2000, 1000 } }, -- 三楼楼梯口（右下）
        items = {
            -- 三楼门口簇（spawn 自然路径左上一屏内）
            corr_light   = { x = 1700, y = 760, priority = 2 },
            corr_door    = { x = 1480, y = 880, priority = 3 },
            -- 邮箱簇（主线目标，楼梯口→一楼信箱自然路径上）
            corr_ad      = { x = 980,  y = 900, priority = 4 },
            corr_mailbox = { x = 760,  y = 1000, priority = 1 },
        },
        -- 楼道推进为剧情驱动（邮箱→游魂事件→黄符→自动切车棚），无自由出口；
        -- 黄符事件前「其余出路锁死」由剧情旁白表达（ch01_shed_sealed 无形墙）。
        exits = {},
    },
    ch01_abandoned_carport = {
        title = "废弃车棚",
        size = { w = 2400, h = 1350 },
        palette = { 150, 100, 190, 255 },
        spawns = { enter = { 400, 1000 } }, -- 车棚入口（左下）
        items = {
            -- 旧物簇（入口自然路径一屏内；普通调查物）
            shed_bike   = { x = 800,  y = 760, priority = 2 },
            shed_tools  = { x = 980,  y = 900, priority = 3 },
            shed_box    = { x = 760,  y = 1000, priority = 4 },
            -- 断梯簇（中部）
            shed_ladder = { x = 1300, y = 560, priority = 5 },
            shed_cig    = { x = 1180, y = 700, priority = 6 },
            -- 里侧墙面簇（阴阳眼专属：血字/蛇影 yinyang_only + 纸角 reveal）
            shed_blood  = { x = 1750, y = 620, priority = 7 },
            shed_shadow = { x = 1920, y = 500, priority = 8 },
            shed_scrap  = { x = 1800, y = 820, priority = 1 },
        },
        npcs = {
            -- 周大伟鬼魂（进入车棚即在；对话入口 = 既有五问 intro 节点，
            -- 台词/topic_menu 门控全部由 StoryRunner 承载）
            { id = "npc_zhou_dawei", label = "周大伟", x = 1500, y = 920,
              node = "ch01_zhou_menu_intro", priority = 1 },
        },
        -- 收束为剧情驱动（五问完成 topic_menu 自动汇合→匿名短信→回家）；
        -- 无自由出口（避免绕过五问门控产生第二收束路径）。
        exits = {},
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

return M
