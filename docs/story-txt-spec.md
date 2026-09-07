# 规范化剧情 TXT 格式规范（v1）

> 适用管线：策划原始 TXT → 人工整理为规范化剧情 TXT → 解析 → 验证 → 转换为
> StoryRunner 新格式（cmds）Lua 数据 → 游戏读取生成结果。
>
> 本文件是字段规范；填写示例见 `docs/story-txt-guide.md`。
> 对应工具：`scripts/Tools/StoryTxtConverter.lua`。

---

## 0. 设计原则

1. **一条记录只做一件事**（一句台词 / 一条指令）。复合内容必须拆成多条连续记录。
2. **不依赖正文标点解析**：字段以行首 `键: 值` 表达，多行文本用块标量 `|`，
   解析器永远不猜测正文里的逗号、冒号、括号。
3. **面向现有 StoryRunner 新格式**：记录类型与指令一一对应，转换是机械映射。
4. **稳定机器 ID**：`id` 是语义化英文蛇形命名；策划原始序号写入 `source_index`
   仅供追溯，不作为跳转目标。
5. **生成文件只读**：工具输出的 Lua 数据文件头部标注自动生成，禁止手改；
   改内容回到规范化 TXT 重新转换。

---

## 1. 文件结构

```text
# 全局字段（可选，出现在任何记录之前）
chapter: ch01
entry: ch01_n001
source_file: docs/对话(1).txt

# 记录块：--- node 开始，--- end 结束
--- node
id: ch01_n001
type: narration
text: |
  正文……
--- end
```

- 记录块以单独一行 `--- node` 开始，单独一行 `--- end` 结束。
- 块内每行一个字段：`字段名: 值`（冒号后可有空格）。
- `#` 开头的行是注释（任意位置），解析时整行忽略。
- 空行在块外忽略；块内空行只在块标量 `|` 内部保留。
- 文件必须是 UTF-8（BOM 可有可无）。

## 2. 全局字段

| 字段 | 必填 | 说明 |
|------|------|------|
| `chapter` | 是 | 章节/文件标识（蛇形小写，如 `ch01`），用于生成 Lua 表名与节点 ID 前缀校验 |
| `entry` | 是 | 入口节点 ID（验证可达性的起点） |
| `source_file` | 否 | 对应的策划原始文件路径（追溯用） |

## 3. 记录字段

### 3.1 通用字段

| 字段 | 必填 | 适用类型 | 说明 |
|------|------|---------|------|
| `id` | 是 | 全部 | 节点唯一机器 ID；`^[a-z][a-z0-9_]*$`，建议 `ch01_xxx_动作` |
| `type` | 是 | 全部 | 见 §4 类型表 |
| `source_index` | 建议 | 全部 | 策划原始序号（整数或区间如 `3`、`5-6`），追溯用，不参与跳转 |
| `notes` | 否 | 全部 | 给整理者/审校看的备注，不进入游戏数据 |
| `next` | 条件 | 见 §5 | 线性后继节点 ID |
| `background` | 否 | 文本/指令 | 背景 ID（当前为占位纯色，见生成文件 backgrounds） |

### 3.2 文本节点字段

| 字段 | 必填 | 说明 |
|------|------|------|
| `speaker` | 见类型 | **稳定 speaker_id**（蛇形小写，如 `zhao_ye`），必须在全局角色注册表登记 |
| `text` | 是 | 玩家可见正文；多行用块标量 `|`（见 §6）；**只放玩家真正看到的文字** |

### 3.3 指令节点字段

| 字段 | 必填 | 说明 |
|------|------|------|
| `command` | 是 | 指令名（见 §7 指令表） |
| `params` | 条件 | `键=值, 键=值` 形式；值内不得含半角逗号（需要复杂结构时见 §7 备注） |

## 4. 记录类型（type）

| type | 映射指令 | 必填字段 | 说明 |
|------|---------|---------|------|
| `narration` | narration | text | 旁白（含纯动作/画面描述中玩家可见部分） |
| `dialogue` | say | speaker, text | 角色对话（主角开口 / NPC / 配角共用，靠 speaker 区分） |
| `inner` | thought | speaker, text | 主角/角色内心独白 |
| `tutorial` | system_message(modal) | text | 系统教程（需玩家确认，全屏模态） |
| `toast` | system_message(toast) | text | 短暂浮动提示 |
| `banner` | system_message(banner) | text | 重要横幅提示 |
| `choice` | choice | choices | 选项分支（见 §8） |
| `topic_menu` | 组合展开 | choices, menu_mode=free | 自由顺序话题菜单（见 §8.3） |
| `command` | 按 command 字段 | command, params | 功能指令（见 §7） |

> ⚠️ `旁白+主角内心` 这类复合原始行不是新类型——拆成 `narration` + `inner` 两条记录。

## 5. 流转字段规则（next / choices.goto）

- **文本节点**：必须二选一
  - `next: <节点id>` → 线性推进；
  - 本记录是剧情终点 → 改为 `command` 记录（end / enter_state 等）。
  - 既无 next 又不是终止指令 = 验证错误（无出口的非终止节点）。
- **choice / topic_menu**：每个选项必须带 `goto`；最后一个选项之后**不要**写 next。
- **command 节点**：
  - 非终止指令（set_flag、give_clue、unlock_lore、toast、banner、set_yinyang、
    tutorial 类、phone、document、checkpoint、battle_stub、safehouse 等）
    → **必须写 next**（指令本身不结束剧情）。
  - 终止指令（`end`、`enter_state` terminal、`return`）→ 不写 next。
  - 跳转指令（`goto`/`call`）→ 目标写在 params 的 `node=`，不写 next。
  - `enter_state` 非终止（跨状态暂停，如进调查后还要回来）→ 写 next
    （外层恢复点 = 该 enter_state 的下一条指令）。

## 6. 块标量（多行文本）

`|` 表示从**下一行**开始的缩进块，直到块内第一个顶格行（字段行/`--- end`/`--- node`）：

```text
text: |
  第一行。
  第二行，正文内可以随意出现逗号、冒号：引号"括号"（都没关系）。
```

- 块内行保留原文（去掉统一的 2 空格缩进前缀），行间用 `\n` 连接。
- 单行文本可以直接写 `text: 内容`。
- `params` / `id` / `next` / `speaker` 等结构化字段**不允许**块标量。

## 7. 指令表（command）

### 7.1 StoryRunner 已有指令（直接映射）

| command | params | 说明 |
|---------|--------|------|
| `set_flag` | key=..., value=... | value 支持 true/false/数字/字符串（无 value 默认 true） |
| `goto` | node=... | 无条件跳转 |
| `call` | node=... | 调用子节点（子节点内用 `return` 结束） |
| `return` | — | 从子节点返回调用处 |
| `condition` | flag=..., op=..., value=..., then=..., else=... | op: exists/is_true/is_false/eq/ne/lt/gt/le/ge |
| `system_message` | mode=toast/banner/modal, text=... | 一般直接用 toast/banner/tutorial 类型即可 |
| `phone` | text=..., sender=..., anonymous=true/false | 手机消息（映射 show_phone）；匿名短信 `anonymous=true` |
| `document` | doc_id=..., title=..., body=... | 单页文档（映射 show_document；body 长文建议拆节点或块标量） |
| `checkpoint` | — | 自动存档检查点（复用现有 SaveSystem auto 槽） |
| `enter_state` | state=..., node=..., terminal=true/false | 进入状态；默认非终止（跨状态暂停）；`terminal=true` = 结束剧情并切换（进自由探索用这个） |
| `end` | mode=source/state/node, state=..., node=... | 剧情结束（必须显式去向） |
| `set_yinyang` | mode=on/off | 阴阳眼开关（已注册） |
| `set_yinyang_available` | available=true/false | 场景阴阳眼可用性（已注册） |
| `require_yinyang` | then=..., else=... | 阴阳眼条件分支（已注册） |

### 7.2 本轮新注册的占位指令（FormalStoryCommands，不进 StoryRunner 核心）

| command | params | 当前行为（占位） | 正式接口保留 |
|---------|--------|-----------------|-------------|
| `give_clue` | clue_id=..., title=..., action=add/update | toast「获得/更新线索：title」+ set_flag `clue_<clue_id>` | 线索系统接入后改由该系统消费 |
| `unlock_lore` | lore_id=..., title=... | toast「世界观解锁：title」+ set_flag `lore_<lore_id>` | 世界观系统接入后替换 |
| `safehouse` | action=meditate/use_item/save/interrogate/rest | toast「安全屋·动作（占位）」 | 安全屋系统接入后替换 |
| `battle_stub` | battle_id=..., result=win/lose | toast「战斗占位：battle_id → result」 | 战斗系统接入后替换 |

> 占位指令全部**非阻塞**（不卡剧情推进），且行为与 `RegisterCommand` 约定一致；
> 若未来某指令需要阻塞等待玩家，再单独升级为覆盖层指令。

## 8. 选项结构（choices 字段）

### 8.1 普通分支

```text
--- node
id: ch01_choice_talisman
type: choice
choices: |
  opt_use    | 使用黄符   | ch01_talisman_win
  opt_no_use | 不使用黄符 | ch01_talisman_death
--- end
```

块内每行一个选项：`选项id | 选项文字 | 目标节点id`（竖线分隔，字段内不得出现竖线）。
可选项：第 4 列起为效果，如 `flag:key=value`、`visible_if:flag=op=value`、
`enabled_if:flag=op=value`（本轮最小导入不使用，格式预留）。

验证：至少 2 个选项；选项 ID 在同一选择组内唯一；每个目标节点必须存在。

### 8.2 分支汇合

不需要专门语法：多个选项/分支 `goto` 到同一节点即汇合（与现有测试树一致）。

### 8.3 自由顺序话题菜单（topic_menu）

```text
--- node
id: ch02_question_menu
type: topic_menu
choices: |
  q1 | 女儿不知道你死了吗 | ch02_q1
  q2 | 铁盒被别人拿走了   | ch02_q2
menu_mode: free
--- end
```

语义：玩家可按任意顺序选择话题，全部选完（或选择「结束提问」）后离开。
转换器展开为现有指令组合：菜单节点（choice，含各话题选项 + 「结束提问」选项，
每个话题选项 `visible_if` 对应 `topic_<id>_done` is_false）→ 话题子节点
（内容 + `set_flag topic_<id>_done=true` + `goto` 回菜单）。
`menu_mode: free` 是 topic_menu 的必填字段（缺失 = 验证错误）。

> 注：话题组若需要「问到 N 个才解锁结束」，用额外 `flag:required=<数字>` 行预留，
> 本轮不实现，只报告配置不完整。

## 9. 错误报告格式（验证器输出）

每条错误一行（制表符分隔，便于人工处理）：

```text
源文件<TAB>source_index<TAB>node_id<TAB>错误类型<TAB>错误原因<TAB>建议修复方式
```

错误类型枚举：
`missing_field`（必填缺失）/ `duplicate_id`（重复节点 ID）/ `bad_next`（不存在的
next 目标）/ `bad_goto`（不存在的选项/跳转目标）/ `unknown_type`（不支持的节点类型）/
`unknown_command`（不支持的 command）/ `unknown_speaker`（未登记的 speaker）/
`unreachable`（入口不可达）/ `no_exit`（非终止节点无出口）/ `choice_too_few`
（选项不足两个）/ `choice_config`（选择组配置不完整）/ `topic_config`
（自由话题组配置不完整）/ `duplicate_option`（重复选项 ID）/ `missing_entry`
（缺少剧情入口）/ `bad_params`（参数格式错误）/ `empty_text`（文本节点为空）/
`missing_param`（command 缺少必要参数）/ `parse_error`（格式解析失败）。

**禁止静默跳过**：存在任何错误时转换器拒绝生成 Lua 数据。

## 10. 与现有系统的兼容边界

- 不修改 `Data/TestStoryData.lua`（测试树独立存在，回归基准）。
- 不重写 StoryRunner：只新增数据源挂载点（`StoryRunner.RegisterDataSource`）+
  正式占位指令模块（`RegisterCommand`，与 YinYangStoryCommands 同一机制）。
- 灵力/SP：文案层写「灵力」，数值层统一走现有 `GameSession.sp`；
  本管线不新增第二条资源。
- 存档：生成数据沿用现有指令语义 → 读档恢复、检查点、跨状态暂停自动可用。
