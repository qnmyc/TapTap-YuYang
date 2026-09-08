local GameApp=require("GameApp")
local GameSession=require("Core/GameSession")
local LoreModel=require("Core/LoreBookModel")
local ClueModel=require("Core/ClueNotebookModel")
---@type any
local app
local failures=0
local function check(ok,message)
    if not ok then failures=failures+1 end
    print("[ArchiveProgressTest] "..(ok and "PASS " or "FAIL ")..message)
end
function Start()
    app=GameApp.New(); app:Start(); app:StartExplorationTest()
    local session=app:GetSession()
    local runner=app:GetStory()
    app:GetStates():PushState("REASONING")
    runner.customCommands_.give_clue(runner,{clue_id="promotion_letter"})
    local clue=app:GetStates():GetState("REASONING")
    clue.view_:Update(0)
    check(clue.model_:IsUnlocked("promotion_letter"),"剧情获得线索即收录")
    check(clue.view_.cardSlots_[2].title:GetText()=="行疆旅社的擢升信","已打开的线索页即时刷新")
    runner.customCommands_.give_clue(runner,{clue_id="promotion_letter"})
    check(clue.model_:GetUnlockedCounts()==1,"重复获得不产生重复记录")
    app:GetStates():PopState()
    app:GetStates():PushState("LORE")
    local lore=app:GetStates():GetState("LORE")
    lore.view_:Next()
    runner.customCommands_.unlock_lore(runner,{lore_id="baojuyong"})
    lore.view_:Update(0)
    check(lore.view_.rightTitle_:GetText()=="宝聚永","世界观解锁后当前页即时显示")
    check(session:GetFlag("lore_xingjiang"),"关联剧情世界观同时永久收录")
    session:SetFlagValue("current_scene","ch01_safehouse")
    session:SetFlagValue("current_scene","ch02_school_campus")
    check(session:GetFlag("lore_safehouse"),"离开场景仍保留世界观")
    local restored=GameSession.New()
    restored:RestoreFromSaveData(session:ToSaveData())
    check(ClueModel.New(restored):IsUnlocked("promotion_letter"),"读档保留线索")
    check(LoreModel.New(restored):IsUnlocked({id="safehouse"}),"读档保留世界观")
    check(not ClueModel.New(restored):IsUnlocked("trace_the_fall"),"未获得内容不提前解锁")
    print("[ArchiveProgressTest] 结果："..failures.." 项失败")
end
function HandleUpdate(eventType,eventData) engine:Exit() end
function HandleKeyDown(eventType,eventData) end
function Stop() if app then app:Stop() end end
