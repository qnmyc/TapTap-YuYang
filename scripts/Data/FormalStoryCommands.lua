-- ============================================================================
-- FormalStoryCommands：正式剧情指令（通过 StoryRunner.RegisterCommand 接入）
-- 职责：为规范化剧情 TXT 转换出的指令提供运行时实现。线索、世界观、安全屋
--   与已登记战斗走正式逻辑；尚未开发的接口继续保留明确占位，
--   剧情数据不变（正式接口保留）。与 YinYangStoryCommands 同一机制：
--   GameApp 在 StoryRunner.New 之前 require，静态注册表创建时自动合并。
--
-- 已注册命令（全部非阻塞，不卡剧情推进）：
--   give_clue    { clue_id, title, action=add/update }  线索获得/更新并收录到线索簿
--   unlock_lore  { lore_id, title }                     世界观解锁并收录到世界观页面
--   give_item    { item_id, count? }                    获得剧情物品（背包正式入口）
--   safehouse    { action=meditate/use_item/save/interrogate_fragment/rest } 安全屋
--                （meditate=SP 即时回满可配置；save=打开 SAVE_LOAD(SAVE) 界面；
--                  interrogate_fragment=第三幕既定残片审讯结算）
--   set_scene    { scene }                              探索场景标记（规格全名）
--   auto_reload  {}                                     死亡回退检查点
--   battle       { battle_id }                          正式战斗入口
--   battle_stub  { battle_id, result=win/lose }         尚未开发章节的兼容占位
-- 副作用：require 本模块时把 StoryRegistry.items 注册进背包模型（正式剧情物品）。
-- ============================================================================

---@type any
local StoryRunner = require("Core/StoryRunner")
local StoryRegistry = require("Data/StoryRegistry")
local BattleData = require("Data/BattleData")
local InventoryModel = require("Core/InventoryModel")
local UI = require("urhox-libs/UI")

-- 正式剧情物品定义注册（烧焦的纸角等关键物品；测试物品仍由 TestItemData 注册）
for itemId, def in pairs(StoryRegistry.items or {}) do
    local itemDef = {
        item_id = itemId,
        name = def.name,
        description = def.description,
        icon = def.icon,
        image = def.image,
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
-- 统一获得接口写入会话收录标记，线索页面立即刷新，存档保留进度。
StoryRunner.RegisterCommand("give_clue", function(runner, cmd)
    local title = cmd.title or cmd.clue_id or "未知线索"
    local action = cmd.action or "add"
    if action == "update" then
        showToast("线索更新：" .. title)
    else
        showToast("获得线索：" .. title)
    end
    if cmd.clue_id and runner.app and runner.app.GrantClue then
        runner.app:GrantClue(cmd.clue_id, { title = title, silent = true, source = "story" })
    end
    return nil -- 非阻塞
end)

-- unlock_lore { lore_id, title }
-- 写入稳定 flag「lore_<lore_id>」；世界观页面直接据此解锁对应词条。
StoryRunner.RegisterCommand("unlock_lore", function(runner, cmd)
    local title = cmd.title or cmd.lore_id or "未知条目"
    showToast("已收录至世界观：" .. title)
    if cmd.lore_id then
        setFlag(runner, "lore_" .. cmd.lore_id, true)
    end
    return nil -- 非阻塞
end)

-- safehouse { action }
-- 打坐恢复 = SP 回满（实际效果：文案「灵力完全恢复」对应数值层 SP）；恢复方式
-- 走 SAFEHOUSE_CONFIG 配置（本轮 instant_full 即时回满；未来可改 timed/演出）。
-- save = 打开现有存读档界面（PushState SAVE_LOAD mode=SAVE，覆盖层关闭 PopState
-- 回剧情，复用已验证链路）；use_item = 打开背包；interrogate_fragment 只实现
-- 第三幕规格明确的 15 SP 门槛、残片消耗与剧情标记。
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
    if action == "use_item" then
        local states = app and app:GetStates()
        if states then
            states:PushState("INVENTORY", { source = "safehouse" })
        end
        return nil -- 非阻塞；关闭背包后继续安全屋后的剧情
    end
    if action == "interrogate_fragment" then
        local session = app and app:GetSession()
        local inventory = app and app:GetInventory()
        local spCost = tonumber(cmd.sp_cost) or 15
        local itemId = cmd.item_id or "sealed_wall_climber_fragment"
        local retryNode = cmd.insufficient_node or "ch03_interrogate_choice"
        if not session or session.sp < spCost then
            showToast("灵力不足，审讯需要 " .. tostring(spCost) .. " 点灵力")
            runner:LoadNode(retryNode, 1)
            return nil
        end
        if not inventory or not inventory:HasItem(itemId) then
            showToast("没有可审讯的封存残片")
            runner:LoadNode(retryNode, 1)
            return nil
        end
        session:SetSp(session.sp - spCost)
        inventory:RemoveItem(itemId, 1)
        session:SetFlagValue("ch03_fragment_interrogated", true)
        print("[FormalStory] 安全屋·审讯残片：SP -" .. tostring(spCost)
            .. "，消耗 " .. tostring(itemId))
        return nil
    end
    if action == "rest" then
        local session = app and app:GetSession()
        if session then
            local cleared = session:ClearTemporaryMaxPenalties()
            session:SetHp(session.maxHp)
            session:SetSp(session.maxSp)
            if cleared > 0 then
                showToast("完整休息：生命与灵力恢复，怨念反噬已解除")
            else
                showToast("完整休息：生命与灵力已恢复")
            end
        end
        return nil -- 非阻塞
    end
    local actionTexts = {}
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

-- battle { battle_id }
-- 正式阻塞入口：复用 enter_state 的外层剧情停放/存档协议，BATTLE 完成后
-- ResumeOuterStory 回到战后节点。战斗数据和画面均不写入剧情指令。
local function enterBattle(runner, cmd)
    local battleId = cmd.battle_id
    if not BattleData.Get(battleId) then
        runner:FailStory("未登记正式战斗: " .. tostring(battleId))
        return nil
    end
    return runner:ExecEnterState({
        state = "BATTLE",
        params = { battle_id = battleId },
    })
end

StoryRunner.RegisterCommand("battle", enterBattle)

-- battle_stub { battle_id, result }
-- 第三、四幕尚未纳入本轮战斗范围，继续保留占位；若旧数据仍以 stub 调用已经
-- 登记的第二幕战斗，则自动转发正式入口，避免旧章节缓存绕过战斗系统。
StoryRunner.RegisterCommand("battle_stub", function(runner, cmd)
    if BattleData.Get(cmd.battle_id) then
        return enterBattle(runner, cmd)
    end
    showToast("战斗占位：" .. tostring(cmd.battle_id)
        .. " → " .. tostring(cmd.result or "win"))
    if cmd.battle_id then
        setFlag(runner, "battle_" .. cmd.battle_id, cmd.result or "win")
    end
    return nil -- 非阻塞
end)

return {}
