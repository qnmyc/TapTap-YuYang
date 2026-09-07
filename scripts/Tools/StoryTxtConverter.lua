-- ============================================================================
-- StoryTxtConverter：规范化剧情 TXT 读取 / 验证 / 转换工具
-- 管线：策划原始 TXT（docs/，不读取不改写）
--         → 人工整理为规范化剧情 TXT（story/*.txt）
--         → 本工具：解析 → 验证（0 错误才放行）→ 生成 StoryRunner 新格式 Lua 数据
--         → 游戏读取生成结果（Data/OfficialStoryData 注册）
--
-- 格式规范：docs/story-txt-spec.md；人工填写说明：docs/story-txt-guide.md
--
-- 用法（headless 运行）：
--   UrhoXRuntime Tools/StoryTxtConverter.lua -tapcode_dir=<项目根> -tool_mode \
--       -skip_login [-input=story/ch01_opening.txt] [-validate]
--   -validate 只验证并写报告；缺省 = 验证通过后生成 Lua 数据。
--   验证存在任何错误时拒绝生成（禁止静默跳过）。
--
-- 也可作为模块被测试引用（require "Tools/StoryTxtConverter"）。
-- ============================================================================

local M = {}

-- ---------------------------------------------------------------------------
-- 常量
-- ---------------------------------------------------------------------------

-- 记录类型 → 必填字段（文本类；选项/指令类单独检查）
-- 正式文本类型（统一规格）：zhao_ye / other_character / narration 三种。
--   zhao_ye        赵叶说的话或内心想法（speaker 可省略，默认 zhao_ye）
--   other_character 其他角色说的话或内心想法（speaker 必填）
--   narration      环境、动作、镜头与叙述
-- 可选字段 delivery: spoken | thought 只影响映射到 say/thought 表现，不新增文本类型。
-- dialogue / inner 是旧别名（既有 TXT 兼容；dialogue=spoken、inner=thought）。
local TEXT_TYPES = {
    narration = true, zhao_ye = true, other_character = true,
    dialogue = true, inner = true,
    tutorial = true, toast = true, banner = true,
}
local NEEDS_SPEAKER = { other_character = true, dialogue = true, inner = true }
local DELIVERY_VALUES = { spoken = true, thought = true }

local ALL_TYPES = {
    narration = true, zhao_ye = true, other_character = true,
    dialogue = true, inner = true,
    tutorial = true, toast = true, banner = true,
    choice = true, topic_menu = true, command = true,
}

-- 指令表：已知 command → 必填 params（验证用）
local KNOWN_COMMANDS = {
    set_flag = { "key" },
    ["goto"] = { "node" },
    call = { "node" },
    ["return"] = {},
    condition = { "flag", "then" },
    system_message = { "mode", "text" },
    phone = { "text" },
    document = { "doc_id", "title", "body" },
    checkpoint = {},
    enter_state = { "state" },
    set_scene = { "scene" },
    auto_reload = {},
    ["end"] = { "mode" },
    set_yinyang = { "mode" },
    set_yinyang_available = { "available" },
    require_yinyang = {},
    -- 占位/正式指令（FormalStoryCommands 注册，正式接口保留）
    give_clue = { "clue_id", "title" },
    unlock_lore = { "lore_id", "title" },
    give_item = { "item_id" },
    safehouse = { "action" },
    battle_stub = { "battle_id" },
}

-- 终止型指令（无 next 也合法）
local function isTerminalCommand(command, params)
    if command == "end" or command == "return" then
        return true
    end
    if command == "enter_state" and params and params.terminal == "true" then
        return true
    end
    return false
end

-- 跳转型指令（目标在 params，不用 next）
local JUMP_COMMANDS = { ["goto"] = true, call = true, auto_reload = true }

-- ---------------------------------------------------------------------------
-- 小工具
-- ---------------------------------------------------------------------------

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function splitLines(content)
    -- 去 UTF-8 BOM
    if content:sub(1, 3) == "\xEF\xBB\xBF" then
        content = content:sub(4)
    end
    local lines = {}
    for line in (content .. "\n"):gmatch("(.-)\n") do
        if line:sub(-1) == "\r" then
            line = line:sub(1, -2)
        end
        lines[#lines + 1] = line
    end
    -- 末尾补的空行去掉
    if #lines > 0 and lines[#lines] == "" then
        table.remove(lines)
    end
    return lines
end

--- 解析 params 字符串 `k=v, k=v` → table；出错返回 nil + 原因
local function parseParams(str)
    local params = {}
    if str == nil or trim(str) == "" then
        return params, nil
    end
    for _, part in ipairs((function()
        local t = {}
        for seg in str:gmatch("[^,]+") do
            t[#t + 1] = seg
        end
        return t
    end)()) do
        part = trim(part)
        if part ~= "" then
            local eq = part:find("=")
            if not eq then
                return nil, "参数片段缺少 '=': " .. part
            end
            local k = trim(part:sub(1, eq - 1))
            local v = trim(part:sub(eq + 1))
            if not k:match("^[%a_][%w_]*$") then
                return nil, "参数名非法: " .. k
            end
            if v:find(",") then
                return nil, "参数值不得包含半角逗号: " .. k
            end
            params[k] = v
        end
    end
    return params, nil
end

-- ---------------------------------------------------------------------------
-- 解析器（逐块；不猜测正文标点）
-- ---------------------------------------------------------------------------

--- 解析规范化剧情 TXT 文本。
---@param content string
---@param sourceName string 报告用的源文件名
---@return table globals, table[] records, table[] errors
function M.ParseText(content, sourceName)
    local globals, records, errors = {}, {}, {}
    ---@param lineNo integer
    ---@param kind string
    ---@param reason string
    local function perr(lineNo, kind, reason)
        errors[#errors + 1] = {
            file = sourceName, source_index = "", node_id = "?",
            kind = kind, reason = reason,
            fix = "修正第 " .. lineNo .. " 行附近的格式",
            line = lineNo,
        }
    end

    local lines = splitLines(content)
    local i, n = 1, #lines
    local block = nil          -- 当前记录 { fields={}, order={}, line=, blockField=, blockLines={} }
    local blockKey = nil       -- 正在收集的块标量字段名

    local function closeBlockScalar()
        if block and blockKey then
            -- 去掉尾部空行
            local bl = block.blockLines
            while #bl > 0 and trim(bl[#bl]) == "" do
                table.remove(bl)
            end
            block.fields[blockKey] = table.concat(bl, "\n")
            block.blockLines = nil
            blockKey = nil
        end
    end

    local function closeBlock(lineNo)
        closeBlockScalar()
        if block then
            block.lineEnd = lineNo
            records[#records + 1] = block
            block = nil
        end
    end

    while i <= n do
        local raw = lines[i]
        local line = trim(raw)

        -- 块标量收集中的续行判定
        if block and blockKey then
            if raw:match("^ ") then
                -- 缩进行：去掉至多 2 个前导空格
                local s = raw
                if s:sub(1, 2) == "  " then
                    s = s:sub(3)
                elseif s:sub(1, 1) == " " then
                    s = s:sub(2)
                end
                block.blockLines[#block.blockLines + 1] = s
                i = i + 1
            elseif line == "" then
                block.blockLines[#block.blockLines + 1] = ""
                i = i + 1
            else
                closeBlockScalar() -- 非缩进非空行：块标量结束，重新处理本行
            end
            if block and blockKey then
                goto continue
            end
            if not block then
                goto continue
            end
        end

        if line == "" then
            i = i + 1
        elseif line:sub(1, 1) == "#" then
            i = i + 1
        elseif line == "--- node" then
            if block then
                perr(i, "parse_error", "上一条记录未以 --- end 结束")
                closeBlock(i)
            end
            block = { fields = {}, order = {}, line = i }
            i = i + 1
        elseif line == "--- end" then
            if not block then
                perr(i, "parse_error", "--- end 没有对应的 --- node")
            else
                closeBlock(i)
            end
            i = i + 1
        else
            local key, value = line:match("^([%a_][%w_]*):%s*(.*)$")
            if not key then
                perr(i, "parse_error", "无法解析的行（应为 键: 值 / --- node / --- end）")
                i = i + 1
            else
                value = trim(value)
                if block then
                    if block.fields[key] ~= nil then
                        perr(i, "parse_error", "字段重复: " .. key)
                    else
                        if value == "|" then
                            if key ~= "text" and key ~= "choices" and key ~= "notes" then
                                perr(i, "parse_error", "字段 " .. key .. " 不允许块标量")
                            else
                                blockKey = key
                                block.blockLines = {}
                            end
                        else
                            block.fields[key] = value
                            block.order[#block.order + 1] = key
                        end
                    end
                else
                    if key == "chapter" or key == "entry" or key == "source_file"
                        or key == "data_name" or key == "extern" then
                        globals[key] = value
                    else
                        perr(i, "parse_error", "未知全局字段: " .. key)
                    end
                end
                i = i + 1
            end
        end
        ::continue::
    end
    if block then
        perr(n, "parse_error", "文件末尾仍有未闭合的记录（缺 --- end）")
        closeBlock(n)
    end
    return globals, records, errors
end

--- 读取规范化 TXT 文件（引擎沙箱 File API）
---@param path string
---@return string|nil content, string|nil err
function M.LoadTxtFile(path)
    if not fileSystem:FileExists(path) then
        return nil, "文件不存在: " .. path
    end
    local file = File(path, FILE_READ)
    if not file or not file:IsOpen() then
        return nil, "无法打开文件: " .. path
    end
    local content = file:ReadString()
    file:Close()
    return content, nil
end

--- 写文件。
--- ⚠️ 引擎 File:WriteString 会追加 C 字符串终止符 \0（实测），
--- 生成的 .lua 文件带尾部 NUL 会导致 require LoadChunk 失败；
--- 因此按行使用 WriteLine（写 CRLF，无 NUL；Lua 解析器兼容 \r\n）。
---@param path string
---@param content string
---@return boolean ok, string|nil err
function M.WriteFile(path, content)
    local ok, err = pcall(function()
        local file = File(path, FILE_WRITE)
        if not file or not file:IsOpen() then
            error("无法打开输出文件")
        end
        for line in (content .. "\n"):gmatch("(.-)\n") do
            if line:sub(-1) == "\r" then
                line = line:sub(1, -2)
            end
            file:WriteLine(line)
        end
        file:Close()
    end)
    if not ok then
        return false, tostring(err)
    end
    return true, nil
end

-- ---------------------------------------------------------------------------
-- 选项行解析（`id | 文字 | 目标` [+ 效果列]）
-- ---------------------------------------------------------------------------

--- 解析 choices 块文本为选项列表
---@param choicesText string
---@return table[] options { id, text, goto, extra?, raw, lineOffset }
---@return table[] problems 行级错误描述
function M.ParseChoices(choicesText)
    local options, problems = {}, {}
    local lineOffset = 0
    for rawLine in (choicesText .. "\n"):gmatch("(.-)\n") do
        lineOffset = lineOffset + 1
        local line = trim(rawLine)
        if line ~= "" then
            local parts = {}
            for seg in line:gmatch("[^|]+") do
                parts[#parts + 1] = trim(seg)
            end
            if #parts < 3 then
                problems[#problems + 1] = {
                    lineOffset = lineOffset,
                    reason = "选项行字段不足 3 段（选项id | 选项文字 | 目标节点）: " .. line,
                }
            else
                options[#options + 1] = {
                    id = parts[1], text = parts[2], ["goto"] = parts[3],
                    extra = parts[4], raw = line, lineOffset = lineOffset,
                }
            end
        end
    end
    return options, problems
end

-- ---------------------------------------------------------------------------
-- 验证器
-- ---------------------------------------------------------------------------

--- 验证解析结果。返回错误列表（空 = 通过）。
---@param globals table
---@param records table[]
---@param registry table StoryRegistry（speakers/clues/lore/documents/scenes）
---@param sourceFile string
---@return table[] errors
function M.Validate(globals, records, registry, sourceFile)
    local errs = {}
    ---@param rec table|nil
    ---@param kind string
    ---@param reason string
    ---@param fix string
    local function verr(rec, kind, reason, fix)
        errs[#errs + 1] = {
            file = sourceFile,
            source_index = rec and rec.fields.source_index or "",
            node_id = rec and rec.fields.id or "?",
            kind = kind, reason = reason, fix = fix,
        }
    end

    -- 全局：入口
    if not globals.chapter or globals.chapter == "" then
        verr(nil, "missing_field", "缺少全局字段 chapter", "文件头补充 chapter: <章节标识>")
    end
    local entryMissing = false
    if not globals.entry or globals.entry == "" then
        entryMissing = true
        verr(nil, "missing_entry", "缺少剧情入口（全局字段 entry）", "文件头补充 entry: <入口节点id>")
    end

    -- 单记录字段检查 + 建索引
    local byId = {}
    for _, rec in ipairs(records) do
        local f = rec.fields
        local id = f.id
        if not id or id == "" then
            verr(rec, "missing_field", "缺少必填字段 id", "为记录补充唯一节点 ID")
        elseif not id:match("^[a-z][a-z0-9_]*$") then
            verr(rec, "bad_params", "节点 ID 非法（要求小写字母开头蛇形命名）: " .. id,
                "改用如 ch01_xxx_01 的命名")
        else
            if byId[id] then
                verr(rec, "duplicate_id", "重复节点 ID: " .. id, "节点 ID 必须全局唯一，请改名")
            else
                byId[id] = rec
            end
            if globals.chapter and id:sub(1, #globals.chapter + 1) ~= globals.chapter .. "_" then
                verr(rec, "bad_params",
                    "节点 ID 未以章节前缀开头: " .. id .. "（章节 " .. globals.chapter .. "）",
                    "节点 ID 建议以 " .. globals.chapter .. "_ 开头")
            end
        end
        local t = f.type
        if not t or t == "" then
            verr(rec, "missing_field", "缺少必填字段 type", "补充 type（narration/dialogue/inner/...）")
        elseif not ALL_TYPES[t] then
            verr(rec, "unknown_type", "不支持的节点类型: " .. tostring(t),
                "改用 narration/dialogue/inner/tutorial/toast/banner/choice/topic_menu/command")
        end
    end

    -- 外部节点声明（extern: a,b,c）：跳转目标在其他章节文件，存在性放行
    local externSet = {}
    if globals.extern then
        for seg in tostring(globals.extern):gmatch("[^,%s]+") do
            externSet[seg] = true
        end
    end

    local function nodeExists(id)
        return byId[id] ~= nil or externSet[id] == true
    end

    for _, rec in ipairs(records) do
        local f = rec.fields
        local t = f.type
        if t == nil or not ALL_TYPES[t] then
            goto continue_validate
        end

        -- 文本类
        if TEXT_TYPES[t] then
            local text = f.text
            if text == nil then
                verr(rec, "missing_field", "文本节点缺少 text 字段", "补充 text（玩家可见正文）")
            elseif trim(text) == "" then
                verr(rec, "empty_text", "文本节点 text 为空", "补充正文或拆分后删除空节点")
            end
            if NEEDS_SPEAKER[t] or (t == "zhao_ye" and f.speaker and f.speaker ~= "") then
                local sp = f.speaker
                if not sp or sp == "" then
                    verr(rec, "missing_field", t .. " 节点缺少 speaker", "补充稳定 speaker_id")
                elseif registry and registry.speakers and not registry.speakers[sp] then
                    verr(rec, "unknown_speaker", "未登记的说话人: " .. sp,
                        "在 scripts/Data/StoryRegistry.lua speakers 表登记该角色")
                elseif t == "zhao_ye" and sp ~= "zhao_ye" then
                    verr(rec, "bad_params", "zhao_ye 类型节点 speaker 必须是 zhao_ye: " .. sp,
                        "其他角色请改用 other_character 类型")
                end
            end
            if f.delivery and f.delivery ~= "" and not DELIVERY_VALUES[f.delivery] then
                verr(rec, "bad_params", "delivery 取值非法: " .. f.delivery,
                    "delivery 只允许 spoken 或 thought（可省略）")
            end
            -- 出口
            if not f.next or f.next == "" then
                verr(rec, "no_exit", "非终止节点没有出口（缺 next）",
                    "补充 next 指向下一节点，或改为终止指令节点")
            end
        end

        -- 选项类（topic_menu 必须写 next = 话题结束去向，见 topic_config 检查）
        if t == "choice" or t == "topic_menu" then
            if t == "choice" and f.next and f.next ~= "" then
                verr(rec, "choice_config", "选项节点不应写 next（去向由选项 goto 决定）",
                    "删除 next，把去向写进每个选项")
            end
            if not f.choices or f.choices == "" then
                verr(rec, "missing_field", "选项节点缺少 choices 字段",
                    "补充 choices 块（每行：选项id | 选项文字 | 目标节点）")
            else
                local options, problems = M.ParseChoices(f.choices)
                for _, p in ipairs(problems) do
                    verr(rec, "choice_config", p.reason, "选项行需为 3 段：选项id | 选项文字 | 目标节点")
                end
                if #options < 2 then
                    verr(rec, "choice_too_few", "选择分支不足两个选项（当前 " .. #options .. "）",
                        "至少提供 2 个选项")
                end
                local seenOpt = {}
                for _, opt in ipairs(options) do
                    if seenOpt[opt.id] then
                        verr(rec, "duplicate_option", "重复的选项 ID: " .. opt.id, "选项 ID 需唯一")
                    end
                    seenOpt[opt.id] = true
                    if opt.text == "" then
                        verr(rec, "choice_config", "选项文字为空: " .. opt.id, "补充选项文字")
                    end
                    if not nodeExists(opt["goto"]) then
                        verr(rec, "bad_goto", "选项目标节点不存在: " .. opt["goto"],
                            "检查目标节点 ID 拼写或先创建该节点")
                    end
                end
            end
            if t == "topic_menu" then
                if f.menu_mode ~= "free" then
                    verr(rec, "topic_config", "自由话题组缺少 menu_mode: free",
                        "补充 menu_mode: free（自由顺序话题菜单）")
                end
                if not f.next or f.next == "" then
                    verr(rec, "topic_config", "自由话题组缺少 next（话题全部结束后的去向）",
                        "补充 next 指向话题结束后的剧情节点")
                elseif not nodeExists(f.next) then
                    verr(rec, "bad_next", "next 目标节点不存在: " .. f.next,
                        "检查目标节点 ID 拼写或先创建该节点")
                end
            end
        end

        -- 指令类
        if t == "command" then
            local command = f.command
            if not command or command == "" then
                verr(rec, "missing_field", "command 节点缺少 command 字段", "补充指令名")
            elseif not KNOWN_COMMANDS[command] then
                verr(rec, "unknown_command", "不支持的 command: " .. command,
                    "见 docs/story-txt-spec.md §7 指令表；新指令需先在工具与运行时登记")
            else
                local params, perr2 = parseParams(f.params)
                if not params then
                    verr(rec, "bad_params", perr2 or "params 格式错误",
                        "params 写法：键=值, 键=值（值内不得含半角逗号）")
                    params = {}
                end
                rec.parsedParams = params
                for _, need in ipairs(KNOWN_COMMANDS[command]) do
                    if params[need] == nil or params[need] == "" then
                        verr(rec, "missing_param",
                            "command " .. command .. " 缺少必要参数: " .. need,
                            "在 params 中补充 " .. need .. "=...")
                    end
                end
                -- 注册表引用检查
                if command == "give_clue" and params.clue_id and registry and registry.clues
                    and not registry.clues[params.clue_id] then
                    verr(rec, "bad_params", "线索未登记: " .. params.clue_id,
                        "在 StoryRegistry.lua clues 表登记该线索")
                end
                if command == "unlock_lore" and params.lore_id and registry and registry.lore
                    and not registry.lore[params.lore_id] then
                    verr(rec, "bad_params", "世界观条目未登记: " .. params.lore_id,
                        "在 StoryRegistry.lua lore 表登记该条目")
                end
                if command == "set_scene" and params.scene and registry and registry.scenes
                    and not registry.scenes[params.scene] then
                    verr(rec, "bad_params", "场景未登记: " .. params.scene,
                        "在 StoryRegistry.lua scenes 表登记该场景")
                end
                if command == "document" and params.doc_id and registry and registry.documents
                    and not registry.documents[params.doc_id] then
                    verr(rec, "bad_params", "文档未登记: " .. params.doc_id,
                        "在 StoryRegistry.lua documents 表登记该文档")
                end
                if command == "enter_state" and params.state == "" then
                    verr(rec, "missing_param", "enter_state 缺少 state", "补充 state=状态名")
                end
                -- 跳转目标存在性
                local jumpTargets = {}
                if command == "goto" or command == "call" then
                    jumpTargets[#jumpTargets + 1] = params.node
                elseif command == "condition" then
                    jumpTargets[#jumpTargets + 1] = params["then"]
                    if params["else"] then
                        jumpTargets[#jumpTargets + 1] = params["else"]
                    end
                elseif command == "require_yinyang" then
                    if params["then"] then jumpTargets[#jumpTargets + 1] = params["then"] end
                    if params["else"] then jumpTargets[#jumpTargets + 1] = params["else"] end
                elseif command == "end" and params.mode == "node" then
                    jumpTargets[#jumpTargets + 1] = params.node
                end
                for _, target in ipairs(jumpTargets) do
                    if target and not nodeExists(target) then
                        verr(rec, "bad_goto", "跳转目标节点不存在: " .. target,
                            "检查目标节点 ID 拼写或先创建该节点")
                    end
                end
                -- 出口检查
                if not isTerminalCommand(command, params) and not JUMP_COMMANDS[command] then
                    if not f.next or f.next == "" then
                        verr(rec, "no_exit",
                            "非终止指令 " .. command .. " 没有出口（缺 next）",
                            "补充 next 指向指令执行后的下一节点")
                    end
                end
            end
        end

        -- next 目标存在性（所有带 next 的记录）
        if f.next and f.next ~= "" and t ~= "topic_menu" then
            if not nodeExists(f.next) then
                verr(rec, "bad_next", "next 目标节点不存在: " .. f.next,
                    "检查目标节点 ID 拼写或先创建该节点")
            elseif f.id and f.next == f.id then
                verr(rec, "bad_next", "next 指向自身形成死循环: " .. f.id,
                    "next 必须指向其他节点")
            end
        end

        ::continue_validate::
    end

    -- 入口存在性
    if not entryMissing and not byId[globals.entry] then
        verr(nil, "missing_entry", "入口节点不存在: " .. globals.entry,
            "entry 必须指向本文件内已定义的节点")
    end

    -- 可达性（BFS）。外部入口 = 全局 entry + Registry 登记的外部触发节点
    -- （调查物品 first/repeat_node：由 EXPLORATION 点击触发）+ extern 声明的
    -- 其他文件节点（如各场景待命节点，由 StoryState end→EXPLORATION 解析）。
    if not entryMissing and byId[globals.entry] then
        local reached = {}
        local queue = { globals.entry }
        reached[globals.entry] = true
        local function seed(target)
            if target and byId[target] and not reached[target] then
                reached[target] = true
                queue[#queue + 1] = target
            end
        end
        if registry and registry.investigate_items then
            for _, item in pairs(registry.investigate_items) do
                seed(item.first_node)
                seed(item.repeat_node)
            end
        end
        for externId in pairs(externSet) do
            seed(externId)
        end
        while #queue > 0 do
            local id = table.remove(queue, 1)
            local rec = byId[id]
            if rec then
                local targets = {}
                local f = rec.fields
                if f.next and f.next ~= "" then
                    targets[#targets + 1] = f.next
                end
                if f.choices and f.choices ~= "" then
                    local options = M.ParseChoices(f.choices)
                    for _, opt in ipairs(options) do
                        targets[#targets + 1] = opt["goto"]
                    end
                end
                if rec.parsedParams then
                    local p = rec.parsedParams
                    -- enter_state.node = 进入目标状态后播放的节点（terminal 入口）
                    if p.node then targets[#targets + 1] = p.node end
                    if p["then"] then targets[#targets + 1] = p["then"] end
                    if p["else"] then targets[#targets + 1] = p["else"] end
                end
                for _, target in ipairs(targets) do
                    if byId[target] and not reached[target] then
                        reached[target] = true
                        queue[#queue + 1] = target
                    end
                end
            end
        end
        for id, rec in pairs(byId) do
            if not reached[id] then
                verr(rec, "unreachable", "从入口无法抵达该节点: " .. id,
                    "补充指向该节点的 next/goto/选项，或删除孤立节点")
            end
        end
    end

    return errs
end

--- 生成验证报告文本（TSV：源文件/source_index/node_id/错误类型/原因/建议）
---@param errors table[]
---@param sourceFile string
---@return string
function M.FormatReport(errors, sourceFile)
    local out = {}
    out[#out + 1] = "源文件\tsource_index\tnode_id\t错误类型\t错误原因\t建议修复方式"
    for _, e in ipairs(errors) do
        out[#out + 1] = table.concat({
            e.file or sourceFile,
            e.source_index or "",
            e.node_id or "?",
            e.kind or "?",
            e.reason or "",
            e.fix or "",
        }, "\t")
    end
    if #errors == 0 then
        out[#out + 1] = "（无错误）"
    end
    return table.concat(out, "\n")
end

-- ---------------------------------------------------------------------------
-- 转换器：记录 → StoryRunner 新格式（cmds）Lua 数据文本
-- ---------------------------------------------------------------------------

local function luaEscape(s)
    s = s:gsub("\\", "\\\\")
    s = s:gsub("\"", "\\\"")
    s = s:gsub("\n", "\\n")
    return s
end

local function luaString(s)
    return "\"" .. luaEscape(s) .. "\""
end

--- 参数值类型化（true/false/数字/字符串）
local function typedValue(v)
    if v == "true" then
        return true
    elseif v == "false" then
        return false
    end
    local num = tonumber(v)
    if num then
        return num
    end
    return v
end

--- 序列化 Lua 值（多行可读格式）
local function serialize(value, indent)
    indent = indent or ""
    local tv = type(value)
    if tv == "string" then
        return luaString(value)
    elseif tv == "boolean" then
        return value and "true" or "false"
    elseif tv == "number" then
        return tostring(value)
    elseif tv == "table" then
        -- 数组？
        local isArray = true
        local count = 0
        for k in pairs(value) do
            count = count + 1
            if type(k) ~= "number" then
                isArray = false
                break
            end
        end
        if isArray and count == #value then
            if #value == 0 then
                return "{}"
            end
            local parts = {}
            local sub = indent .. "        "
            for _, item in ipairs(value) do
                parts[#parts + 1] = sub .. serialize(item, sub)
            end
            return "{\n" .. table.concat(parts, ",\n") .. ",\n" .. indent .. "    }"
        else
            local keys = {}
            for k in pairs(value) do
                keys[#keys + 1] = k
            end
            table.sort(keys, function(a, b)
                return tostring(a) < tostring(b)
            end)
            if #keys == 0 then
                return "{}"
            end
            local parts = {}
            local sub = indent .. "    "
            for _, k in ipairs(keys) do
                local keyText
                if type(k) == "string" and k:match("^[%a_][%w_]*$") and k ~= "goto" then
                    keyText = k
                else
                    keyText = "[" .. luaString(tostring(k)) .. "]"
                end
                parts[#parts + 1] = sub .. keyText .. " = " .. serialize(value[k], sub)
            end
            return "{\n" .. table.concat(parts, ",\n") .. ",\n" .. indent .. "}"
        end
    end
    return "nil"
end

--- 说话人稳定 ID → 显示名（转换期翻译；运行时不依赖注册表）
---@param registry table|nil
---@param speakerId string
---@return string
local function displayName(registry, speakerId)
    if registry and registry.speakers and registry.speakers[speakerId] then
        return registry.speakers[speakerId].display_name or speakerId
    end
    return speakerId
end

--- 把一条记录转换为 cmds 列表（纯数据）
---@param rec table
---@param globals table
---@param registry table|nil StoryRegistry（speaker 显示名翻译用）
---@return table[] cmds
function M.RecordToCmds(rec, globals, registry)
    local f = rec.fields
    local t = f.type
    local cmds = {}
    local function addNext()
        if f.next and f.next ~= "" then
            cmds[#cmds + 1] = { type = "goto", node = f.next }
        end
    end

    if t == "narration" then
        cmds[#cmds + 1] = { type = "narration", text = f.text }
        addNext()
    elseif t == "zhao_ye" or t == "other_character" or t == "dialogue" or t == "inner" then
        -- 统一规格三文本类型：zhao_ye / other_character（+旧别名 dialogue/inner）。
        -- delivery: spoken|thought 决定内部表现指令 say/thought（缺省：inner=thought，
        -- 其余=spoken）。zhao_ye 未写 speaker 时默认 zhao_ye。
        local speakerId = f.speaker
        if (not speakerId or speakerId == "") and t == "zhao_ye" then
            speakerId = "zhao_ye"
        end
        local delivery = f.delivery
        if not delivery or delivery == "" then
            delivery = (t == "inner") and "thought" or "spoken"
        end
        local lineType = (delivery == "thought") and "thought" or "say"
        cmds[#cmds + 1] = {
            type = lineType,
            speaker = displayName(registry, speakerId),
            text = f.text,
        }
        addNext()
    elseif t == "tutorial" then
        cmds[#cmds + 1] = { type = "system_message", mode = "modal", text = f.text }
        addNext()
    elseif t == "toast" then
        cmds[#cmds + 1] = { type = "system_message", mode = "toast", text = f.text }
        addNext()
    elseif t == "banner" then
        cmds[#cmds + 1] = { type = "system_message", mode = "banner", text = f.text }
        addNext()
    elseif t == "choice" or t == "topic_menu" then
        local options = M.ParseChoices(f.choices)
        local cmdOptions = {}
        for _, opt in ipairs(options) do
            local o = {
                id = opt.id,
                text = opt.text,
                ["goto"] = opt["goto"],
            }
            if t == "topic_menu" then
                -- 自由话题：选中即标记完成；菜单选项用 visibleIf 隐藏已选话题。
                -- 用 not_exists：未设置（nil）= 未问 = 可见；is_false 只对显式 false。
                o.effects = { { type = "set_flag", key = "topic_" .. opt.id .. "_done", value = true } }
                o.visibleIf = { flag = "topic_" .. opt.id .. "_done", op = "not_exists" }
            end
            cmdOptions[#cmdOptions + 1] = o
        end
        if t == "topic_menu" then
            -- 「结束提问」出口选项（去向 = 话题组 next）。
            -- 完成门控：全部话题问完（topic_<id>_done 均为 true）才可选。
            local allDone = {}
            for _, opt in ipairs(options) do
                allDone[#allDone + 1] = {
                    flag = "topic_" .. opt.id .. "_done",
                    op = "is_true",
                }
            end
            cmdOptions[#cmdOptions + 1] = {
                id = "finish_topics",
                text = "结束提问",
                ["goto"] = f.next,
                enabledIf = { all = allDone },
            }
        end
        cmds[#cmds + 1] = { type = "choice", options = cmdOptions }
        -- choice 不加 goto（去向在选项内；topic_menu 的 next 已被结束选项使用）
    elseif t == "command" then
        local command = f.command
        local p = rec.parsedParams or {}
        if command == "set_flag" then
            local value = p.value ~= nil and typedValue(p.value) or true
            cmds[#cmds + 1] = { type = "set_flag", key = p.key, value = value }
        elseif command == "goto" then
            cmds[#cmds + 1] = { type = "goto", node = p.node }
        elseif command == "call" then
            cmds[#cmds + 1] = { type = "call", node = p.node }
        elseif command == "return" then
            cmds[#cmds + 1] = { type = "return" }
        elseif command == "condition" then
            local cmd = {
                type = "condition",
                flag = p.flag,
                op = p.op or "exists",
                then_goto = p["then"],
            }
            if p.value ~= nil then
                cmd.value = typedValue(p.value)
            end
            if p["else"] then
                cmd.else_goto = p["else"]
            end
            cmds[#cmds + 1] = cmd
        elseif command == "system_message" then
            cmds[#cmds + 1] = { type = "system_message", mode = p.mode, text = p.text }
        elseif command == "phone" then
            local cmd = {
                type = "show_phone",
                text = p.text,
                anonymous = p.anonymous == "true",
                requireConfirm = true,
            }
            if p.sender then
                cmd.sender = p.sender
            end
            cmds[#cmds + 1] = cmd
        elseif command == "document" then
            cmds[#cmds + 1] = {
                type = "show_document",
                docId = p.doc_id,
                title = p.title,
                body = p.body,
            }
        elseif command == "checkpoint" then
            cmds[#cmds + 1] = { type = "checkpoint" }
        elseif command == "set_scene" then
            cmds[#cmds + 1] = { type = "set_scene", scene = p.scene }
        elseif command == "auto_reload" then
            cmds[#cmds + 1] = { type = "auto_reload" }
        elseif command == "enter_state" then
            local cmd = { type = "enter_state", state = p.state }
            if p.terminal == "true" then
                cmd.terminal = true
            end
            if p.node then
                cmd.node = p.node
            end
            cmds[#cmds + 1] = cmd
        elseif command == "end" then
            local cmd = { type = "end", mode = p.mode }
            if p.state then
                cmd.state = p.state
            end
            if p.node then
                cmd.node = p.node
            end
            cmds[#cmds + 1] = cmd
        elseif command == "set_yinyang" then
            cmds[#cmds + 1] = { type = "set_yinyang", mode = p.mode }
        elseif command == "set_yinyang_available" then
            cmds[#cmds + 1] = { type = "set_yinyang_available", available = p.available == "true" }
        elseif command == "require_yinyang" then
            local cmd = { type = "require_yinyang" }
            if p["then"] then cmd.then_goto = p["then"] end
            if p["else"] then cmd.else_goto = p["else"] end
            cmds[#cmds + 1] = cmd
        else
            -- 占位指令：原样透传参数（FormalStoryCommands 运行时消费）
            local cmd = { type = command }
            for k, v in pairs(p) do
                cmd[k] = typedValue(v)
            end
            cmds[#cmds + 1] = cmd
        end
        if not (isTerminalCommand(command, p) or JUMP_COMMANDS[command] or command == "return") then
            addNext()
        end
    end
    return cmds
end

--- 生成 Lua 数据文件文本（全部记录；调用前必须已通过验证）
---@param globals table
---@param records table[]
---@param registry table|nil
---@return string
function M.GenerateLua(globals, records, registry)
    local out = {}
    out[#out + 1] = "-- ============================================================================"
    out[#out + 1] = "-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!"
    out[#out + 1] = "-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。"
    out[#out + 1] = "-- 来源: " .. tostring(globals.source_file or "未知")
    out[#out + 1] = "-- 章节: " .. tostring(globals.chapter)
    out[#out + 1] = "-- 生成时间: " .. os.date("%Y-%m-%d %H:%M:%S")
    out[#out + 1] = "-- ============================================================================"
    out[#out + 1] = ""
    out[#out + 1] = "local M = {}"
    out[#out + 1] = ""
    out[#out + 1] = "M.chapter = " .. luaString(globals.chapter)
    out[#out + 1] = "M.source_file = " .. luaString(globals.source_file or "")
    out[#out + 1] = "M.ENTRY_NODE = " .. luaString(globals.entry)
    out[#out + 1] = ""
    out[#out + 1] = "M.nodes = {}"
    out[#out + 1] = ""
    for _, rec in ipairs(records) do
        local f = rec.fields
        local node = { id = f.id, cmds = M.RecordToCmds(rec, globals, registry) }
        if f.background and f.background ~= "" then
            node.background = f.background
        end
        out[#out + 1] = "M.nodes[" .. luaString(f.id) .. "] = " .. serialize(node, "")
        out[#out + 1] = ""
    end
    out[#out + 1] = "return M"
    out[#out + 1] = ""
    return table.concat(out, "\n")
end

-- ---------------------------------------------------------------------------
-- CLI 入口（headless 直接运行本文件）
-- ---------------------------------------------------------------------------

local function runCli()
    local args = {}
    local ok, rawArgs = pcall(GetArguments)
    if ok and type(rawArgs) == "table" then
        args = rawArgs
    end
    local input, validateOnly = "story/ch01_opening.txt", false
    for _, arg in ipairs(args) do
        if type(arg) == "string" then
            if arg:sub(1, 7) == "-input=" then
                input = arg:sub(8)
            elseif arg == "-validate" then
                validateOnly = true
            end
        end
    end

    print("[StoryTxt] 输入: " .. input)
    local content, rerr = M.LoadTxtFile(input)
    if not content then
        print("[StoryTxt][ERROR] " .. tostring(rerr))
        if engine then engine:Exit() end
        return
    end

    local registry = require("Data/StoryRegistry")
    local globals, records, parseErrors = M.ParseText(content, input)
    print(string.format("[StoryTxt] 解析完成：%d 条记录，%d 个解析错误",
        #records, #parseErrors))

    local errors = parseErrors
    if #parseErrors == 0 then
        errors = M.Validate(globals, records, registry, input)
    end

    -- 报告（始终写出，验证失败也要报告）
    local report = M.FormatReport(errors, input)
    if fileSystem and not fileSystem:DirExists("logs/story_convert") then
        fileSystem:CreateDir("logs/story_convert")
    end
    local reportPath = "logs/story_convert/report.txt"
    local wok = M.WriteFile(reportPath, report)
    print("[StoryTxt] 验证报告 → " .. reportPath .. (wok and "" or "（写入失败）"))
    if #errors > 0 then
        print("[StoryTxt][ERROR] 验证失败，共 " .. #errors .. " 个错误，拒绝生成：")
        print(report)
        if engine then engine:Exit() end
        return
    end
    print("[StoryTxt] 验证通过（0 错误）")

    if validateOnly then
        print("[StoryTxt] -validate 模式：不生成数据")
        if engine then engine:Exit() end
        return
    end

    local luaText = M.GenerateLua(globals, records, registry)
    local chapter = globals.chapter
    local cap = chapter:sub(1, 1):upper() .. chapter:sub(2)
    -- 同章多文件：data_name 指定输出模块名（默认按章节名，如 Ch01StoryData）
    local moduleName = globals.data_name or (cap .. "StoryData")
    local outPath = "scripts/Data/" .. moduleName .. ".lua"
    local okw, werr = M.WriteFile(outPath, luaText)
    if not okw then
        print("[StoryTxt][ERROR] 生成失败: " .. tostring(werr))
    else
        print("[StoryTxt] 已生成: " .. outPath .. "（" .. #records .. " 个节点）")
    end
    if engine then engine:Exit() end
end

-- 直接运行时执行 CLI（需显式传 -storytxt-run，避免被 require 时误触发）
local isMain = false
do
    local okArgs, args = pcall(GetArguments)
    if okArgs and type(args) == "table" then
        for _, arg in ipairs(args) do
            if type(arg) == "string" and arg == "-storytxt-run" then
                isMain = true
            end
        end
    end
end
if isMain then
    function Start()
        runCli()
    end
    function Stop()
    end
end

return M
