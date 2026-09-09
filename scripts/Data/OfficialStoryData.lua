-- ============================================================================
-- OfficialStoryData：正式剧情数据聚合（规范化剧情 TXT 管线的运行时入口）
-- 职责：把各章节生成数据（ChXX*.lua，由 Tools/StoryTxtConverter 从 story/*.txt
--   生成，禁止手改）挂载到 StoryRunner 的附加数据源。同章可拆多个数据文件
--   （开场/出租屋/楼道…），按表顺序挂载。
--   GameApp 在 StoryRunner.New 之前 require 本文件（与 YinYangStoryCommands
--   同一时机约定），静态注册表在 runner 创建时自动合并。
-- 章节/模块缺失（未生成）只告警不报错：本管线按章节渐进导入。
-- ============================================================================

local StoryRunner = require("Core/StoryRunner")

local StoryRegistry = require("Data/StoryRegistry")
local ChapterOneRelease = require("Data/ChapterOneRelease")
local Ch01ExplorationFlowIntegration = require("Data/Ch01ExplorationFlowIntegration")

-- 章节 → 数据模块列表（新增：先跑转换工具生成数据，再把模块名加到这里）
local CHAPTER_MODULES = {
    ch01 = {
        "Ch01StoryData", "Ch01RoomStoryData", "Ch01CorridorStoryData",
        "Ch01NextDayStoryData",
    },
    ch02 = {
        "Ch02RideStoryData", "Ch02CampusStoryData", "Ch02WarehouseStoryData",
    },
    ch03 = {
        "Ch03SafehouseStoryData", "Ch03AlleyStoryData", "Ch03NightStoryData",
    },
    ch04 = {
        "Ch04MorningStoryData", "Ch04LibraryStoryData", "Ch04GardenStoryData",
        "Ch04EveningStoryData",
    },
}

-- 场景 → 探索待命节点（STORY end→EXPLORATION 时据此选择待命节点）
-- 场景键 = 统一规格全名；旧短 ID 由 StoryRegistry.ResolveScene 归一化。
local IDLE_NODES = {
    ch01_rental_room = "ch01_room_idle",
    ch01_apartment_corridor = "ch01_corr_idle",
    ch01_mailbox_landing = "ch01_corr_idle",
    ch01_building_yard = "ch01_yard_idle",
    ch01_abandoned_carport = "ch01_shed_idle",
    ch01_carport_loft = "ch01_loft_idle",
    ch01_safehouse = "ch01_room_idle",            -- 安全屋复用出租屋（无调查物）
    ch01_rental_room_next_day = "ch01_nextday_idle", -- 次日待命（第二幕入口预留）
    ch02_school_campus = "ch02_campus_idle",      -- 市一中校园自由探索待命
    ch02_old_warehouse = "ch02_wh_idle",          -- 旧仓库内部（可选探索区）待命
    ch02_safehouse_night = "ch02_night_idle",     -- 安全屋当晚待命（第三幕入口预留）
    ch03_safehouse_return = "ch03_night_idle",    -- 安全屋深夜待命（第四幕入口）
    ch04_library_archive_room = "ch04_lib_idle",  -- 旧报刊阅览室自由探索待命
    ch04_safehouse_evening = "ch04_night_idle",   -- 安全屋深夜待命（第五幕入口预留）
}

local M = {
    chapters = {},
    entry = {},
}

for chapter, modules in pairs(CHAPTER_MODULES) do
    local visibleModules = ChapterOneRelease.IsHiddenChapter(chapter) and {} or modules
    for _, moduleName in ipairs(visibleModules) do
        local path = "Data/" .. moduleName
        local ok, mod = pcall(require, path)
        if ok and type(mod) == "table" and type(mod.nodes) == "table" then
            if moduleName == "Ch01RoomStoryData" then
                Ch01ExplorationFlowIntegration.ApplyRoom(mod)
            end
            if moduleName == "Ch01CorridorStoryData" then
                require("Data/Ch01LoftIntegration").Apply(mod)
                require("Data/Ch01MailboxIntegration").Apply(mod)
                Ch01ExplorationFlowIntegration.Apply(mod)
            end
            if moduleName == "Ch01NextDayStoryData" then
                ChapterOneRelease.Apply(mod)
            end
            StoryRunner.RegisterDataSource(mod)
            if not M.entry[chapter] and mod.ENTRY_NODE then
                M.entry[chapter] = mod.ENTRY_NODE
            end
            local found = false
            for _, c in ipairs(M.chapters) do
                if c == chapter then
                    found = true
                    break
                end
            end
            if not found then
                M.chapters[#M.chapters + 1] = chapter
            end
            print("[OfficialStory] 挂载章节数据: " .. path
                .. "（入口 " .. tostring(mod.ENTRY_NODE) .. "）")
        else
            print("[OfficialStory][WARN] 章节数据缺失: " .. path
                .. "（先运行 Tools/StoryTxtConverter 生成）")
        end
    end
end

--- 指定章节的入口节点（无该章节返回 nil）
---@param chapter string
---@return string|nil
function M.GetEntryNode(chapter)
    return M.entry[chapter]
end

--- 按当前场景解析探索待命节点（无标记/未知场景返回 nil → 调用方回退测试待命节点）
---@param session GameSession
---@return string|nil
function M.ResolveIdleNode(session)
    if not session then
        return nil
    end
    -- GameSession 的运行时 flag 扩展由会话模块动态挂载，当前 EmmyLua 声明未收录。
    local runtimeSession = session --[[@as any]]
    local scene = StoryRegistry.ResolveScene(runtimeSession:GetFlagValue("current_scene"))
    if type(scene) ~= "string" then
        return nil
    end
    if scene == "ch01_abandoned_carport" and not runtimeSession:GetFlag("ch01_ladder_broken") then
        return "ch01_shed_wait_ladder"
    end
    if IDLE_NODES[scene] == "ch01_room_idle" and runtimeSession:GetFlag("ch01_room_choice_done") then
        return "ch01_room_quiet"
    end
    return IDLE_NODES[scene]
end

return M
