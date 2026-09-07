-- ============================================================================
-- FormalStoryCommands：正式剧情占位指令（通过 StoryRunner.RegisterCommand 接入）
-- 职责：为规范化剧情 TXT 转换出的指令提供运行时实现。本轮全部为占位行为
--   （toast + flag），正式系统（线索/世界观/安全屋/战斗）接入后只改这里，
--   剧情数据不变（正式接口保留）。与 YinYangStoryCommands 同一机制：
--   GameApp 在 StoryRunner.New 之前 require，静态注册表创建时自动合并。
--
-- 已注册命令（全部非阻塞，不卡剧情推进）：
--   give_clue    { clue_id, title, action=add/update }  线索获得/更新（占位）
--   unlock_lore  { lore_id, title }                     世界观解锁（占位）
--   give_item    { item_id, count? }                    获得剧情物品（背包正式入口）
--   safehouse    { action=meditate/use_item/save/interrogate/rest } 安全屋
--                （meditate=SP 即时回满可配置；save=打开 SAVE_LOAD(SAVE) 界面；
--                  use_item/interrogate=占位接口）
--   set_scene    { scene }                              探索场景标记（规格全名）
--   auto_reload  {}                                     死亡回退检查点
--   battle_stub  { battle_id, result=win/lose }         战斗（占位接口）
-- 副作用：require 本模块时把 StoryRegistry.items 注册进背包模型（正式剧情物品）。
-- ============================================================================

local StoryRunner = require("Core/StoryRunner")
local StoryRegistry = require("Data/StoryRegistry")
local InventoryModel = require("Core/InventoryModel")
local UI = require("urhox-libs/UI")

-- 正式剧情物品定义注册（烧焦的纸角等关键物品；测试物品仍由 TestItemData 注册）
for itemId, def in pairs(StoryRegistry.items or {}) do
    local itemDef = {
        item_id = itemId,
        name = def.name,
        description = def.description,
        icon = def.icon,
        max_stack = def.max_stack,
        category = def.category,
        usable = def.usable,
        droppable = def.droppable,
        story_flags = def.story_flags,
    }
    InventoryModel.RegisterDefinition(itemDef)
end
print("[FormalStory] 已注册正式剧情物品定义")

local function showToast(text)
    if UI and UI.Toast and UI.Toast.Show then
        UI.Toast.Show(text, { duration = 2.5, variant = "info" })
    end
    print("[FormalStory] " .. text)
end

local function setFlag(runner, key, value)
    local session = runner.app and runner.app:GetSession()
    if session and key then
        session:SetFlagValue(key, value ~= false)
    end
end

-- give_clue { clue_id, title, action }
-- 占位：toast 提示 + flag「clue_<clue_id>」。线索系统接入后改由该系统消费。
StoryRunner.RegisterCommand("give_clue", function(runner, cmd)
    local title = cmd.title or cmd.clue_id or "未知线索"
    local action = cmd.action or "add"
    if action == "update" then
        showToast("线索更新：" .. title)
    else
        showToast("获得线索：" .. title)
    end
    if cmd.clue_id then
        setFlag(runner, "clue_" .. cmd.clue_id, true)
    end
    return nil -- 非阻塞
end)

-- unlock_lore { lore_id, title }
-- 占位：toast 提示 + flag「lore_<lore_id>」。世界观系统接入后替换。
StoryRunner.RegisterCommand("unlock_lore", function(runner, cmd)
    local title = cmd.title or cmd.lore_id or "未知条目"
    showToast("世界观解锁：" .. title)
    if cmd.lore_id then
        setFlag(runner, "lore_" .. cmd.lore_id, true)
    end
    return nil -- 非阻塞
end)

-- safehouse { action }
-- 打坐恢复 = SP 回满（实际效果：文案「灵力完全恢复」对应数值层 SP）；恢复方式
-- 走 SAFEHOUSE_CONFIG 配置（本轮 instant_full 即时回满；未来可改 timed/演出）。
-- save = 打开现有存读档界面（PushState SAVE_LOAD mode=SAVE，覆盖层关闭 PopState
-- 回剧情，复用已验证链路）；use_item / interrogate = 占位接口（正式系统后替换）。
local SAFEHOUSE_CONFIG = {
    -- meditate 恢复模式：instant_full = 即时回满（数值层 SP 立即 =maxSp，决策1）
    meditate_mode = "instant_full",
    -- 决策1「10 秒演出 + 即时数值」：SP 立即置满（instant_full 数值层不变），
    -- 另留一段不阻塞剧情的 10 秒打坐演出表现。演出接口预留（本轮只标注不实现）：
    -- 正式演出接入后读 meditate_presentation_sec 播放渐亮/蓝条上涨/暗角消退动画。
    meditate_presentation_sec = 10,
    meditate_presentation_reserved = true,
}
StoryRunner.RegisterCommand("safehouse", function(runner, cmd)
    local action = cmd.action or "rest"
    local app = runner.app
    if action == "meditate" then
        if SAFEHOUSE_CONFIG.meditate_mode == "instant_full" then
            local session = app and app:GetSession()
            if session then
                session:SetSp(session.maxSp)
                print("[FormalStory] 安全屋·打坐恢复：SP → " .. tostring(session.sp))
            end
            showToast("打坐恢复：灵力已回满")
        end
        return nil -- 非阻塞
    end
    if action == "save" then
        -- 打开现有存读档界面（SAVE 模式）：覆盖层状态，关闭后 PopState 回剧情。
        -- 存档点数据由剧情指令 checkpoint 在数据侧负责（本指令只开界面）。
        local states = app and app:GetStates()
        if states then
            print("[FormalStory] 安全屋·存档 → 打开 SAVE_LOAD(SAVE)")
            states:PushState("SAVE_LOAD", { mode = "SAVE" })
        else
            showToast("安全屋·存档（状态栈不可用）")
        end
        return nil -- 非阻塞
    end
    local actionTexts = {
        use_item = "使用道具",
        interrogate = "审讯鬼物残片",
        rest = "直接休息",
    }
    showToast("安全屋·" .. (actionTexts[action] or ("未知动作: " .. tostring(action))) .. "（占位）")
    return nil -- 非阻塞
end)

-- give_item { item_id, count?, sp_cost? }
-- 获得剧情物品：走 GameApp:AddItem 统一入口（InventoryModel + Toast 反馈）。
-- 物品定义来自 StoryRegistry.items（require 本模块时已注册进背包模型）。
-- sp_cost（决策5）：取走该物品消耗的灵力（SP）。SP 不足则不发放、toast「灵力不足」、
--   非阻塞继续（不编写额外失败剧情）；充足则先扣 SP 再发放。数值层 SP 唯一资源。
StoryRunner.RegisterCommand("give_item", function(runner, cmd)
    local app = runner.app
    if app and cmd.item_id then
        local spCost = tonumber(cmd.sp_cost)
        if spCost and spCost > 0 then
            local session = app:GetSession()
            if session and session.sp < spCost then
                showToast("灵力不足，无法取走（需要 " .. tostring(spCost) .. " 点灵力）")
                print("[FormalStory] give_item " .. tostring(cmd.item_id)
                    .. " 灵力不足（sp=" .. tostring(session.sp) .. " < " .. tostring(spCost)
                    .. "）→ 不发放")
                return nil -- 非阻塞：不发放，继续剧情（无额外失败剧情）
            end
            if session then
                session:SetSp(session.sp - spCost)
                print("[FormalStory] give_item sp_cost 扣除 " .. tostring(spCost)
                    .. " → SP=" .. tostring(session.sp))
            end
        end
        local ok = app:AddItem(cmd.item_id, cmd.count or 1)
        print("[FormalStory] give_item " .. tostring(cmd.item_id)
            .. " → " .. tostring(ok))
    end
    return nil -- 非阻塞
end)

-- set_scene { scene }
-- 切换当前探索场景标记（flag current_scene，统一规格全名；旧短 ID 自动归一化）。
-- GameSceneView 按它显隐调查物品，STORY end→EXPLORATION 时按它解析待命节点
-- （OfficialStoryData.ResolveIdleNode）。
StoryRunner.RegisterCommand("set_scene", function(runner, cmd)
    local session = runner.app and runner.app:GetSession()
    if session and cmd.scene then
        local scene = StoryRegistry.ResolveScene(cmd.scene)
        session:SetFlagValue("current_scene", scene)
        print("[FormalStory] set_scene → " .. tostring(scene))
    end
    return nil -- 非阻塞
end)

-- auto_reload {}
-- 失败回退：读 auto 检查点存档，回到「进入选择前的安全完成点」（失败恢复语义
-- 复用现有 SaveSystem；玩家死亡不额外惩罚）。无 auto 存档时提示并继续。
StoryRunner.RegisterCommand("auto_reload", function(runner, cmd)
    local app = runner.app
    local save = app and app.GetSaveSystem and app:GetSaveSystem()
    if save then
        local info = save:GetSlotInfo("auto")
        if info and info.exists then
            local ok, err = app:LoadGame("auto")
            print("[FormalStory] auto_reload → LoadGame(auto) ok=" .. tostring(ok)
                .. (err and ("（" .. err .. "）") or ""))
            if ok then
                showToast("……你被拉回了刚才的时刻")
                -- 🔴 LoadGame 会重建状态层并经 ResumeFromSession 恢复剧情。
                -- 这里必须返回阻塞事件终止旧执行循环（返回 nil 会让旧循环用新
                -- 会话继续跑后续指令造成重复结算）。恢复点可能是 line/choices/
                -- phone…：直接返回 runner 恢复后的真实事件（ResumeFromSession
                -- 的 lastEvent_），宿主 ApplyEvent 幂等重放无副作用。同时屏蔽旧
                -- 实例返回后的最后一次 SyncToSession；合法输入入口会解除屏蔽。
                runner.suppressSync_ = true
                return runner:GetEvent() or { type = "line" }
            end
        else
            print("[FormalStory][WARN] auto_reload：无 auto 检查点存档")
        end
    end
    showToast("死亡回退失败：无检查点")
    return nil -- 非阻塞
end)

-- battle_stub { battle_id, result }
-- 占位接口：正式战斗系统接入后替换（本轮不实现战斗）。
StoryRunner.RegisterCommand("battle_stub", function(runner, cmd)
    showToast("战斗占位：" .. tostring(cmd.battle_id)
        .. " → " .. tostring(cmd.result or "win"))
    if cmd.battle_id then
        setFlag(runner, "battle_" .. cmd.battle_id, cmd.result or "win")
    end
    -- 现阶段 stub 代表整段车棚战已经结算。把本应在战斗观察/溯魂中依次
    -- 获得的记录写入存档，使战后因果簿保留完整历史。正式战斗上线后改为
    -- 各回合触发点逐条 give_clue，并移除本兼容分支。
    if cmd.battle_id == "ch02_wall_climber" and (cmd.result or "win") == "win" then
        local battleDef = StoryRegistry.battle_data and StoryRegistry.battle_data.ch02_wall_climber
        setFlag(runner, "clue_spine_root_pattern", true)
        if battleDef then
            for _, clue in ipairs(battleDef.observation_clues or {}) do
                setFlag(runner, "clue_" .. clue.id, true)
            end
            for _, clue in ipairs(battleDef.soul_trace_clues or {}) do
                setFlag(runner, "clue_" .. clue.id, true)
            end
        end
        showToast("战斗记录已写入因果簿：观察 4 条，溯魂 4 段")
    end
    return nil -- 非阻塞
end)

return {}
