-- ============================================================================
-- LoreBookTest：世界观数据、剧情解锁、双页翻页与功能菜单覆盖层集成测试。
-- 运行：UrhoXRuntime Test/LoreBookTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
-- ============================================================================

local GameApp = require("GameApp")
local GameSession = require("Core/GameSession")
local LoreBookModel = require("Core/LoreBookModel")
local LoreData = require("Data/LoreBookData")
local Registry = require("Data/StoryRegistry")
local HudView = require("UI/HudView")

local app_ = nil
local phase_ = 0
local pass_, fail_ = 0, 0

local function check(cond, msg)
    if cond then
        pass_ = pass_ + 1
        print("[LoreBookTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[LoreBookTest] FAIL " .. msg)
    end
end

local function RunModelTests()
    check(#LoreData.entries == 8, "登记 8 条世界观")
    check(LoreData.entries[1].id == "lingli" and LoreData.entries[8].id == "resentment_shield",
        "按剧情首次接触顺序排列")
    for index, rawEntry in ipairs(LoreData.entries) do
        ---@type any
        local entry = rawEntry
        check(entry.storyOrder == index, "世界观序号连续 #" .. tostring(index))
        check(Registry.lore[entry.id] == entry, "注册表共用词条 " .. entry.id)
    end

    ---@type any
    local session = GameSession.New()
    local model = LoreBookModel.New(session)
    local unlocked, total = model:GetUnlockedCounts()
    check(unlocked == 2 and total == 8, "初始仅显示已讲解的灵力与阴阳眼")
    check(model:GetSpreadCount() == 4 and model:GetSpreadIndex() == 1, "8 条组成 4 个跨页")
    local left, right = model:GetCurrentPages()
    check(left.title == "灵力（蓝条）" and right.title == "阴阳眼", "首跨页一页一个条目")
    check(not model:Previous() and model:GetSpreadIndex() == 1, "首页不能越界向前")

    model:Next()
    left, right = model:GetCurrentPages()
    check(left.id == "xingjiang" and left.title == nil and left.content == nil,
        "锁页不泄露行疆旅社标题与正文")
    session:SetFlag("clue_promotion_letter", true)
    session:SetFlag("lore_baojuyong", true)
    left, right = model:GetCurrentPages()
    check(left.title == "行疆旅社" and right.title == "宝聚永", "第一幕剧情旗标解锁第二跨页")

    model:Next()
    session:SetFlagValue("current_scene", "ch01_safehouse")
    session:SetFlag("lore_chisha", true)
    left, right = model:GetCurrentPages()
    check(left.title == "安全屋" and right.title == "大雁山蚩煞", "安全屋场景与第二幕世界观按序解锁")
    session:SetFlagValue("current_scene", "ch02_school_campus")
    session:SetFlag("ch01_act1_complete", true)
    left, right = model:GetCurrentPages()
    check(left.title == "安全屋", "离开安全屋后仍保持永久解锁")

    model:Next()
    left, right = model:GetCurrentPages()
    check(left.title == "魇祟" and right.title == nil, "魇祟随锚点知识解锁而护盾仍锁定")
    session:SetFlag("clue_obs_broken_nails", true)
    left, right = model:GetCurrentPages()
    check(right.title == "怨气护盾", "战斗观察解锁怨气护盾")
    check(not model:Next() and model:GetSpreadIndex() == 4, "末页不能越界向后")
    check(model:Previous() and model:GetSpreadIndex() == 3, "上一页翻页生效")
end

function Start()
    RunModelTests()
    app_ = GameApp.New()
    app_:Start()
    app_:StartExplorationTest()
    local before = app_:GetSession().currentState
    ---@type any
    local hud = HudView.Get()
    hud:OpenLore()
    local top = app_:GetStates():GetActiveState()
    check(top and top.stateId == "LORE" and top.isOverlay == true, "功能-世界观打开真实覆盖层")
    check(app_:GetSession().currentState == before, "打开世界观不改写探索恢复点")
    phase_ = 1
end

function HandleUpdate(eventType, eventData)
    if phase_ == 1 then
        local safe = app_:GetUI():GetSafePanel()
        local book = safe:FindById("loreBook")
        check(book ~= nil and book.props.width == "73.4635%" and book.props.height == "97.4074%",
            "世界观书本按美术预览比例定位")
        check(safe:FindById("lorePrevious") ~= nil and safe:FindById("loreNext") ~= nil,
            "上一页与下一页按钮已挂载")
        local state = app_:GetStates():GetState("LORE")
        state.view_:Next()
        check(state.model_:GetSpreadIndex() == 2, "界面下一页按钮逻辑生效")
        check(state:OnKeyDown(KEY_LEFT) and state.model_:GetSpreadIndex() == 1, "键盘左键翻页生效")
        check(state:OnKeyDown(KEY_ESCAPE), "ESC 关闭世界观")
        phase_ = 2
    elseif phase_ == 2 then
        check(app_:GetStates():GetActiveState().stateId == "EXPLORATION", "关闭后返回原探索状态")
        ---@type any
        local hud = HudView.Get()
        hud:OpenReasoning()
        phase_ = 3
    elseif phase_ == 3 then
        local safe = app_:GetUI():GetSafePanel()
        local book = safe:FindById("reasoningBook")
        check(book ~= nil and book.props.width == "73.4635%" and book.props.height == "97.4074%",
            "线索推理书本按美术预览比例定位")
        app_:GetStates():GetState("REASONING"):OnKeyDown(KEY_ESCAPE)
        print(string.format("[LoreBookTest] 结果：%d 项通过，%d 项失败", pass_, fail_))
        if engine then engine:Exit() end
        phase_ = 4
    end
end

function HandleKeyDown(eventType, eventData) end

function Stop()
    if app_ then app_:Stop(); app_ = nil end
end
