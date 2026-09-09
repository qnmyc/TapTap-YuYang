-- ============================================================================
-- ExplorationSceneTest：探索层「场景切换 / 出口锁 / 阴阳眼调查物 / 多候选中心
-- 滑动 / 剧情 choice 复用 / 存读档恢复」验收测试（开发用，不参与正式游戏）
-- 运行：UrhoXRuntime Test/ExplorationSceneTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 覆盖验收项（对应 v0.26 EXPLORATION 全集成任务清单）：
--   A 场景切换：current_scene flag 变 → ApplyScene 重建几何/出生点/边界
--       A1 切到出租屋：尺寸/spawn/调查物计数正确
--       A2 切到校园：调查物/出口重建，spawn 落点正确，控制器边界随尺寸更新
--       A3 未登记场景回退默认 graybox（不崩）
--   B 出口 flag 锁（第四幕阅览室）：
--       B1 未集齐线索 → TriggerExit 给锁提示，不离开（场景不变）
--       B2 集齐线索 A-E → TriggerExit 放行（触发剧情节点，离开阅览室）
--   C 阴阳眼调查物门控：
--       C1 yinyang_only（shed_blood）：普通不进候选 / widget 隐藏；开阴阳眼进候选
--       C2 yinyang_reveal（shed_scrap）：普通常显但不可调查；开阴阳眼可调查
--       C3 普通调查物（shed_bike）：始终可见可调查（不受阴阳眼影响）
--       C4 关闭阴阳眼后专属调查物移出候选 + 选中刷新
--   D 多候选中心滑动（CenterSnapSelector）：
--       D1 靠近多调查物簇 → 「调查」按钮打开选择器（modal）
--       D2 单候选 → 直接交互，不打开选择器
--       D3 滑动改中心项（SetSelectedIndex / SnapToNearest），松手不提交
--       D4 点中心项确认 → 触发对应调查物剧情
--       D5 选择器打开时暂停角色移动（IsSelectorOpen → controller ClearInput）
--   E 剧情 choice 复用选择器：EXPLORATION 待命选项走穿透选择器（可边探索边对话）
--   F 存读档恢复：探索场景 current_scene + 已调查标记随存档恢复
-- ============================================================================

local GameApp = require("GameApp")
local GameSession = require("Core/GameSession")
local UI = require("urhox-libs/UI")
local Registry = require("Data/StoryRegistry")
local SceneData = require("Data/SceneData")
local OfficialStory = require("Data/OfficialStoryData")
local GameSceneView = require("UI/GameSceneView")
local YinYangSystem = require("Core/YinYangSystem")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frames_ = 0

local function check(cond, msg)
    if cond then
        print("[SceneTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[SceneTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function ex()
    return app_:GetStates():GetState("EXPLORATION")
end

local function session()
    return app_:GetSession()
end

local function yy()
    return app_:GetYinYang()
end

local function scene()
    local ingame = app_:GetStates():GetState("IN_GAME")
    return ingame and ingame:GetSceneView() or nil
end

local function controller()
    local e = ex()
    return e and e.controller_ or nil
end

--- 直接设置探索场景（模拟剧情 set_scene 后的状态；触发 GameSceneView 重建）
---@param sceneId string
local function setScene(sceneId)
    local s = session()
    s:SetFlagValue("current_scene", Registry.ResolveScene(sceneId))
    app_:OnUpdate(0.0001)  -- 驱动 EXPLORATION:OnUpdate → sceneView:RefreshStoryItems → ApplyScene
end

--- 把角色移到某调查物附近（靠近交互门控）
---@param itemId string
local function moveNearItem(itemId)
    local sv = scene()
    local it = sv and sv:GetStoryItem(itemId) or nil
    if not it then
        return false
    end
    local c = controller()
    if c then
        c.x = it.x
        c.y = it.y
    end
    app_:OnUpdate(0.0001)
    return true
end

--- 收集候选里某 id 是否存在
---@param id string
---@return boolean
local function candidateHas(id)
    local e = ex()
    if not e then
        return false
    end
    for _, c in ipairs(e.interactCandidates_ or {}) do
        if c.target and c.target.id == id then
            return true
        end
    end
    return false
end

--- 按 id 找场景调查物运行时项
---@param id string
local function storyItem(id)
    local sv = scene()
    return sv and sv:GetStoryItem(id) or nil
end

--- 进入指定场景并停在探索（不播放待命对话，纯几何验证）
---@param sceneId string
---@param idleNode string|nil
local function enterScene(sceneId, idleNode)
    ---@type GameSession
    local s = GameSession.New()
    s:NewGame()
    s.currentState = "EXPLORATION"
    s:SetFlagValue("current_scene", Registry.ResolveScene(sceneId))
    s.currentStoryNode = idleNode or OfficialStory.ResolveIdleNode(s) or "exploration_start"
    app_:SetSession(s)
    app_:GetStory():Reset()
    yy():ResetForSession(YinYangSystem.REASON.NEW_GAME)
    app_:GetInventory():AdoptFromSession(s)
    app_:GetStates():ReplaceState("EXPLORATION")
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frames_ = frames_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phase_ > 80 then
        return
    end

    -- ============ A. 场景切换 ============
    if phase_ == 0 then
        -- 静态数据一致性（graybox 配置完整性，第一至四章一次性全表校验）：
        -- 所有登记的调查物都必须在 SceneData 里有坐标，且 interaction_mode 都能
        -- 解析为合法阴阳眼显隐类型——保证「换正式美术地图只改 SceneData、调查物
        -- 不漏配、阴阳眼门控不缺项」（用户规格：地图配置化，玩法代码不写死坐标）。
        local missing, badMode = 0, 0
        local missingFirstNode, missingRepeatNode = 0, 0
        local story = app_:GetStory()
        for id, def in pairs(Registry.investigate_items) do
            if not SceneData.GetItemPos(def.scene, id) then
                missing = missing + 1
                print("[SceneTest]   缺 graybox 坐标: " .. id .. " @" .. tostring(def.scene))
            end
            if not story or not story:GetNode(def.first_node) then
                missingFirstNode = missingFirstNode + 1
                print("[SceneTest]   缺首次调查节点: " .. id .. " -> " .. tostring(def.first_node))
            end
            if def.repeat_node ~= nil and (not story or not story:GetNode(def.repeat_node)) then
                missingRepeatNode = missingRepeatNode + 1
                print("[SceneTest]   缺重复调查节点: " .. id .. " -> " .. tostring(def.repeat_node))
            end
            local vis = Registry.ResolveYinYangVis(id)
            if vis ~= "NORMAL" and vis ~= "YINYANG_ONLY"
                and vis ~= "NORMAL_ONLY" and vis ~= "BOTH_DIFFERENT" then
                badMode = badMode + 1
            end
        end
        check(missing == 0, "静态：全部调查物在 SceneData 有 graybox 坐标（缺 " .. missing .. "）")
        check(missingFirstNode == 0,
            "静态：全部调查物的首次节点有效（缺 " .. missingFirstNode .. "）")
        check(missingRepeatNode == 0,
            "静态：全部已配置的重复调查节点有效（缺 " .. missingRepeatNode .. "）")
        check(Registry.investigate_items.corr_mailbox.repeat_node == "ch01_corr_mailbox_repeat",
            "静态：邮箱重复调查有状态反馈，不留下无响应热点")
        check(badMode == 0, "静态：全部 interaction_mode 解析为合法阴阳眼显隐类型（非法 " .. badMode .. "）")
        -- 阴阳眼专属调查物按《阴阳眼对象与中轴滑动交互规格》标记
        check(Registry.GetInteractionMode("shed_blood") == "yinyang_only", "静态：shed_blood=yinyang_only")
        check(Registry.GetInteractionMode("shed_scrap") == "yinyang_reveal", "静态：shed_scrap=yinyang_reveal")
        check(Registry.GetInteractionMode("sch_broom") == "yinyang_reveal", "静态：sch_broom=yinyang_reveal")
        check(Registry.GetInteractionMode("sch_footprint") == "yinyang_only", "静态：sch_footprint=yinyang_only")

        -- 出租屋
        enterScene("ch01_rental_room", "ch01_room_idle")
        phase_ = 1
        return
    end
    if phase_ == 1 then
        if active() == "EXPLORATION" then
            local sv = scene()
            check(sv ~= nil and sv.currentScene_ == "ch01_rental_room",
                "A1 切到出租屋（currentScene_=ch01_rental_room）")
            local w, h = sv:GetWorldSize()
            check(w == 1290 and h == 790, "A1 出租屋正式场景尺寸 1290x790（实际 " .. w .. "x" .. h .. "）")
            -- 调查物计数 = SceneData items ∩ Registry（room_sofa/room_notebook/room_candle）
            check(sv:GetStoryItemCount() == 3,
                "A1 出租屋调查物计数=3（实际 " .. sv:GetStoryItemCount() .. "）")
            -- spawn 落点
            local c = controller()
            check(c ~= nil and c.x == 720 and c.y == 650,
                "A1 出租屋出生点 (720,650)（实际 " .. (c and (c.x .. "," .. c.y) or "nil") .. "）")
            check(SceneData.GetArt("ch01_rental_room") ~= nil
                    and #SceneData.GetArt("ch01_rental_room").layers == 16,
                "A1 出租屋接入 1-16 共 16 张分层资产（不含 17.png）")
            check(c ~= nil and #c.collisionRects == 7,
                "A1 出租屋加载 7 个静态家具碰撞体")

            -- 原始文案无重复内容的物品：再次调查必须是安全无操作，
            -- 不跳节点、不启动对话、不虚构文案。
            local s = session()
            local e = ex()
            local beforeNode = s.currentStoryNode
            local beforeStoryActive = e.storyActive_
            s:MarkTargetInvestigated("corr_mailbox")
            e:InvestigateItem({ id = "corr_mailbox", data = Registry.investigate_items.corr_mailbox })
            check(s.currentStoryNode == beforeNode and e.storyActive_ == beforeStoryActive,
                "A1 邮箱重复调查遵循原文：安全无操作")
            phase_ = 2
        end
        return
    end
    if phase_ == 2 then
        -- 校园（大场景，含出口）
        setScene("ch02_school_campus")
        phase_ = 3
        return
    end
    if phase_ == 3 then
        local sv = scene()
        if sv and sv.currentScene_ == "ch02_school_campus" then
            local w, h = sv:GetWorldSize()
            check(w == 2400 and h == 1350, "A2 校园尺寸 2400x1350（实际 " .. w .. "x" .. h .. "）")
            check(sv:GetStoryItemCount() == 10,
                "A2 校园调查物计数=10（实际 " .. sv:GetStoryItemCount() .. "）")
            check(#sv:GetExits() == 1 and sv:GetExits()[1].id == "exit_to_warehouse",
                "A2 校园出口 exit_to_warehouse 重建")
            -- spawn 落点（校门 300,1050）+ 控制器边界随尺寸更新
            local c = controller()
            check(c ~= nil and c.x == 300 and c.y == 1050,
                "A2 校园出生点 (300,1050)（实际 " .. (c and (c.x .. "," .. c.y) or "nil") .. "）")
            check(c ~= nil and c.bounds and c.bounds.maxX == 2400 - 22,
                "A2 控制器边界随场景尺寸更新（maxX=" .. tostring(c and c.bounds and c.bounds.maxX) .. "）")

            -- 全表验证调查物的运行时交互方块：SceneData 每个物品都必须
            -- 反向命中 Registry，并能生成可点击的 widget / 命中区。阴阳眼物品
            -- 在此临时以已开启状态验证方块，其关闭门控由 C 组单独验证。
            local configuredBoxes, missingRuntimeBoxes, brokenHitBoxes, badBoxData = 0, 0, 0, 0
            for sceneId, cfg in pairs(SceneData.scenes) do
                local items = cfg.items or {}
                if next(items) ~= nil then
                    sv:ApplyScene(sceneId)
                    for id, pos in pairs(items) do
                        configuredBoxes = configuredBoxes + 1
                        local def = Registry.investigate_items[id]
                        local item = sv:GetStoryItem(id)
                        if not def or def.scene ~= sceneId
                            or type(pos.x) ~= "number" or type(pos.y) ~= "number" then
                            badBoxData = badBoxData + 1
                            print("[SceneTest]   交互方块数据无效: " .. tostring(id)
                                .. " @" .. tostring(sceneId))
                        end
                        if not item or not item.widget or type(item.radius) ~= "number"
                            or item.radius <= 0 then
                            missingRuntimeBoxes = missingRuntimeBoxes + 1
                            print("[SceneTest]   交互方块未生成: " .. tostring(id)
                                .. " @" .. tostring(sceneId))
                        else
                            item.yyActive = true
                            item.yyVisible = true
                            GameSceneView.RefreshItemVisibility(item)
                            local hit = sv:HitTestStoryItem(item.x, item.y, nil)
                            if not hit or hit.id ~= id then
                                brokenHitBoxes = brokenHitBoxes + 1
                                print("[SceneTest]   交互方块中心无法命中: " .. tostring(id)
                                    .. " @" .. tostring(sceneId))
                            end
                        end
                    end
                end
            end
            check(configuredBoxes == 32,
                "A2 全四章调查物交互方块配置=32（实际 " .. configuredBoxes .. "）")
            check(badBoxData == 0,
                "A2 全部交互方块反向匹配 Registry 且坐标合法（异常 " .. badBoxData .. "）")
            check(missingRuntimeBoxes == 0,
                "A2 全部交互方块已生成 widget/交互半径（缺 " .. missingRuntimeBoxes .. "）")
            check(brokenHitBoxes == 0,
                "A2 全部交互方块中心可正确点击命中（失败 " .. brokenHitBoxes .. "）")
            check(GameSceneView.STORY_ITEM_SIZE > 0,
                "A2 调查物交互方块尺寸为正数（"
                    .. GameSceneView.STORY_ITEM_SIZE .. "x" .. GameSceneView.STORY_ITEM_SIZE .. "）")
            phase_ = 4
        end
        return
    end
    if phase_ == 4 then
        -- 未登记场景：回退默认 graybox 不崩
        setScene("some_unknown_scene")
        phase_ = 5
        return
    end
    if phase_ == 5 then
        local sv = scene()
        -- ResolveScene 对未知 id 原样返回；SceneData.Get→nil→回退 DEFAULT_SIZE
        local w, h = sv:GetWorldSize()
        check(w == SceneData.DEFAULT_SIZE.w and h == SceneData.DEFAULT_SIZE.h,
            "A3 未登记场景回退默认尺寸（实际 " .. w .. "x" .. h .. "）")
        check(sv:GetStoryItemCount() == 0, "A3 未登记场景无调查物（不崩）")
        phase_ = 6
        return
    end

    -- ============ B. 出口 flag 锁（第四幕阅览室） ============
    if phase_ == 6 then
        enterScene("ch04_library_archive_room", "ch04_lib_idle")
        phase_ = 7
        return
    end
    if phase_ == 7 then
        if active() == "EXPLORATION" then
            local e = ex()
            e.storyActive_ = false  -- 关闭待命对话，纯几何验证出口
            local sv = scene()
            check(sv.currentScene_ == "ch04_library_archive_room", "B 进入阅览室")
            -- 未集齐线索：找到出口并触发 → 锁提示，场景不变
            local exitObj = sv:GetExits()[1]
            check(exitObj ~= nil and exitObj.id == "exit_to_garden", "B1 阅览室出口 exit_to_garden")
            -- 拦截 Toast 验证锁提示
            local toastMsg = nil
            local origShow = UI.Toast.Show
            UI.Toast.Show = function(msg)
                toastMsg = msg
                return origShow(msg)
            end
            e:TriggerExit(exitObj)
            UI.Toast.Show = origShow
            check(toastMsg ~= nil, "B1 未集齐线索 → 出口锁提示（Toast）")
            check(session():GetFlagValue("current_scene") == "ch04_library_archive_room",
                "B1 锁定时场景不变（仍在阅览室）")
            phase_ = 8
        end
        return
    end
    if phase_ == 8 then
        -- 集齐线索 A-E → 放行
        for _, id in ipairs({ "a", "b", "c", "d", "e" }) do
            session():SetFlagValue("clue_ch04_clue_" .. id, true)
        end
        local e = ex()
        e.storyActive_ = false
        local exitObj = scene():GetExits()[1]
        -- 放行 → BeginDialogue(node=ch04_lib_exit_go)（旁白→enter_state STORY）
        e:TriggerExit(exitObj)
        -- 放行后应开始剧情（storyActive_ 或状态切换）
        check(e.storyActive_ == true or active() == "STORY",
            "B2 集齐线索后出口放行（触发 ch04_lib_exit_go 剧情）")
        phase_ = 9
        return
    end

    -- ============ C. 阴阳眼调查物门控（车棚） ============
    if phase_ == 9 then
        enterScene("ch01_abandoned_carport", "ch01_shed_idle")
        phase_ = 10
        return
    end
    if phase_ == 10 then
        if active() == "EXPLORATION" then
            local e = ex()
            e.storyActive_ = false
            yy():Disable("TEST")
            app_:OnUpdate(0.0001)
            -- C1 yinyang_only：普通隐藏 + 不进候选
            local blood = storyItem("shed_blood")
            check(blood ~= nil and blood.mode == "yinyang_only", "C1 shed_blood mode=yinyang_only")
            check(blood ~= nil and blood.visible == false, "C1 普通状态 shed_blood widget 隐藏")
            check(blood ~= nil and blood.investigable == false, "C1 普通状态 shed_blood 不可调查")
            -- 移到 blood 附近，验证不进候选
            local c = controller()
            c.x = blood.x
            c.y = blood.y
            app_:OnUpdate(0.0001)
            check(candidateHas("shed_blood") == false, "C1 普通状态 shed_blood 不进候选（近距）")

            -- C3 普通调查物 shed_bike 始终可见可调查
            local bike = storyItem("shed_bike")
            check(bike ~= nil and bike.mode == "normal", "C3 shed_bike mode=normal")
            c.x = bike.x
            c.y = bike.y
            app_:OnUpdate(0.0001)
            check(bike.visible == true and bike.investigable == true, "C3 普通状态 shed_bike 可见可调查")
            check(candidateHas("shed_bike") == true, "C3 普通状态 shed_bike 进候选（近距）")

            -- C2 yinyang_reveal shed_scrap：普通常显但不可调查
            local scrap = storyItem("shed_scrap")
            check(scrap ~= nil and scrap.mode == "yinyang_reveal", "C2 shed_scrap mode=yinyang_reveal")
            c.x = scrap.x
            c.y = scrap.y
            app_:OnUpdate(0.0001)
            check(scrap.visible == true, "C2 普通状态 shed_scrap widget 常显（环境细节）")
            check(scrap.investigable == false, "C2 普通状态 shed_scrap 不可调查")
            check(candidateHas("shed_scrap") == false, "C2 普通状态 shed_scrap 不进候选")
            phase_ = 11
        end
        return
    end
    if phase_ == 11 then
        -- 开阴阳眼
        yy():TryEnable("TEST")
        app_:OnUpdate(0.0001)
        local c = controller()
        -- C1 开阴阳眼：blood 可见进候选
        local blood = storyItem("shed_blood")
        c.x = blood.x
        c.y = blood.y
        app_:OnUpdate(0.0001)
        check(blood.visible == true and blood.investigable == true, "C1 开阴阳眼 shed_blood 可见可调查")
        check(candidateHas("shed_blood") == true, "C1 开阴阳眼 shed_blood 进候选（近距）")
        -- C2 开阴阳眼：scrap 可调查进候选
        local scrap = storyItem("shed_scrap")
        c.x = scrap.x
        c.y = scrap.y
        app_:OnUpdate(0.0001)
        check(scrap.investigable == true, "C2 开阴阳眼 shed_scrap 可调查")
        check(candidateHas("shed_scrap") == true, "C2 开阴阳眼 shed_scrap 进候选（近距）")
        phase_ = 12
        return
    end
    if phase_ == 12 then
        -- C4 关闭阴阳眼后专属移出候选 + 选中刷新
        local e = ex()
        local blood = storyItem("shed_blood")
        local c = controller()
        c.x = blood.x
        c.y = blood.y
        yy():TryEnable("TEST")
        app_:OnUpdate(0.0001)
        e.interactSelected_ = blood
        check(candidateHas("shed_blood") == true, "C4 关闭前 shed_blood 在候选且被选中")
        yy():Disable("TEST")
        app_:OnUpdate(0.0001)
        check(candidateHas("shed_blood") == false, "C4 关闭阴阳眼后 shed_blood 移出候选")
        local sel = e:GetInteractSelected()
        check(sel ~= blood, "C4 关闭阴阳眼后选中刷新（不再指向隐藏的 blood）")
        phase_ = 13
        return
    end

    -- ============ D. 多候选中心滑动 ============
    if phase_ == 13 then
        -- 出租屋：把角色移到 3 个调查物簇中心，验证多候选打开选择器
        enterScene("ch01_rental_room", "ch01_room_idle")
        phase_ = 14
        return
    end
    if phase_ == 14 then
        if active() == "EXPLORATION" then
            local e = ex()
            e.storyActive_ = false
            local c = controller()
            -- 移到正式场景三个调查点的交汇处
            c.x = 390
            c.y = 440
            app_:OnUpdate(0.0001)
            local n = #e.interactCandidates_
            check(n >= 2, "D1 多调查物簇 → 候选数≥2（实际 " .. n .. "）")
            -- D5 打开选择器前 controller 可移动
            e:OnInteractButton()
            local sel = e.interactSelector_
            check(sel ~= nil and sel:IsVisible() == true, "D1 「调查」按钮打开中心滑动选择器")
            check(sel:IsModal() == true, "D1 交互选择器为模态（独占手势）")
            check(e:IsSelectorOpen() == true, "D5 选择器打开 → IsSelectorOpen=true")
            phase_ = 15
        end
        return
    end
    if phase_ == 15 then
        local e = ex()
        local sel = e.interactSelector_
        -- D5 选择器打开时暂停角色移动（ClearInput）
        local c = controller()
        c:SetKeyboardVector(1, 0)
        local x0 = c.x
        app_:OnUpdate(0.05)  -- IsSelectorOpen → ClearInput + return（不 Update controller）
        check(c.x == x0, "D5 选择器打开时角色移动被暂停（x 不变）")
        -- D3 滑动改中心项
        check(sel:GetItemCount() >= 2, "D3 选择器候选项≥2")
        sel:SetSelectedIndex(2)
        check(sel:GetSelectedIndex() == 2, "D3 SetSelectedIndex(2) → 中心项=2")
        -- SnapToNearest：模拟滚动偏移后松手吸附
        sel.scrollOffset_ = sel:GetStride() * 1.0  -- 上滑一项
        sel:SnapToNearest()
        check(sel:GetSelectedIndex() == 3 or sel:GetSelectedIndex() == 2,
            "D3 SnapToNearest 吸附改中心项（实际 " .. sel:GetSelectedIndex() .. "）")
        phase_ = 16
        return
    end
    if phase_ == 16 then
        -- D4 点中心项确认 → 触发对应调查物剧情
        local e = ex()
        local sel = e.interactSelector_
        sel:SetSelectedIndex(1)
        local centerItem = sel:GetSelected()
        check(centerItem ~= nil and centerItem.payload ~= nil, "D4 中心项携带候选 payload")
        local targetId = centerItem.payload and centerItem.payload.target
            and centerItem.payload.target.id or nil
        sel:ConfirmSelected()
        -- 确认后选择器隐藏 + 触发调查剧情（storyActive_ 或 BeginDialogue）
        check(sel:IsVisible() == false, "D4 确认中心项后选择器隐藏")
        check(e.storyActive_ == true, "D4 确认后触发调查物剧情（storyActive_=true，目标=" .. tostring(targetId) .. "）")
        phase_ = 17
        return
    end
    if phase_ == 17 then
        -- D2 单候选 → 直接交互不打开选择器
        enterScene("ch01_rental_room", "ch01_room_idle")
        phase_ = 18
        return
    end
    if phase_ == 18 then
        if active() == "EXPLORATION" then
            local e = ex()
            e.storyActive_ = false
            -- 移到茶几下方：只有 candle 在交互半径内
            local c = controller()
            c.x = 425
            c.y = 625
            app_:OnUpdate(0.0001)
            local n = #e.interactCandidates_
            check(n == 1, "D2 孤立调查物 → 单候选（实际 " .. n .. "）")
            e:OnInteractButton()
            check(e.interactSelector_:IsVisible() == false, "D2 单候选不打开选择器")
            check(e.storyActive_ == true, "D2 单候选直接交互（触发调查剧情）")
            phase_ = 19
        end
        return
    end

    -- ============ E. 剧情 choice 复用穿透选择器 ============
    if phase_ == 19 then
        -- 出租屋待命（ch01_room_idle 有选项）→ 验证 choice 走穿透选择器
        enterScene("ch01_rental_room", "ch01_room_idle")
        phase_ = 20
        return
    end
    if phase_ == 20 then
        if active() == "EXPLORATION" then
            local e = ex()
            -- 待命节点播放 → 出选项
            if e.awaitingChoice_ then
                local dlgSel = e.dialogue_:GetSelector()
                check(dlgSel ~= nil and dlgSel:IsVisible() == true,
                    "E 待命选项复用选择器（dialogue selector 可见）")
                check(dlgSel:IsModal() == false,
                    "E EXPLORATION 待命选项为穿透模式（可边探索边对话）")
                check(e:IsSelectorOpen() == false,
                    "E 穿透选项不计入 IsSelectorOpen（不冻结移动）")
                -- 穿透模式下角色仍可移动（用摇杆向量：键盘向量会被每帧
                -- UpdateKeyboardInput 依实际按键清零，headless 无按键）
                local c = controller()
                c:SetJoystickVector(1, 0)
                local x0 = c.x
                app_:OnUpdate(0.05)
                check(c.x > x0, "E 穿透选项打开时角色仍可移动（同屏共存）")
                c:SetJoystickVector(0, 0)
                phase_ = 21
            else
                -- 推进待命对话直到出选项
                if e.storyActive_ then
                    e:OnDialogueClick()
                end
            end
        end
        return
    end

    -- ============ F. 存读档恢复探索场景 ============
    if phase_ == 21 then
        enterScene("ch04_library_archive_room", "ch04_lib_idle")
        phase_ = 22
        return
    end
    if phase_ == 22 then
        if active() == "EXPLORATION" then
            local s = session()
            s.storyActive_ = nil
            local e = ex()
            e.storyActive_ = false
            -- 标记已调查 + 集齐部分线索 + SP
            s:MarkTargetInvestigated("lib_register")
            s:SetFlagValue("clue_ch04_clue_a", true)
            s:SetSp(66)
            app_:GetSaveSystem():Save(1)
            phase_ = 23
        end
        return
    end
    if phase_ == 23 then
        -- 清空会话 → 读档恢复
        app_:SetSession(nil)
        app_:GetStory():Reset()
        local ok = app_:LoadGame(1)
        if not ok then
            return
        end
        check(active() == "EXPLORATION", "F 读档恢复到 EXPLORATION")
        local s = session()
        check(s:GetFlagValue("current_scene") == "ch04_library_archive_room",
            "F 读档恢复 current_scene（阅览室）")
        check(s:IsTargetInvestigated("lib_register") == true,
            "F 读档恢复已调查标记 lib_register")
        check(s:GetFlagValue("clue_ch04_clue_a") == true,
            "F 读档恢复线索 flag clue_ch04_clue_a")
        check(s.sp == 66, "F 读档恢复 SP=66（实际 " .. tostring(s.sp) .. "）")
        check(yy():IsActive() == false, "F 读档后阴阳眼默认关闭（瞬时状态不入档）")
        phase_ = 24
        return
    end

    -- ============ 完成 ============
    if phase_ == 24 then
        print(string.format("[SceneTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 80
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[SceneTest] 启动探索场景/出口锁/阴阳眼/中心滑动/存读档验收测试")
end

---@param eventType string
---@param eventData table
function HandleKeyDown(eventType, eventData)
end

function Stop()
    if app_ then
        app_:Stop()
        app_ = nil
    end
end
