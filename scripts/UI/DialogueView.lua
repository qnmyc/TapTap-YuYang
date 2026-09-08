-- ============================================================================
-- DialogueView：剧情对话 UI 组件（STORY 与 EXPLORATION 共用）
-- 职责：展示说话人 / 正文 / 继续提示 / 选择项；区分对白 / 内心独白 / 旁白 /
--       系统提示四种样式；当前句逐字显示；接收点击推进（宿主状态驱动剧情）。
-- 不拥有剧情数据（StoryRunner 在宿主状态），不写存档。
--
-- 逐字显示与输入规则（宿主配合实现）：
--   第一次点击：若当前句仍在逐字显示 → 立即显示完整句子（不推进）；
--   第二次点击：进入下一条指令。
--   headless（无 graphics）环境逐字瞬时完成，保证既有测试链路不变。
-- ============================================================================

local UI = require("urhox-libs/UI")
local InputDebug = require("Core/InputDebug")
---@type any
local CenterSnapSelector = require("UI/CenterSnapSelector")
local HudLayout = require("UI/HudLayout")

local HUD_DIR = "image/Assets/HUD/"
local DIALOGUE_FRAME = {
    narration = HUD_DIR .. "HUD_0008_旁白.png",
    other = HUD_DIR .. "HUD_0009_头像2对话.png",
    zhaoYe = HUD_DIR .. "HUD_0011_头像1对话框.png",
}

---@class DialogueView
---@field choiceModal_ boolean
---@field onClick fun()|nil
---@field onChoice fun(index:integer)|nil
---@field selector_ any
local DialogueView = {}
DialogueView.__index = DialogueView

-- 逐字速度（字/秒）
DialogueView.TYPEWRITER_CPS = 30
DialogueView.PAGE_CHAR_LIMIT = 62

--- 按 UTF-8 拆成字符表（中文安全）。utf8.codes 返回的是码点数字，
--- 必须 utf8.char 还原成字符串；直接 concat 码点会把台词拼成「229,174,…」数字串。
---@param text string
---@return string[]
function DialogueView.SplitUtf8Chars(text)
    local chars = {}
    if type(text) ~= "string" or text == "" then
        return chars
    end
    for _, code in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(code)
    end
    return chars
end

-- 按对话框容量分页：优先在句号/问号/感叹号后断开，其次在逗号/分号后断开，
-- 只有单句本身超长时才按字符数硬分。不改写剧情数据，四章与后续新增文本统一生效。
---@param text string
---@param limit integer|nil
---@return string[]
function DialogueView.SplitTextPages(text, limit)
    local chars = DialogueView.SplitUtf8Chars(text or "")
    limit = math.max(20, limit or DialogueView.PAGE_CHAR_LIMIT)
    if #chars <= limit then
        return { text or "" }
    end
    local strong = { ["。"] = true, ["！"] = true, ["？"] = true, ["…"] = true, ["\n"] = true }
    local weak = { ["，"] = true, ["；"] = true, ["："] = true, ["、"] = true }
    local pages = {}
    local first = 1
    while first <= #chars do
        local last = math.min(#chars, first + limit - 1)
        if last < #chars then
            local earliest = first + math.floor(limit * 0.52)
            local chosen = nil
            for i = last, earliest, -1 do
                if strong[chars[i]] then chosen = i break end
            end
            if not chosen then
                for i = last, earliest, -1 do
                    if weak[chars[i]] then chosen = i break end
                end
            end
            last = chosen or last
        end
        pages[#pages + 1] = table.concat(chars, "", first, last)
        first = last + 1
        while first <= #chars and (chars[first] == " " or chars[first] == "\n" or chars[first] == "\t") do
            first = first + 1
        end
    end
    return pages
end

--- 是否处于无头/自动化测试环境（逐字瞬时完成，保证既有测试链路不变）。
--- 依据启动参数判定：测试均以 -tool_mode / -autotest / -graphicsheadless /
--- -graphicssurfaceless / -validate 运行；正式 Web 预览没有这些参数 → 启用逐字。
---@return boolean
local function DetectHeadless()
    local ok, args = pcall(GetArguments)
    if not ok or type(args) ~= "table" then
        return false
    end
    for _, arg in ipairs(args) do
        if type(arg) == "string" then
            if arg == "-tool_mode" or arg == "-autotest" or arg == "-validate"
                or arg == "-graphicsheadless" or arg == "-graphicssurfaceless" then
                return true
            end
        end
    end
    return false
end

local HEADLESS = DetectHeadless()

--- 四种台词样式的说话人前缀与颜色（数据类型的视觉区分）
local LINE_STYLES = {
    -- 角色对白：金色角色名 + 白色正文
    say = { speakerSuffix = "", speakerColor = { 255, 220, 120, 255 }, textColor = { 235, 238, 245, 255 } },
    dialogue = { speakerSuffix = "", speakerColor = { 255, 220, 120, 255 }, textColor = { 235, 238, 245, 255 } },
    -- 内心独白：淡紫角色名（带「内心」标记）+ 淡紫正文
    thought = { speakerSuffix = "（内心）", speakerColor = { 190, 165, 235, 255 }, textColor = { 205, 190, 235, 255 } },
    monologue = { speakerSuffix = "（内心）", speakerColor = { 190, 165, 235, 255 }, textColor = { 205, 190, 235, 255 } },
    -- 旁白：不显示角色名，灰蓝正文
    narration = { speakerSuffix = "", speakerColor = { 150, 155, 170, 255 }, textColor = { 195, 202, 218, 255 } },
    -- 系统提示（旧格式行）：青色
    system = { speakerSuffix = "", speakerColor = { 130, 190, 200, 255 }, textColor = { 200, 220, 225, 255 } },
}

---@param opts table|nil { choiceModal?: boolean } choiceModal=false → 剧情选择器
---   穿透（EXPLORATION 待命选项与自由探索同屏共存）；缺省 true（STORY 模态）。
---@return DialogueView
function DialogueView.New(opts)
    opts = opts or {}
    local self = setmetatable({}, DialogueView)
    self.choiceModal_ = (opts.choiceModal ~= false)
    ---@type Widget|nil
    self.root_ = nil
    ---@type Label|nil
    self.speakerLabel_ = nil
    ---@type Label|nil
    self.textLabel_ = nil
    ---@type Label|nil
    self.hintLabel_ = nil
    ---@type CenterSnapSelector|nil 剧情分支选择器（中轴滑动，与探索候选共用组件）
    self.selector_ = nil
    ---@type Widget|nil 选择器根（宿主单独挂到自己的层，使其铺满安全画面）
    self.selectorRoot_ = nil
    ---@type function|nil
    self.onClick = nil
    ---@type function|nil 选择回调 function(choiceIndex)
    self.onChoice = nil
    -- 逐字显示状态
    ---@type string[] UTF-8 字符表
    self.chars_ = {}
    ---@type number 已显示字符数
    self.shownCount_ = 0
    ---@type number 小数累计（逐字进度）
    self.typeAcc_ = 0.0
    ---@type boolean 是否正在逐字显示
    self.typing_ = false
    ---@type string[]
    self.pages_ = {}
    self.pageIndex_ = 1
    self.currentLineType_ = "narration"
    return self
end

--- 构建对话 UI（对话盒 + 选择面板）。
---@param opts table|nil { bottom?, height? } 布局微调（探索模式可抬高避开摇杆）
---@return Widget 对话盒（宿主状态把它挂进自己的层）
function DialogueView:Build(opts)
    opts = opts or {}
    local boxStyle = HudLayout.RectStyle(HudLayout.DIALOGUE)

    self.speakerLabel_ = UI.Label {
        id = "dialogueSpeaker",
        text = "",
        fontSize = 13,
        minFontSize = 10,
        fontWeight = "bold",
        fontColor = { 255, 220, 120, 255 },
        pointerEvents = "none",
    }
    self.textLabel_ = UI.Label {
        id = "dialogueText",
        text = "",
        fontSize = 14,
        minFontSize = 10,
        lineHeight = 1.22,
        maxLines = 3,
        fontColor = { 235, 238, 245, 255 },
        whiteSpace = "normal",
        wordBreak = "break-word",
        flexGrow = 1,
        flexShrink = 1,
        flexBasis = 0,
        pointerEvents = "none",
    }
    self.hintLabel_ = UI.Label {
        id = "dialogueHint",
        text = "",
        fontSize = 9,
        minFontSize = 8,
        fontColor = { 150, 155, 170, 255 },
        textAlign = "right",
        pointerEvents = "none",
    }
    self.root_ = UI.Panel {
        id = "dialogueBox",
        position = "absolute",
        left = boxStyle.left,
        top = boxStyle.top,
        width = boxStyle.width,
        height = boxStyle.height,
        padding = 12,
        flexDirection = "column",
        backgroundColor = { 20, 22, 30, 0 },
        backgroundImage = DIALOGUE_FRAME.narration,
        backgroundFit = "fill",
        overflow = "hidden",
        borderRadius = 0,
        pointerEvents = "auto",
        onClick = function()
            if self.onClick then
                self.onClick()
            end
        end,
        children = {
            self.speakerLabel_,
            self.textLabel_,
            self.hintLabel_,
        },
    }

    -- 剧情分支选择器（中轴滑动，与探索候选共用 CenterSnapSelector 组件）。
    -- 根 widget 铺满安全画面（含暗色背景），宿主单独挂到自己的层顶部
    --（GetSelectorRoot），使其渲染在对话盒之上并独占手势。
    self.selector_ = CenterSnapSelector.New({
        kind = "choice",
        modal = self.choiceModal_,
        -- 穿透（EXPLORATION 待命选项）：选择器落在下方安全带（对话盒上方），
        -- 只捕获中心项点击，尽量不遮挡世界交互物（可边探索边对话）；
        -- 模态（STORY 剧情分支）：居中，捕获中心+相邻项（底层已暂停）。
        centerYRatio = self.choiceModal_ and 0.46 or 0.70,
        onConfirm = function(index)
            if self.onChoice then
                self.onChoice(index)
            end
        end,
    })
    self.selectorRoot_ = self.selector_:Build()
    self.selector_:Hide()

    return self.root_
end

--- 选择器根 widget（宿主挂到自己的全安全画面层，渲染在对话盒之上）
---@return Widget|nil
function DialogueView:GetSelectorRoot()
    return self.selectorRoot_
end

---@return CenterSnapSelector|nil
function DialogueView:GetSelector()
    return self.selector_
end

--- 对话盒是否可见
---@return boolean
function DialogueView:IsVisible()
    return self.root_ ~= nil and self.root_:IsVisible()
end

---@param visible boolean
function DialogueView:SetVisible(visible)
    if self.root_ then
        self.root_:SetVisible(visible)
    end
    if not visible and self.selector_ then
        self.selector_:Hide()
    end
end

-- ---------------------------------------------------------------------------
-- 台词显示（对白/内心/旁白/系统，各自样式；逐字显示）
-- ---------------------------------------------------------------------------

--- 显示一行对话。
---@param line table|nil { type, speaker, text }
function DialogueView:ShowLine(line)
    if not line then
        return
    end
    local lineType = line.type or "narration"
    local style = LINE_STYLES[lineType] or LINE_STYLES.narration

    -- 美术分配规则：赵叶=头像1对话；其他角色=头像2对话；旁白=旁白。
    local frame = DIALOGUE_FRAME.other
    if lineType == "narration" or lineType == "system" then
        frame = DIALOGUE_FRAME.narration
    elseif line.speaker == "赵叶" then
        frame = DIALOGUE_FRAME.zhaoYe
    end
    local dialogueRect = line.speaker == "赵叶"
        and HudLayout.DIALOGUE_ZHAO or HudLayout.DIALOGUE
    local dialogueStyle = HudLayout.RectStyle(dialogueRect)
    dialogueStyle.backgroundImage = frame
    dialogueStyle.backgroundFit = "fill"
    self.root_:SetStyle(dialogueStyle)

    -- 说话人：旁白显示「旁白」标签（不是角色名），系统显示「系统提示」
    local speaker
    if lineType == "narration" then
        speaker = "旁白"
    elseif lineType == "system" then
        speaker = "系统提示"
    else
        speaker = (line.speaker or "未知角色") .. style.speakerSuffix
    end

    self.speakerLabel_:SetText(speaker)
    self.speakerLabel_:SetStyle({ fontColor = style.speakerColor })
    self.speakerLabel_:SetVisible(true)
    self.textLabel_:SetStyle({ fontColor = style.textColor })

    local fullText = line.text or ""
    self.currentLineType_ = lineType
    self.pages_ = HEADLESS and { fullText }
        or DialogueView.SplitTextPages(fullText, DialogueView.PAGE_CHAR_LIMIT)
    self.pageIndex_ = 1
    self:StartCurrentPage()

    self:SetVisible(true)
    if self.selector_ then
        self.selector_:Hide()
    end
end

--- 开始显示当前分页。
function DialogueView:StartCurrentPage()
    local pageText = self.pages_[self.pageIndex_] or ""
    self.chars_ = DialogueView.SplitUtf8Chars(pageText)
    local pagePrefix = #self.pages_ > 1
        and string.format("%d/%d ", self.pageIndex_, #self.pages_) or ""
    if HEADLESS or #self.chars_ == 0 then
        self.typing_ = false
        self.shownCount_ = #self.chars_
        self.textLabel_:SetText(pageText)
        self.hintLabel_:SetText(pagePrefix .. "点击继续 ▼")
    else
        self.typing_ = true
        self.shownCount_ = 0
        self.typeAcc_ = 0.0
        self.textLabel_:SetText("")
        self.hintLabel_:SetText(pagePrefix .. "…")
    end
end

--- 每帧驱动逐字显示（宿主状态在 OnUpdate 中调用）
---@param dt number
function DialogueView:Update(dt)
    if not self.typing_ then
        return
    end
    self.typeAcc_ = self.typeAcc_ + dt * DialogueView.TYPEWRITER_CPS
    ---@type integer
    local target = math.floor(self.typeAcc_)
    if target > self.shownCount_ then
        self.shownCount_ = math.min(target, #self.chars_)
        self.textLabel_:SetText(table.concat(self.chars_, "", 1, self.shownCount_))
        if self.shownCount_ >= #self.chars_ then
            self.typing_ = false
            local prefix = #self.pages_ > 1
                and string.format("%d/%d ", self.pageIndex_, #self.pages_) or ""
            self.hintLabel_:SetText(prefix .. "点击继续 ▼")
        end
    end
end

--- 当前句是否仍在逐字显示
---@return boolean
function DialogueView:IsTyping()
    return self.typing_
end

--- 立即显示完整句子（第一次点击）
function DialogueView:CompleteText()
    if not self.typing_ then
        return
    end
    self.typing_ = false
    self.shownCount_ = #self.chars_
    self.textLabel_:SetText(table.concat(self.chars_, "", 1, self.shownCount_))
    local prefix = #self.pages_ > 1
        and string.format("%d/%d ", self.pageIndex_, #self.pages_) or ""
    self.hintLabel_:SetText(prefix .. "点击继续 ▼")
end

--- 当前句子还有下一页时，在对话框内继续显示，不推进 StoryRunner。
---@return boolean
function DialogueView:AdvancePage()
    if self.typing_ or self.pageIndex_ >= #self.pages_ then
        return false
    end
    self.pageIndex_ = self.pageIndex_ + 1
    self:StartCurrentPage()
    return true
end

-- ---------------------------------------------------------------------------
-- 选择项
-- ---------------------------------------------------------------------------

--- 显示选择项（处理后的选项：{ id, text, enabled, goto, effects }）。
--- 复用 CenterSnapSelector（与探索多候选同一组件）：滑动选中、点中心项确认；
--- 禁用选项显示为暗色、点中心不提交。宿主需把 GetSelectorRoot() 挂到全安全画面层。
---@param choices table[]
---@return boolean 是否有选择项
function DialogueView:ShowChoices(choices)
    if not self.selector_ then
        return false
    end
    choices = choices or {}
    local items = {}
    for i, choice in ipairs(choices) do
        items[i] = {
            text = choice.text or ("选项 " .. i),
            enabled = choice.enabled ~= false,
            payload = choice,
        }
    end
    -- 默认中心项 = 第一个可用项（无可用则第 1 项）
    local initial = 1
    for i, it in ipairs(items) do
        if it.enabled then
            initial = i
            break
        end
    end
    self.selector_:SetItems(items, initial)
    self.selector_:Show()
    if self.hintLabel_ then
        self.hintLabel_:SetText("请选择……")
    end
    -- 选择出现时停止逐字
    self.typing_ = false
    if InputDebug.IsEnabled() then
        local msg = string.format("ShowChoices 选择器候选=%d 中心=%d", #items, initial)
        for i, choice in ipairs(choices) do
            msg = msg .. string.format(" | opt%d id=%s enabled=%s goto=%s",
                i, tostring(choice.id), tostring(choice.enabled ~= false),
                tostring(choice["goto"]))
        end
        InputDebug.Log(msg)
    end
    return #choices > 0
end

--- 隐藏选择器（选择结算 / 对话推进后由宿主调用）
function DialogueView:HideChoices()
    if self.selector_ then
        self.selector_:Hide()
    end
end

--- 启用/禁用选择器输入（宿主被覆盖层压入 OnPause 时禁用，避免全局监听拦截
--- 覆盖层点击；OnResume 恢复）。仅切换 enabled，不改变可见性。
---@param enabled boolean
function DialogueView:SetSelectorEnabled(enabled)
    if self.selector_ then
        self.selector_:SetEnabled(enabled)
    end
end

--- 每帧驱动选择器吸附动画（宿主 OnUpdate 调用）
---@param dt number
function DialogueView:UpdateSelector(dt)
    if self.selector_ then
        self.selector_:Update(dt)
    end
end

--- 释放选择器输入监听（宿主销毁对话视图时调用）
function DialogueView:DestroySelector()
    if self.selector_ then
        self.selector_:Destroy()
        self.selector_ = nil
        self.selectorRoot_ = nil
    end
end

return DialogueView
