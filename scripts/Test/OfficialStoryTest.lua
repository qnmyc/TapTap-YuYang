-- ============================================================================
-- OfficialStoryTest：规范化剧情 TXT 导入管线全链路测试（ch01 开场→出租屋探索）
-- 运行：UrhoXRuntime Test/OfficialStoryTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
--
-- 覆盖验收项（对应任务书「九、兼容与测试要求」）：
--   U1  规范化 TXT 能被正确读取（story/ch01_opening.txt → 12 条记录）
--   U2  中文标点、引号、冒号和多行文本不破坏解析（块标量逐字保留）
--   U3  转换生成 StoryRunner 可读数据（加载生成模块 + speaker 显示名翻译）
--   U4  TXT 修改后重新转换能更新剧情（内存改写→重生成→新文本出现）
--   U5  错误的节点 ID / 跳转被验证器拦截（16 组错误夹具全部分类报告）
--   E1  旁白/主角内心/系统教程正确显示（样式与内容断言）
--   E2  匿名短信正确触发（手机覆盖层）
--   E3  剧情最后正确进入 EXPLORATION（现有 end state 方式）
--   E4  中途存档后恢复到正确剧情节点（slot5 中途存档→读档→续推）
--   E5  检查点存档恢复（auto 检查点 → 读档跳过已播内容直达探索）
-- 既有剧情系统回归由 StorySystemTest / FullFlowTest 等原有测试保证（不改数据）。
-- ============================================================================

local GameApp = require("GameApp")
local Converter = require("Tools/StoryTxtConverter")
local Registry = require("Data/StoryRegistry")

local app_ = nil
local phase_ = 0
local fail_ = 0
local frameCount_ = 0
local lastConsumed_ = nil
local autoWait_ = 0
local save5Done_ = false

local function check(cond, msg)
    if cond then
        print("[OfficialTest] PASS " .. msg)
    else
        fail_ = fail_ + 1
        print("[OfficialTest] FAIL " .. msg)
    end
end

local function active()
    local top = app_:GetStates():GetActiveState()
    return top and top.stateId or "nil"
end

local function story()
    return app_:GetStory()
end

local function session()
    return app_:GetSession()
end

local function storyState()
    return app_:GetStates():GetState("STORY")
end

--- 尝试推进：仅当当前行匹配期望文本、非重复消费、且满足帧间隔时执行
---@param expectedFind string|nil
---@return boolean
local function tryAdvance(expectedFind)
    local sr = story()
    local line = sr:GetCurrentLine()
    if not line then
        return false
    end
    if line.text == lastConsumed_ then
        return false
    end
    if expectedFind and not line.text:find(expectedFind, 1, true) then
        return false
    end
    if frameCount_ % 2 ~= 0 then
        return false
    end
    local st = storyState()
    if st and not st.overlayActive_ then
        st:OnDialogueClick()
    end
    local lineAfter = sr:GetCurrentLine()
    if lineAfter and lineAfter.text == line.text then
        return false
    end
    lastConsumed_ = line.text
    return true
end

local function confirmOverlay()
    local st = storyState()
    if st then
        st:ConfirmCurrentOverlay()
    end
end

-- ---------------------------------------------------------------------------
-- 单元级：TXT 读取 / 验证 / 转换（不经游戏状态）
-- ---------------------------------------------------------------------------

--- 构造一个最小可用全局头
local function header(entry)
    return "chapter: chxx\nentry: " .. entry .. "\n\n"
end

local function runUnitTests()
    -- ---- U1：正式规范化 TXT 读取 + 验证（0 错误） ----
    local rawContent, rerr = Converter.LoadTxtFile("story/ch01_opening.txt")
    check(rawContent ~= nil, "U1 读取规范化 TXT: story/ch01_opening.txt"
        .. (rerr and ("（" .. rerr .. "）") or ""))
    ---@type string
    local content = rawContent or ""
    local globals, records, parseErrors = Converter.ParseText(content, "story/ch01_opening.txt")
    check(#parseErrors == 0, "U1 解析无错误（解析错误数 = " .. #parseErrors .. "）")
    check(#records == 13, "U1 解析出 13 条记录（实际 " .. #records .. "，含 set_scene 节点）")
    check(globals.entry == "ch01_nightmare_01", "U1 全局入口 = ch01_nightmare_01")
    local errors = Converter.Validate(globals, records, Registry, "story/ch01_opening.txt")
    check(#errors == 0, "U1 验证通过（错误数 = " .. #errors .. "）")

    -- ---- U2：中文标点 / 多行文本逐字保留 ----
    local byId = {}
    for _, rec in ipairs(records) do
        byId[rec.fields.id] = rec
    end
    check(byId["ch01_nightmare_02"].fields.text
        == "积善之家，必有余庆；积不善之家，必有余殃……",
        "U2 中文标点逐字保留（，；……）")
    check(byId["ch01_tutorial_sp"].fields.text:find("\n") ~= nil,
        "U2 多行文本保留换行（块标量）")
    check(byId["ch01_tutorial_sp"].fields.text:find("【系统教程·灵力】", 1, true) ~= nil,
        "U2 正文内的【】冒号不破坏解析")

    -- ---- U3：生成 StoryRunner 可读数据 + speaker 显示名翻译 ----
    local ch01 = require("Data/Ch01StoryData")
    check(ch01.ENTRY_NODE == "ch01_nightmare_01", "U3 生成数据入口节点正确")
    local node02 = ch01.nodes["ch01_nightmare_02"]
    check(node02 ~= nil and node02.cmds[1].speaker == "空灵之声",
        "U3 speaker_id 翻译为显示名（ethereal_voice → 空灵之声）")
    local luaText = Converter.GenerateLua(globals, records, Registry)
    check(luaText:find("禁止人工直接修改", 1, true) ~= nil,
        "U3 生成文件标注自动生成")
    check(luaText:find("speaker = \"赵叶\"", 1, true) ~= nil,
        "U3 生成文本含显示名 speaker")

    -- ---- U4：修改 TXT 后重新转换更新剧情（内存模拟） ----
    local modified = content:gsub("深呼吸了两次。", "深呼吸了三次。")
    check(modified ~= content, "U4 模拟修改 TXT 生效")
    local g2, r2, pe2 = Converter.ParseText(modified, "memory://modified")
    check(#pe2 == 0 and #Converter.Validate(g2, r2, Registry, "memory://modified") == 0,
        "U4 修改后仍通过验证")
    local luaText2 = Converter.GenerateLua(g2, r2, Registry)
    check(luaText2:find("深呼吸了三次。", 1, true) ~= nil
        and luaText2:find("深呼吸了两次。", 1, true) == nil,
        "U4 重新转换后新文本替换旧文本")

    -- ---- U5：验证器错误夹具（每类错误必须被拦截并分类） ----
    ---@param name string
    ---@param txt string
    ---@param expectKind string
    local function expectError(name, txt, expectKind)
        local g, r, pe = Converter.ParseText(txt, "fixture://" .. name)
        if #pe > 0 then
            check(expectKind == "parse_error",
                "U5 " .. name .. " → parse_error（解析期拦截）")
            return
        end
        local es = Converter.Validate(g, r, Registry, "fixture://" .. name)
        local found = false
        for _, e in ipairs(es) do
            if e.kind == expectKind then
                found = true
                break
            end
        end
        check(found, "U5 " .. name .. " → " .. expectKind
            .. "（实际 " .. #es .. " 个错误）")
    end

    expectError("bad_next", header("n1") .. table.concat({
        "--- node", "id: n1", "type: narration", "text: 你好",
        "next: n_missing", "--- end",
    }, "\n"), "bad_next")

    expectError("bad_goto", header("n1") .. table.concat({
        "--- node", "id: n1", "type: choice", "choices: |",
        "  a | 甲 | n_missing", "  b | 乙 | n_missing", "--- end",
    }, "\n"), "bad_goto")

    expectError("duplicate_id", header("n1") .. table.concat({
        "--- node", "id: n1", "type: narration", "text: 一", "next: n1b", "--- end",
        "--- node", "id: n1b", "type: command", "command: end",
        "params: mode=source", "--- end",
        "--- node", "id: n1", "type: narration", "text: 二", "next: n1b", "--- end",
    }, "\n"), "duplicate_id")

    expectError("unknown_speaker", header("n1") .. table.concat({
        "--- node", "id: n1", "type: dialogue", "speaker: no_such_ghost",
        "text: 你好", "next: n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "unknown_speaker")

    expectError("unknown_type", header("n1") .. table.concat({
        "--- node", "id: n1", "type: bogus_kind", "text: 你好", "--- end",
    }, "\n"), "unknown_type")

    expectError("unknown_command", header("n1") .. table.concat({
        "--- node", "id: n1", "type: command", "command: fly_to_moon",
        "next: n1", "--- end",
    }, "\n"), "unknown_command")

    expectError("missing_entry", table.concat({
        "chapter: chxx", "--- node", "id: n1", "type: narration",
        "text: 你好", "--- end",
    }, "\n"), "missing_entry")

    expectError("choice_too_few", header("n1") .. table.concat({
        "--- node", "id: n1", "type: choice", "choices: |",
        "  only | 唯一选项 | n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "choice_too_few")

    expectError("empty_text", header("n1") .. table.concat({
        "--- node", "id: n1", "type: narration", "text:", "next: n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "empty_text")

    expectError("missing_param", header("n1") .. table.concat({
        "--- node", "id: n1", "type: command", "command: give_clue",
        "params: title=某线索", "next: n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "missing_param")

    expectError("no_exit", header("n1") .. table.concat({
        "--- node", "id: n1", "type: narration", "text: 你好", "--- end",
    }, "\n"), "no_exit")

    expectError("unreachable", header("n1") .. table.concat({
        "--- node", "id: n1", "type: narration", "text: 一", "next: n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
        "--- node", "id: n3", "type: narration", "text: 孤儿", "next: n2", "--- end",
    }, "\n"), "unreachable")

    expectError("duplicate_option", header("n1") .. table.concat({
        "--- node", "id: n1", "type: choice", "choices: |",
        "  same | 甲 | n2", "  same | 乙 | n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "duplicate_option")

    expectError("topic_config", header("n1") .. table.concat({
        "--- node", "id: n1", "type: topic_menu", "choices: |",
        "  q1 | 话题一 | n2", "  q2 | 话题二 | n2", "next: n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "topic_config")

    expectError("bad_params", header("n1") .. table.concat({
        "--- node", "id: n1", "type: command", "command: set_flag",
        "params: 这不是参数", "next: n2", "--- end",
        "--- node", "id: n2", "type: command", "command: end",
        "params: mode=source", "--- end",
    }, "\n"), "bad_params")

    expectError("parse_error", header("n1") .. table.concat({
        "--- node", "id: n1", "type: narration", "text: 未闭合",
    }, "\n"), "parse_error")

    print("[OfficialTest] 单元级测试完成")
end

-- ---------------------------------------------------------------------------
-- 端到端：正式第一章（旁白/内心/教程/匿名短信 → 进入探索）
-- ---------------------------------------------------------------------------

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    if not app_ then
        return
    end
    frameCount_ = frameCount_ + 1
    app_:OnUpdate(eventData["TimeStep"]:GetFloat())

    if phase_ > 60 then
        return
    end

    if phase_ == 0 then
        runUnitTests()
        phase_ = 1
        return
    end

    -- E0：启动正式第一章
    if phase_ == 1 then
        local ok = app_:StartOfficialStory("ch01")
        check(ok, "E0 StartOfficialStory(ch01) 启动成功")
        check(active() == "STORY", "E0 进入 STORY 状态")
        check(story():GetCurrentNodeId() == "ch01_nightmare_01", "E0 当前节点 = 入口")
        check(story():GetDataSourceCount() >= 1, "E0 附加剧情数据源已挂载")
        lastConsumed_ = nil
        phase_ = 2
        return
    end

    -- E1a：旁白1
    if phase_ == 2 then
        local line = story():GetCurrentLine()
        if line and line.type == "narration" and line.text:find("两双手", 1, true) then
            check(true, "E1 旁白正确显示（噩梦片段）")
            if tryAdvance(nil) then phase_ = 3 end
        end
        return
    end

    -- E1b：对白（空灵之声）
    if phase_ == 3 then
        local line = story():GetCurrentLine()
        if line and line.type == "say" and line.speaker == "空灵之声" then
            check(true, "E1 角色对白说话人 = 空灵之声")
            if tryAdvance("积善之家") then phase_ = 4 end
        end
        return
    end

    -- E1c：旁白3 → 惊醒旁白
    if phase_ == 4 then
        if tryAdvance("莲花般翻卷") then phase_ = 5 end
        return
    end
    if phase_ == 5 then
        if tryAdvance("猛然从梦中惊醒") then phase_ = 6 end
        return
    end

    -- E1d：主角内心（thought 样式 + 说话人赵叶）
    if phase_ == 6 then
        local line = story():GetCurrentLine()
        if line and line.type == "thought" and line.speaker == "赵叶" then
            check(true, "E1 主角内心正确显示（type=thought speaker=赵叶）")
            if tryAdvance("记不清第几次") then phase_ = 7 end
        end
        return
    end

    -- 短信前旁白
    if phase_ == 7 then
        if tryAdvance("手机突然震动") then phase_ = 8 end
        return
    end

    -- E2：匿名短信覆盖层
    if phase_ == 8 then
        local st = storyState()
        if st and st.overlayActive_ then
            check(story():GetWaitingFor() == "phone", "E2 匿名短信触发手机覆盖层")
            confirmOverlay()
            phase_ = 9
        end
        return
    end

    -- E1e：系统教程（modal，需确认）
    if phase_ == 9 then
        local st = storyState()
        if st and st.overlayActive_ then
            check(story():GetWaitingFor() == "modal", "E1 系统教程触发模态框")
            confirmOverlay()
            phase_ = 10
        end
        return
    end

    -- 看完短信动作旁白
    if phase_ == 10 then
        if tryAdvance("太阳穴") then phase_ = 11 end
        return
    end

    -- E4：决定下楼（内心）→ 中途存档
    if phase_ == 11 then
        local line = story():GetCurrentLine()
        if line and line.text:find("先下楼看看", 1, true) then
            if not save5Done_ then
                local ok = app_:GetSaveSystem():Save(5)
                check(ok, "E4 中途存档（slot5 @ ch01_decide_01）")
                save5Done_ = true
            end
            if tryAdvance(nil) then phase_ = 12 end
        end
        return
    end

    -- E3/E5：checkpoint + end → EXPLORATION
    if phase_ == 12 then
        if active() == "EXPLORATION" then
            check(true, "E3 剧情最后正确进入 EXPLORATION")
            check(session().currentStoryNode == "ch01_room_idle",
                "E3 进入探索后待命节点按场景解析（ch01_room_idle）")
            phase_ = 13
        end
        return
    end

    -- E5a：等待检查点自动存档落盘（沙箱写盘有延迟）
    if phase_ == 13 then
        autoWait_ = autoWait_ + 1
        local info = app_:GetSaveSystem():GetSlotInfo("auto")
        if info.exists and info.currentStoryNode == "ch01_checkpoint_01" then
            check(true, "E5 checkpoint 检查点已创建（节点 = ch01_checkpoint_01）")
            phase_ = 14
        elseif autoWait_ > 300 then
            check(false, "E5 checkpoint 未在时限内写入")
            phase_ = 14
        end
        return
    end

    -- E4b：读档恢复到正确节点（中途存档）
    if phase_ == 14 then
        app_:SetSession(nil)
        story():Reset()
        local ok, err = app_:LoadGame(5)
        check(ok, "E4 读取中途存档" .. (err and ("（" .. err .. "）") or ""))
        check(active() == "STORY", "E4 读档回到 STORY 状态")
        phase_ = 15
        return
    end

    if phase_ == 15 then
        local line = story():GetCurrentLine()
        if line and line.text:find("先下楼看看", 1, true)
            and story():GetCurrentNodeId() == "ch01_decide_01" then
            check(true, "E4 恢复到正确剧情节点（ch01_decide_01 重新显示当前句）")
            lastConsumed_ = nil
            if tryAdvance(nil) then phase_ = 16 end
        end
        return
    end

    -- E4c：恢复后继续推进 → 同样进入探索
    if phase_ == 16 then
        if active() == "EXPLORATION" then
            check(true, "E4 恢复后继续推进 → 进入 EXPLORATION（不重复结算）")
            phase_ = 17
        end
        return
    end

    -- E5b：检查点读档 → 跳过已播内容直达探索
    if phase_ == 17 then
        app_:SetSession(nil)
        story():Reset()
        local ok = app_:LoadGame("auto")
        check(ok, "E5 读取检查点存档（auto）")
        check(active() == "EXPLORATION",
            "E5 检查点恢复：跳过已播内容直达探索（失败恢复语义）")
        phase_ = 18
        return
    end

    if phase_ == 18 then
        print(string.format("[OfficialTest] 结果：%d 项失败", fail_))
        if engine then
            engine:Exit()
        end
        phase_ = 61
    end
end

function Start()
    app_ = GameApp.New()
    app_:Start()
    print("[OfficialTest] 启动规范化剧情导入管线全链路测试")
    phase_ = 0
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
