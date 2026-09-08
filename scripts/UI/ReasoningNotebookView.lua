-- ============================================================================
-- ReasoningNotebookView：无美术资产的双页线索簿。
-- 左页普通线索，右页溯魂记忆；案件、选择端点、连线与反馈统一收到底栏。
-- 两页均使用 ScrollListView，支持触摸拖动和鼠标滚轮。
-- ============================================================================

local UI = require("urhox-libs/UI")
local ScrollListView = require("UI/ScrollListView")
local Registry = require("Data/StoryRegistry")

---@class ReasoningNotebookView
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

-- 保留四周游戏画面：线索簿是覆盖弹窗，不再接近整屏尺寸。
local BOOK_W, BOOK_H = 1040, 600
local PAGE_W = 496
local BODY_H, LIST_H = 390, 332
local CELL_H, CELL_GAP = 62, 7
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
    return self
end

---@return Widget
function ReasoningNotebookView:Build()
    local header = self:BuildHeader()
    local chapterBar = self:BuildChapterBar()
    local leftPage = self:BuildPage("clue")
    local rightPage = self:BuildPage("soul")
    local footer = self:BuildFooter()

    local body = UI.Panel {
        width = "100%", height = BODY_H, flexShrink = 0,
        flexDirection = "row", gap = 8, pointerEvents = "box-none",
        children = { leftPage, rightPage },
    }
    local book = UI.Panel {
        id = "reasoningBook", width = BOOK_W, height = BOOK_H,
        padding = 12, gap = 8, flexDirection = "column",
        backgroundColor = COLORS.cover, borderRadius = 14,
        borderWidth = 2, borderColor = COLORS.coverBorder,
        pointerEvents = "auto", children = { header, chapterBar, body, footer },
    }
    self.detailLayer_ = self:BuildDetailLayer()
    self.root_ = UI.Panel {
        id = "reasoningRoot", position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = COLORS.dim, justifyContent = "center", alignItems = "center",
        pointerEvents = "auto", children = { book, self.detailLayer_ },
    }
    self:RefreshAll()
    return self.root_
end

function ReasoningNotebookView:BuildHeader()
    self.countLabel_ = UI.Label { text="", fontSize=13, fontColor={220,205,176,255}, pointerEvents="none" }
    return UI.Panel {
        width="100%", height=46, flexShrink=0, flexDirection="row", alignItems="center", gap=12,
        pointerEvents="box-none", children={
            UI.Label { text="因果簿 · 线索推理", fontSize=24, fontWeight="bold", fontColor={248,231,190,255}, pointerEvents="none" },
            UI.Label { text="左页为证据 · 右页为溯魂", fontSize=13, fontColor={190,169,139,255}, pointerEvents="none" },
            UI.Panel { flexGrow=1, pointerEvents="none" },
            self.countLabel_,
            UI.Button { id="reasoningClose", text="返回", width=88, height=36, fontSize=14,
                onClick=function() self:RequestClose() end },
        },
    }
end

function ReasoningNotebookView:BuildChapterBar()
    ---@type Widget[]
    local children = {
        UI.Label { text="剧情索引", width=70, fontSize=13, fontWeight="bold", fontColor={224,204,166,255}, pointerEvents="none" },
    }
    for i, chapter in ipairs(self.model_:GetChapters()) do
        local button = UI.Button { id="reasoningChapter" .. tostring(i), text=chapter.label,
            width=92, height=32, fontSize=13, onClick=function() self:SelectChapter(chapter.id) end }
        self.chapterButtons_[i] = button
        children[#children + 1] = button
    end
    children[#children + 1] = UI.Panel { flexGrow=1, pointerEvents="none" }
    children[#children + 1] = UI.Label { text="案件", width=38, fontSize=12, fontWeight="bold",
        fontColor={224,204,166,255}, pointerEvents="none" }
    for i, rawCase in ipairs(self.model_:GetCases()) do
        ---@type any
        local caseDef = rawCase
        local button = UI.Button { id="reasoningCase" .. tostring(i), text="第" .. tostring(caseDef.chapter) .. "幕",
            width=92, height=32, fontSize=12, onClick=function() self:SelectCase(i) end }
        self.caseButtons_[i] = button
        children[#children + 1] = button
    end
    return UI.Panel { width="100%", height=38, flexShrink=0, flexDirection="row", alignItems="center", gap=8,
        paddingHorizontal=8, pointerEvents="box-none", children=children }
end

---@param kind string
function ReasoningNotebookView:BuildPage(kind)
    local isSoul = kind == "soul"
    local wrap = UI.Panel { width=PAGE_W, height=BODY_H, position="relative", flexShrink=0,
        backgroundColor=isSoul and COLORS.paperAlt or COLORS.paper, borderRadius=8,
        borderWidth=1, borderColor={142,124,96,255}, pointerEvents="box-none" }
    local title = UI.Label { text=isSoul and "溯魂 · 生前残忆" or "线索 · 调查记录",
        position="absolute", left=16, top=12, fontSize=18, fontWeight="bold",
        fontColor=isSoul and COLORS.soul or COLORS.clue, pointerEvents="none" }
    local hint = UI.Label { text=isSoul and "按显现次序排列" or "按剧情取得次序排列",
        position="absolute", right=16, top=16, fontSize=11, fontColor=COLORS.inkSoft, pointerEvents="none" }
    wrap:AddChild(title); wrap:AddChild(hint)
    ---@type any
    local list = ScrollListView.New({ cols=1, itemHeight=CELL_H, itemGap=CELL_GAP,
        left=10, top=48, width=PAGE_W - 20, height=LIST_H, parent=wrap,
        emptyText=isSoul and "本幕没有溯魂记录" or "本幕没有调查线索",
        buildCell=function() return self:BuildCell(isSoul) end,
        bindCell=function(cell, index, data) self:BindCell(cell, index, data, isSoul) end,
        onItemTap=function(index) self:OnItemTap(kind, index) end,
    })
    wrap:AddChild(list:Build())
    if isSoul then self.rightList_ = list else self.leftList_ = list end
    return wrap
end

function ReasoningNotebookView:BuildCell(isSoul)
    -- 卡片只显示题目标题；来源与摘要保留到双击弹出的详情页，单击专用于多选。
    local title = UI.Label { text="", fontSize=15, fontWeight="bold", maxLines=1, fontColor=COLORS.ink, pointerEvents="none" }
    local root = UI.Panel { alignItems="center", paddingHorizontal=14, paddingVertical=10,
        backgroundColor={235,226,204,255}, borderRadius=6, borderWidth=2,
        borderColor={170,151,117,180}, pointerEvents="box-none", children={ title } }
    return { root=root, title=title, isSoul=isSoul }
end

function ReasoningNotebookView:BindCell(cell, index, data, isSoul)
    local locked = not data.unlocked
    local selected = data.selected
    cell.title:SetText(locked and (isSoul and "残忆尚未显现" or "线索尚未获得") or data.title)
    cell.title:SetStyle({ fontColor=locked and COLORS.lock or COLORS.ink })
    cell.root:SetStyle({
        backgroundColor=selected and COLORS.selectedBg or (locked and {205,199,184,180} or {235,226,204,255}),
        borderColor=selected and COLORS.selected or (locked and {155,148,134,150} or {170,151,117,180}),
    })
end

--- 底部统一承载案件状态、多选结果与关联动作，双页中间不再放功能栏。
function ReasoningNotebookView:BuildFooter()
    self.caseTitle_ = UI.Label { text="", fontSize=15, fontWeight="bold", maxLines=1,
        fontColor={248,231,190,255}, pointerEvents="none" }
    self.caseSubtitle_ = UI.Label { text="", fontSize=11, maxLines=1,
        fontColor={199,180,151,255}, pointerEvents="none" }
    self.progressText_ = UI.Label { text="", fontSize=12, fontWeight="bold",
        fontColor={235,216,178,255}, pointerEvents="none" }
    self.progressFill_ = UI.Panel { width="0%", height=5, backgroundColor=COLORS.gold,
        borderRadius=3, pointerEvents="none" }
    self.selectionText_ = UI.Label { text="", fontSize=12, maxLines=1,
        fontColor={242,218,184,255}, pointerEvents="none" }
    self.feedback_ = UI.Label { text="", fontSize=11, maxLines=1,
        fontColor={210,220,205,255}, pointerEvents="none" }

    return UI.Panel { width="100%", height=76, flexShrink=0, flexDirection="row", alignItems="center", gap=8,
        paddingHorizontal=10, paddingVertical=7, backgroundColor=COLORS.spine, borderRadius=8,
        borderWidth=1, borderColor={126,83,61,255}, pointerEvents="box-none", children={
            UI.Panel { width=270, flexShrink=0, gap=3, flexDirection="column", pointerEvents="none", children={
                self.caseTitle_, self.caseSubtitle_,
                UI.Panel { width="100%", height=5, backgroundColor={38,27,25,255}, borderRadius=3,
                    pointerEvents="none", children={self.progressFill_} },
            } },
            UI.Panel { flexGrow=1, flexBasis=0, gap=4, flexDirection="column", pointerEvents="none", children={
                self.selectionText_, self.feedback_,
                UI.Label { text="单击多选 · 双击详情", fontSize=10,
                    fontColor={171,153,129,255}, pointerEvents="none" },
            } },
            self.progressText_,
            UI.Button { id="reasoningClear", text="清空", width=68, height=36, fontSize=13,
                onClick=function() self.model_:ClearSelection(); self.lastFeedback_="已清空端点"; self.feedbackOk_=true; self:RefreshAll() end },
            UI.Button { id="reasoningSubmit", text="关联线索", variant="primary", width=132, height=40, fontSize=15,
                onClick=function() self:Submit() end },
        } }
end

--- 独立详情页：仅通过双击条目打开，不把摘要挤在列表或中央推理面板。
function ReasoningNotebookView:BuildDetailLayer()
    self.detailPageKicker_ = UI.Label { text="", fontSize=15, fontWeight="bold",
        fontColor=COLORS.clue, pointerEvents="none" }
    self.detailPageTitle_ = UI.Label { text="", fontSize=23, fontWeight="bold", maxLines=2,
        fontColor=COLORS.ink, pointerEvents="none" }
    self.detailPageSource_ = UI.Label { text="", fontSize=13, maxLines=1,
        fontColor=COLORS.inkSoft, pointerEvents="none" }
    self.detailPageText_ = UI.Label { text="", width="100%", fontSize=16, maxLines=10, lineHeight=1.45,
        whiteSpace="normal", wordBreak="break-word",
        fontColor=COLORS.ink, pointerEvents="none" }
    return UI.Panel { id="reasoningDetailLayer", position="absolute", left=0, top=0, right=0, bottom=0,
        backgroundColor={0,0,0,180}, justifyContent="center", alignItems="center", visible=false,
        pointerEvents="auto", children={
            UI.Panel { width=760, minHeight=420, padding=28, gap=14, flexDirection="column",
                backgroundColor=COLORS.paper, borderRadius=12, borderWidth=2, borderColor=COLORS.coverBorder,
                pointerEvents="auto", children={
                    UI.Panel { width="100%", flexDirection="row", alignItems="center", pointerEvents="box-none", children={
                        self.detailPageKicker_,
                        UI.Panel { flexGrow=1, pointerEvents="none" },
                        UI.Button { id="reasoningDetailClose", text="返回线索簿", width=118, height=36, fontSize=13,
                            onClick=function() self:CloseDetail() end },
                    } },
                    UI.Panel { width="100%", height=1, backgroundColor={170,151,117,180}, pointerEvents="none" },
                    self.detailPageTitle_, self.detailPageSource_,
                    UI.Panel { width="100%", minHeight=190, padding=18, backgroundColor={239,230,210,255},
                        borderRadius=8, borderWidth=1, borderColor={182,161,123,200}, pointerEvents="none",
                        children={self.detailPageText_} },
                    UI.Label { text="提示：返回后可继续单击多选，并在笔记本底部点击“关联线索”。", fontSize=12,
                        fontColor=COLORS.inkSoft, pointerEvents="none" },
                } },
        } }
end

function ReasoningNotebookView:SelectChapter(chapter)
    self.model_:SetChapter(chapter)
    self.lastFeedback_ = "已按剧情幕筛选；条目内部顺序保持不变。"
    self.feedbackOk_ = true
    self:RefreshAll()
end

function ReasoningNotebookView:SelectCase(index)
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
    if self.leftList_ then self.leftList_:SetItems(self.leftItems_) end
    if self.rightList_ then self.rightList_:SetItems(self.rightItems_) end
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
    self.feedback_:SetStyle({ fontColor=self.feedbackOk_ and {187,222,195,255} or {244,157,147,255} })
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
