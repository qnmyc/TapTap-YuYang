-- ============================================================================
-- ReasoningNotebookView：按用户分层素材定位的双页线索簿。
-- 左页普通线索，右页溯魂记忆；左侧控制栏保留案件选择和关联反馈。
-- 记录按美术便签位置分页，详情单独覆盖显示。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Art = require("UI/ArchiveBookArt")
local Registry = require("Data/StoryRegistry")

---@class ReasoningNotebookView
---@field archiveRevision_ integer|nil
---@field cardSlots_ any[]
---@field spread_ integer
---@field pageCounter_ any
---@field previousButton_ any
---@field nextButton_ any
---@field host table
---@field app table
---@field model_ ClueNotebookModel
---@field root_ Widget|nil
---@field leftList_ any
---@field rightList_ any
---@field leftItems_ table[]
---@field rightItems_ table[]
---@field chapterButtons_ Widget[]
---@field caseButtons_ Widget[]
---@field countLabel_ any
---@field caseTitle_ any
---@field caseSubtitle_ any
---@field progressText_ any
---@field progressFill_ any
---@field selectionText_ any
---@field feedback_ any
---@field detailLayer_ any
---@field detailPageKicker_ any
---@field detailPageTitle_ any
---@field detailPageSource_ any
---@field detailPageText_ any
---@field frame_ integer
---@field lastCloseFrame_ integer
---@field lastTapId_ string|nil
---@field lastTapKind_ string|nil
---@field lastTapFrame_ integer
---@field lastFeedback_ string
---@field feedbackOk_ boolean
local ReasoningNotebookView = {}
ReasoningNotebookView.__index = ReasoningNotebookView

local COLORS = {
    dim = { 4, 6, 10, 190 },
    cover = { 41, 29, 26, 255 },
    coverBorder = { 145, 112, 72, 255 },
    paper = { 224, 214, 187, 255 },
    paperAlt = { 214, 207, 190, 255 },
    ink = { 46, 38, 34, 255 },
    inkSoft = { 92, 79, 68, 255 },
    lock = { 125, 119, 108, 220 },
    clue = { 101, 74, 51, 255 },
    soul = { 88, 72, 128, 255 },
    selected = { 176, 50, 46, 255 },
    selectedBg = { 244, 224, 202, 255 },
    success = { 54, 118, 79, 255 },
    failure = { 156, 50, 45, 255 },
    spine = { 60, 39, 33, 255 },
    gold = { 205, 165, 88, 255 },
}

local DOUBLE_TAP_FRAMES = 22

---@param host table ReasoningState
---@param model ClueNotebookModel
---@return ReasoningNotebookView
function ReasoningNotebookView.New(host, model)
    ---@type ReasoningNotebookView
    local self = setmetatable({}, ReasoningNotebookView)
    self.host = host
    self.app = host.app
    self.model_ = model
    self.root_ = nil
    self.leftList_ = nil
    self.rightList_ = nil
    self.leftItems_ = {}
    self.rightItems_ = {}
    self.chapterButtons_ = {}
    self.caseButtons_ = {}
    self.countLabel_ = nil
    self.caseTitle_ = nil
    self.caseSubtitle_ = nil
    self.progressText_ = nil
    self.progressFill_ = nil
    self.selectionText_ = nil
    self.feedback_ = nil
    self.detailLayer_ = nil
    self.detailPageKicker_ = nil
    self.detailPageTitle_ = nil
    self.detailPageSource_ = nil
    self.detailPageText_ = nil
    self.frame_ = 0
    self.lastCloseFrame_ = -100
    self.lastTapId_ = nil
    self.lastTapKind_ = nil
    self.lastTapFrame_ = -100
    self.lastFeedback_ = "先选择案件，再点击当前案件池中的记录作为连线端点。"
    self.feedbackOk_ = true
    self.spread_ = 1
    self.cardSlots_ = {}
    return self
end

---@return Widget
function ReasoningNotebookView:Build()
    self.root_ = Art.Build("reasoningRoot","reasoning_notes.png")
    self.root_:AddChild(Art.Place(Art.Label("观察线索",22),1190,205,550,110))
    self.root_:AddChild(Art.Place(Art.Label("溯魂记忆",22),2620,215,550,110))
    local slots = {
        {"clue",1623,571,756,325}, {"clue",1152,1152,880,175}, {"clue",1692,1593,654,280},
        {"soul",2955,599,670,202}, {"soul",2594,1067,670,235},
    }
    for _,slot in ipairs(slots) do
        local kind=slot[1]
        local card = Art.Label("",17)
        card:SetStyle({textAlign="center",verticalAlign="middle",maxLines=4})
        local index=#self.cardSlots_+1
        local panel=UI.Panel {id="reasoningCard"..index,padding=10,justifyContent="center",
            backgroundColor={0,0,0,0},borderWidth=0,pointerEvents="auto",children={card},
            onClick=function()
                local entry=self.cardSlots_[index]
                if not self:IsDetailOpen() and entry.itemIndex then self:OnItemTap(kind,entry.itemIndex) end
            end}
        self.cardSlots_[index]={root=panel,title=card,kind=kind}
        self.root_:AddChild(Art.Place(panel,slot[2],slot[3],slot[4],slot[5]))
    end
    self.countLabel_=Art.Label("",14)
    self.caseTitle_=Art.Label("",18)
    self.caseSubtitle_=Art.Label("",13)
    self.progressText_=Art.Label("",14)
    self.progressFill_=UI.Panel {height=3,width="0%",backgroundColor=COLORS.gold}
    self.selectionText_=Art.Label("",14)
    self.feedback_=Art.Label("",13)
    local title=Art.Label("线索推理",28)
    ---@type any[]
    local children={title,self.countLabel_,Art.Label("章节",14)}
    local chapterRow=UI.Panel {flexDirection="row",flexWrap="wrap",gap=5}
    children[#children+1]=chapterRow
    for i,chapter in ipairs(self.model_:GetChapters()) do
        local button=Art.Button("reasoningChapter"..i,chapter.label,function() self:SelectChapter(chapter.id) end)
        self.chapterButtons_[i]=button
        button:SetStyle({width="47%",height=30,fontSize=13})
        chapterRow:AddChild(button)
    end
    children[#children+1]=Art.Label("推理案件",14)
    local caseRow=UI.Panel {flexDirection="row",flexWrap="wrap",gap=5}
    children[#children+1]=caseRow
    for i,caseDef in ipairs(self.model_:GetCases()) do
        local button=Art.Button("reasoningCase"..i,"第"..caseDef.chapter.."幕",function() self:SelectCase(i) end)
        self.caseButtons_[i]=button
        button:SetStyle({width="30%",height=30,fontSize=13})
        caseRow:AddChild(button)
    end
    for _,widget in ipairs({self.caseTitle_,self.caseSubtitle_,self.progressText_,
        self.progressFill_,self.selectionText_,self.feedback_}) do children[#children+1]=widget end
    children[#children+1]=Art.Label("单击选择 · 双击详情",13)
    children[#children+1]=Art.Button("reasoningClear","清空选择",function()
        self.model_:ClearSelection(); self:RefreshAll()
    end)
    children[#children+1]=Art.Button("reasoningSubmit","关联线索",function() self:Submit() end)
    children[#children+1]=Art.Button("reasoningClose","返回探索",function() self:RequestClose() end)
    for _,widget in ipairs(children) do
        if widget.SetFontColor then widget:SetFontColor({240,224,196,255}) end
    end
    self.root_:AddChild(Art.Place(UI.ScrollView {scrollY=true,showScrollbar=true,
        children={UI.Panel {width="100%",padding=12,gap=9,children=children}}},55,80,840,1990))
    self.pageCounter_=Art.Label("",15)
    self.root_:AddChild(Art.Place(self.pageCounter_,2680,1830,850,85))
    self.previousButton_=Art.Button("reasoningPrevious","上一页",function() self:TurnPage(-1) end)
    self.nextButton_=Art.Button("reasoningNext","下一页",function() self:TurnPage(1) end)
    self.root_:AddChild(Art.Place(self.previousButton_,1190,1980,310,105))
    self.root_:AddChild(Art.Place(self.nextButton_,3260,1980,330,105))
    self.detailLayer_=self:BuildDetailLayer()
    self.root_:AddChild(self.detailLayer_)
    self:RefreshAll()
    return self.root_
end

function ReasoningNotebookView:TurnPage(delta)
    self.spread_=math.max(1,math.min(self:GetSpreadCount(),self.spread_+delta))
    self.lastTapId_=nil
    self:RefreshAll()
end

function ReasoningNotebookView:GetSpreadCount()
    return math.max(1,math.ceil(#self.leftItems_/3),math.ceil(#self.rightItems_/2))
end

function ReasoningNotebookView:BindCards()
    self.spread_=math.min(self.spread_,self:GetSpreadCount())
    local offsets={clue=0,soul=0}
    for _,cell in ipairs(self.cardSlots_) do
        local kind=cell.kind
        offsets[kind]=offsets[kind]+1
        local count=kind=="clue" and 3 or 2
        local itemIndex=(self.spread_-1)*count+offsets[kind]
        local items=kind=="clue" and self.leftItems_ or self.rightItems_
        local item=items[itemIndex]
        cell.itemIndex=item and itemIndex or nil
        cell.title:SetText(not item and "暂无记录" or (item.unlocked and item.title or "尚未解锁"))
        cell.title:SetFontColor(item and item.unlocked and Art.INK or COLORS.lock)
        cell.root:SetStyle({borderWidth=item and item.selected and 2 or 0,
            borderColor=COLORS.selected,backgroundColor=item and item.selected
                and {176,50,46,35} or {0,0,0,0}})
    end
    self.pageCounter_:SetText(string.format("第 %d / %d 页",self.spread_,self:GetSpreadCount()))
    self.previousButton_:SetDisabled(self.spread_<=1)
    self.nextButton_:SetDisabled(self.spread_>=self:GetSpreadCount())
end

function ReasoningNotebookView:BuildDetailLayer()
    local root=Art.Build("reasoningDetailLayer","detail_marks.png")
    root.props.onClick=function() end -- 吞掉详情空白区域的兜底点击，阻止穿透。
    root:SetVisible(false)
    self.detailPageKicker_=Art.Label("",24)
    self.detailPageTitle_=Art.Label("",24)
    self.detailPageSource_=Art.Label("",18)
    self.detailPageText_=Art.Label("",20)
    self.detailPageText_:SetStyle({lineHeight=1.6})
    root:AddChild(Art.Place(self.detailPageKicker_,1160,230,520,350))
    root:AddChild(Art.Place(self.detailPageTitle_,2530,230,550,350))
    root:AddChild(Art.Place(self.detailPageSource_,1135,800,1170,600))
    root:AddChild(Art.Place(UI.ScrollView {scrollY=true,showScrollbar=true,
        children={self.detailPageText_}},2510,770,1190,1040))
    root:AddChild(Art.Place(Art.Button("reasoningDetailClose","返回线索簿",
        function() self:CloseDetail() end),1200,1980,380,105))
    return root
end

function ReasoningNotebookView:SelectChapter(chapter)
    self.spread_ = 1
    self.model_:SetChapter(chapter)
    self.lastFeedback_ = "已按剧情幕筛选；条目内部顺序保持不变。"
    self.feedbackOk_ = true
    self:RefreshAll()
end

function ReasoningNotebookView:SelectCase(index)
    self.spread_ = 1
    self.model_:SetCaseIndex(index)
    local caseDef = self.model_:GetCase()
    self.model_:SetChapter(caseDef.chapter)
    self.lastFeedback_ = "已切换到“" .. caseDef.title .. "”。"
    self.feedbackOk_ = true
    self:RefreshAll()
end

function ReasoningNotebookView:OnItemTap(kind, index)
    local items = kind == "soul" and self.rightItems_ or self.leftItems_
    local item = items[index]
    if not item then return end

    -- 首击仅用于多选。相同条目在短时间内再次轻触/点击时才打开详情页，
    -- 这样桌面双击与移动端双击都不会和列表滚动冲突。
    local isDoubleTap = self.lastTapId_ == item.id and self.lastTapKind_ == kind
        and self.frame_ - self.lastTapFrame_ <= DOUBLE_TAP_FRAMES
    self.lastTapId_ = item.id
    self.lastTapKind_ = kind
    self.lastTapFrame_ = self.frame_
    if isDoubleTap then
        self.lastTapId_ = nil
        self:OpenDetail(item, kind)
        return
    end

    local _, message = self.model_:ToggleSelection(item.id)
    self.lastFeedback_ = message
    self.feedbackOk_ = item.unlocked
    self:RefreshAll()
end

---@param item table
---@param kind string
function ReasoningNotebookView:OpenDetail(item, kind)
    if not self.detailLayer_ then return end
    self.detailPageKicker_:SetText(kind == "soul" and "溯魂详情" or "线索详情")
    if item.unlocked then
        self.detailPageTitle_:SetText(item.title)
        self.detailPageSource_:SetText("获得来源：" .. item.source)
        self.detailPageText_:SetText(item.summary)
    else
        self.detailPageTitle_:SetText(kind == "soul" and "残忆尚未显现" or "线索尚未获得")
        self.detailPageSource_:SetText("对应剧情尚未推进至此")
        self.detailPageText_:SetText("这条记录会在剧情中实际获得后才显示题目与内容，以避免提前泄露信息。")
    end
    self.detailLayer_:SetVisible(true)
end

function ReasoningNotebookView:CloseDetail()
    if self.detailLayer_ then self.detailLayer_:SetVisible(false) end
end

---@return boolean
function ReasoningNotebookView:IsDetailOpen()
    return self.detailLayer_ ~= nil and self.detailLayer_:IsVisible()
end

function ReasoningNotebookView:Submit()
    local result = self.model_:Submit()
    self.lastFeedback_ = result.message
    self.feedbackOk_ = result.ok
    self:RefreshAll()
    if result.ok then
        local caseDef = self.model_:GetCase()
        self.detailPageKicker_:SetText("推理结果")
        self.detailPageTitle_:SetText(caseDef.title)
        self.detailPageSource_:SetText(result.completed and "案件结论已形成" or "本轮关联成立")
        self.detailPageText_:SetText(result.message)
        self.detailLayer_:SetVisible(true)
    end
end

function ReasoningNotebookView:RefreshAll()
    self.leftItems_ = self.model_:GetEntries("clue")
    self.rightItems_ = self.model_:GetEntries("soul")
    self:BindCards()
    local unlocked, total = self.model_:GetUnlockedCounts()
    if self.countLabel_ then self.countLabel_:SetText(string.format("已记录 %d / %d", unlocked, total)) end

    for i, chapter in ipairs(self.model_:GetChapters()) do
        local active = self.model_:GetChapter() == chapter.id
        self.chapterButtons_[i]:SetStyle({ backgroundColor=active and {132,91,54,255} or {64,51,45,255} })
    end
    for i, button in ipairs(self.caseButtons_) do
        local active = self.model_:GetCaseIndex() == i
        button:SetStyle({ backgroundColor=active and {146,69,55,255} or {70,49,43,255} })
    end

    local caseDef = self.model_:GetCase()
    local progress = self.model_:GetProgress(caseDef)
    local complete = self.model_:IsComplete(caseDef)
    local available = self.model_:IsCaseAvailable(caseDef)
    self.caseTitle_:SetText(caseDef.title)
    self.caseSubtitle_:SetText(available and caseDef.subtitle or "必要线索尚未收齐；可先查看已获得记录")
    self.progressText_:SetText(complete and "因果闭合 · 4/4" or string.format("推理进度 · %d/%d", progress, #caseDef.steps))
    self.progressFill_:SetStyle({ width=tostring(math.floor(progress / #caseDef.steps * 100)) .. "%" })
    local selected = self.model_:GetSelectedIds()
    if #selected == 0 then
        ---@type any
        local step = self.model_:GetCurrentStep()
        self.selectionText_:SetText(step and ("本轮请选择 " .. tostring(#step.members) .. " 条案件线索") or "本案已完成，可继续翻阅记录")
    else
        local names = {}
        for i, id in ipairs(selected) do
            local def = Registry.clues[id]
            names[i] = def and def.title or id
        end
        self.selectionText_:SetText("已选：" .. table.concat(names, "  +  "))
    end
    self.feedback_:SetText(self.lastFeedback_)
    self.feedback_:SetStyle({ fontColor=self.feedbackOk_ and {230,220,190,255} or {244,157,147,255} })
end

function ReasoningNotebookView:RequestClose()
    if self.frame_ - self.lastCloseFrame_ < 15 then return end
    self.lastCloseFrame_ = self.frame_
    self.app:GetStates():PopState()
end

function ReasoningNotebookView:SetInputEnabled(enabled)
    if self.leftList_ then self.leftList_:SetEnabled(enabled) end
    if self.rightList_ then self.rightList_:SetEnabled(enabled) end
end

function ReasoningNotebookView:Update(dt)
    self.frame_ = self.frame_ + 1
    local revision=self.model_.session_.archiveRevision or 0
    if self.archiveRevision_~=revision then
        self.archiveRevision_=revision
        self:RefreshAll()
    end
    if self.leftList_ then self.leftList_:UpdateLayout() end
    if self.rightList_ then self.rightList_:UpdateLayout() end
end

function ReasoningNotebookView:Destroy()
    if self.leftList_ then self.leftList_:Destroy(); self.leftList_ = nil end
    if self.rightList_ then self.rightList_:Destroy(); self.rightList_ = nil end
    self.root_ = nil
    self.detailLayer_ = nil
    self.detailPageKicker_ = nil
    self.detailPageTitle_ = nil
    self.detailPageSource_ = nil
    self.detailPageText_ = nil
    self.leftItems_ = {}; self.rightItems_ = {}
end

return ReasoningNotebookView
