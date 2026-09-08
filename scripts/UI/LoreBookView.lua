-- ============================================================================
-- LoreBookView：功能菜单中的世界观双页弹窗。
-- 弹窗刻意小于游戏画面；每一页只承载一个条目，标题与正文分行显示。
-- ============================================================================

local UI = require("urhox-libs/UI")

---@class LoreBookView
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

local BOOK_W, BOOK_H = 900, 520
local PAGE_W, PAGE_H = 424, 374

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
    self.unlockedCount_ = UI.Label {
        text = "", fontSize = 13, fontColor = { 220, 204, 176, 255 }, pointerEvents = "none",
    }
    local header = UI.Panel {
        width = "100%", height = 44, flexShrink = 0, flexDirection = "row", alignItems = "center",
        pointerEvents = "box-none", children = {
            UI.Label { text = "世界观", fontSize = 24, fontWeight = "bold",
                fontColor = { 247, 230, 191, 255 }, pointerEvents = "none" },
            UI.Panel { flexGrow = 1, pointerEvents = "none" },
            self.unlockedCount_,
            UI.Button { id = "loreClose", text = "返回", width = 82, height = 34,
                marginLeft = 14, onClick = function() self:RequestClose() end },
        },
    }

    local leftPage = self:BuildPage(true)
    local rightPage = self:BuildPage(false)
    local pages = UI.Panel {
        width = "100%", height = PAGE_H, flexShrink = 0, flexDirection = "row", gap = 14,
        justifyContent = "center", pointerEvents = "box-none", children = { leftPage, rightPage },
    }

    self.previousButton_ = UI.Button { id = "lorePrevious", text = "上一页", width = 104, height = 38,
        onClick = function() self:Previous() end }
    self.nextButton_ = UI.Button { id = "loreNext", text = "下一页", width = 104, height = 38,
        onClick = function() self:Next() end }
    self.counter_ = UI.Label { text = "", width = 170, textAlign = "center", fontSize = 13,
        fontColor = { 231, 214, 182, 255 }, pointerEvents = "none" }
    local footer = UI.Panel {
        width = "100%", height = 50, flexShrink = 0, flexDirection = "row", alignItems = "center",
        justifyContent = "center", gap = 18, pointerEvents = "box-none",
        children = { self.previousButton_, self.counter_, self.nextButton_ },
    }

    local book = UI.Panel {
        id = "loreBook", width = BOOK_W, height = BOOK_H, padding = 16, gap = 10,
        flexDirection = "column", backgroundColor = COLORS.cover, borderRadius = 14,
        borderWidth = 2, borderColor = COLORS.coverBorder, pointerEvents = "auto",
        children = { header, pages, footer },
    }
    self.root_ = UI.Panel {
        id = "loreRoot", position = "absolute", left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = COLORS.dim, justifyContent = "center", alignItems = "center",
        pointerEvents = "auto", children = { book },
    }
    self:Refresh()
    return self.root_
end

---@param isLeft boolean
---@return Widget
function LoreBookView:BuildPage(isLeft)
    local title = UI.Label { text = "", fontSize = 21, fontWeight = "bold", maxLines = 1,
        textAlign = "center", fontColor = COLORS.ink, pointerEvents = "none" }
    local content = UI.Label { text = "", width = "100%", fontSize = 15, lineHeight = 1.55,
        whiteSpace = "normal", wordBreak = "break-word", maxLines = 12,
        fontColor = COLORS.ink, pointerEvents = "none" }
    local pageNo = UI.Label { text = "", fontSize = 11, textAlign = "center",
        fontColor = COLORS.inkSoft, pointerEvents = "none" }
    if isLeft then
        self.leftTitle_, self.leftContent_, self.leftPageNo_ = title, content, pageNo
    else
        self.rightTitle_, self.rightContent_, self.rightPageNo_ = title, content, pageNo
    end
    return UI.Panel {
        width = PAGE_W, height = PAGE_H, flexShrink = 0, padding = 20, gap = 13,
        flexDirection = "column", backgroundColor = isLeft and COLORS.paper or COLORS.paperAlt,
        borderRadius = 8, borderWidth = 1, borderColor = { 153, 133, 102, 255 },
        pointerEvents = "none", children = {
            -- 标题独占一行；正文从分隔线下方开始。
            UI.Panel { width = "100%", height = 44, justifyContent = "center",
                pointerEvents = "none", children = { title } },
            UI.Panel { width = "100%", height = 1, backgroundColor = { 167, 145, 109, 190 },
                pointerEvents = "none" },
            UI.Panel { width = "100%", flexGrow = 1, paddingTop = 4,
                pointerEvents = "none", children = { content } },
            pageNo,
        },
    }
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
end

function LoreBookView:Destroy()
    self.root_ = nil
    self.leftTitle_, self.leftContent_, self.leftPageNo_ = nil, nil, nil
    self.rightTitle_, self.rightContent_, self.rightPageNo_ = nil, nil, nil
    self.counter_, self.unlockedCount_ = nil, nil
    self.previousButton_, self.nextButton_ = nil, nil
end

return LoreBookView
