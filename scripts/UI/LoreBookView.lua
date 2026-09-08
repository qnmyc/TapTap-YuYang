-- ============================================================================
-- LoreBookView：功能菜单中的世界观双页弹窗。
-- 按 3840×2160 美术预览定位；每页承载一个条目，标题与正文分区显示。
-- ============================================================================

local UI = require("urhox-libs/UI")
local Art = require("UI/ArchiveBookArt")

---@class LoreBookView
---@field archiveRevision_ integer|nil
---@field host table
---@field app table
---@field model_ LoreBookModel
---@field root_ Widget|nil
---@field leftTitle_ any
---@field leftContent_ any
---@field leftPageNo_ any
---@field rightTitle_ any
---@field rightContent_ any
---@field rightPageNo_ any
---@field counter_ any
---@field unlockedCount_ any
---@field previousButton_ any
---@field nextButton_ any
---@field frame_ integer
---@field lastCloseFrame_ integer
local LoreBookView = {}
LoreBookView.__index = LoreBookView

local COLORS = {
    dim = { 4, 6, 10, 155 },
    cover = { 38, 28, 27, 252 },
    coverBorder = { 137, 105, 69, 255 },
    paper = { 226, 216, 190, 255 },
    paperAlt = { 219, 211, 192, 255 },
    ink = { 45, 37, 33, 255 },
    inkSoft = { 99, 84, 72, 255 },
    gold = { 205, 166, 91, 255 },
    locked = { 131, 125, 115, 255 },
}

---@param host table LoreState
---@param model LoreBookModel
---@return LoreBookView
function LoreBookView.New(host, model)
    ---@type LoreBookView
    local self = setmetatable({}, LoreBookView)
    self.host = host
    self.app = host.app
    self.model_ = model
    self.root_ = nil
    self.leftTitle_ = nil
    self.leftContent_ = nil
    self.leftPageNo_ = nil
    self.rightTitle_ = nil
    self.rightContent_ = nil
    self.rightPageNo_ = nil
    self.counter_ = nil
    self.unlockedCount_ = nil
    self.previousButton_ = nil
    self.nextButton_ = nil
    self.frame_ = 0
    self.lastCloseFrame_ = -100
    return self
end

---@return Widget
function LoreBookView:Build()
    self.root_ = Art.Build("loreRoot", "lore_pages.png")
    self.root_:AddChild(self:BuildPage(true))
    self.root_:AddChild(self:BuildPage(false))
    self.unlockedCount_ = Art.Label("",16)
    self.unlockedCount_:SetStyle({fontColor={240,223,188,255}})
    self.counter_ = Art.Label("",16)
    self.counter_:SetStyle({fontColor={240,223,188,255}})
    self.previousButton_ = Art.Button("lorePrevious","上一页",function() self:Previous() end)
    self.nextButton_ = Art.Button("loreNext","下一页",function() self:Next() end)
    local heading = Art.Label("世界知识",30)
    heading:SetStyle({fontColor={240,223,188,255}})
    self.root_:AddChild(Art.Place(UI.Panel {padding=12,gap=18,children={
        heading,self.unlockedCount_,self.counter_,
        Art.Button("loreClose","返回探索",function() self:RequestClose() end),
    }},70,140,820,820))
    -- Colored tabs in the cover are independent navigation hit targets.
    self.root_:AddChild(Art.Place(self.previousButton_,1190,1980,310,105))
    self.root_:AddChild(Art.Place(self.nextButton_,3260,1980,330,105))
    self:Refresh()
    return self.root_
end

---@param isLeft boolean
---@return Widget
function LoreBookView:BuildPage(isLeft)
    local x = isLeft and 1125 or 2498
    local title = Art.Label("",22)
    title:SetStyle({textAlign="center",verticalAlign="middle",maxLines=4})
    local content = Art.Label("",20)
    content:SetStyle({lineHeight=1.65})
    local pageNo = Art.Label("",13)
    pageNo:SetStyle({textAlign="center"})
    if isLeft then
        self.leftTitle_,self.leftContent_,self.leftPageNo_ = title,content,pageNo
    else
        self.rightTitle_,self.rightContent_,self.rightPageNo_ = title,content,pageNo
    end
    local page = UI.Panel {position="absolute",left=0,top=0,right=0,bottom=0,pointerEvents="box-none"}
    page:AddChild(Art.Place(title,x+25,155,560,510))
    -- A bounded scroll area keeps long entries readable at small resolutions.
    local scroll = UI.ScrollView {scrollX=false,scrollY=true,showScrollbar=true,
        flexDirection="column",padding=8,children={content}}
    page:AddChild(Art.Place(scroll,x,760,1200,1060))
    page:AddChild(Art.Place(pageNo,x,1850,1200,65))
    return page
end

---@param item table|nil
---@param title any
---@param content any
---@param pageNo any
function LoreBookView:BindPage(item, title, content, pageNo)
    if not item then
        title:SetText("本页留白")
        content:SetText("")
        pageNo:SetText("")
        return
    end
    if item.unlocked then
        title:SetText(item.title)
        title:SetStyle({ fontColor = COLORS.ink })
        content:SetText(item.content)
        content:SetStyle({ fontColor = COLORS.ink })
    else
        title:SetText("尚未解锁")
        title:SetStyle({ fontColor = COLORS.locked })
        content:SetText("继续推进剧情、调查现场并收集线索，这一页的内容会在对应概念首次出现后解锁。")
        content:SetStyle({ fontColor = COLORS.locked })
    end
    pageNo:SetText("— " .. tostring(item.storyOrder) .. " —")
end

function LoreBookView:Refresh()
    local left, right = self.model_:GetCurrentPages()
    self:BindPage(left, self.leftTitle_, self.leftContent_, self.leftPageNo_)
    self:BindPage(right, self.rightTitle_, self.rightContent_, self.rightPageNo_)
    local spread, spreadCount = self.model_:GetSpreadIndex(), self.model_:GetSpreadCount()
    self.counter_:SetText(string.format("第 %d / %d 跨页", spread, spreadCount))
    local unlocked, total = self.model_:GetUnlockedCounts()
    self.unlockedCount_:SetText(string.format("已解锁 %d / %d", unlocked, total))
    self.previousButton_:SetDisabled(not self.model_:CanGoPrevious())
    self.nextButton_:SetDisabled(not self.model_:CanGoNext())
end

function LoreBookView:Previous()
    if self.model_:Previous() then self:Refresh() end
end

function LoreBookView:Next()
    if self.model_:Next() then self:Refresh() end
end

function LoreBookView:RequestClose()
    if self.frame_ - self.lastCloseFrame_ < 15 then return end
    self.lastCloseFrame_ = self.frame_
    self.app:GetStates():PopState()
end

---@param enabled boolean
function LoreBookView:SetInputEnabled(enabled)
    if self.previousButton_ then self.previousButton_:SetDisabled(not enabled or not self.model_:CanGoPrevious()) end
    if self.nextButton_ then self.nextButton_:SetDisabled(not enabled or not self.model_:CanGoNext()) end
end

---@param dt number
function LoreBookView:Update(dt)
    self.frame_ = self.frame_ + 1
    local revision=self.model_.session_.archiveRevision or 0
    if self.archiveRevision_~=revision then
        self.archiveRevision_=revision
        self:Refresh()
    end
end

function LoreBookView:Destroy()
    self.root_ = nil
    self.leftTitle_, self.leftContent_, self.leftPageNo_ = nil, nil, nil
    self.rightTitle_, self.rightContent_, self.rightPageNo_ = nil, nil, nil
    self.counter_, self.unlockedCount_ = nil, nil
    self.previousButton_, self.nextButton_ = nil, nil
end

return LoreBookView
