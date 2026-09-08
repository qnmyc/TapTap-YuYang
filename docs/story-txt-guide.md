# 规范化剧情 TXT 人工填写说明（v1）

> 面向整理者（策划或程序）。字段定义见 `docs/story-txt-spec.md`，本文只讲怎么写。

## 一、最小完整文件

```text
chapter: ch01
entry: ch01_night_01
source_file: docs/对话(1).txt

--- node
id: ch01_night_01
type: narration
source_index: 1
text: |
  屏幕一片漆黑。
--- end
```

三步：① 文件头写 `chapter` + `entry`；② 每条内容写一个 `--- node … --- end` 块；
③ 交给转换工具验证生成。

## 二、一条记录只写一件事

策划原始行里常见的复合内容，必须拆开（每条之间用 `next` 串起来）：

| 原始写法 | 拆成 |
|----------|------|
| （动作描写）+ 台词 | `narration` → `dialogue` |
| 台词 + 【获得线索：X】 | `dialogue` → `command: give_clue` |
| 旁白 + 主角内心（同一行） | `narration` → `inner` |
| 台词 + 系统提示 | `dialogue` → `toast`/`banner`/`tutorial` |

拆不开/拿不准的**不要猜**：在问题清单里记录原始序号 + 原文 + 原因，交人工确认。

## 三、类型速查

| 想表达 | type | 例子 |
|--------|------|------|
| 旁白/画面/动作（玩家可见文字） | `narration` | 「窗外月光惨淡……」 |
| 角色说话（主角开口也算） | `dialogue` | 赵叶：「先下楼看看吧」 |
| 内心独白 | `inner` | 又来了……记不清第几次了 |
| 系统教程（弹窗，需点确认） | `tutorial` | 【系统教程·灵力】…… |
| 一闪而过的提示 | `toast` | 获得线索提示（短） |
| 重要横幅 | `banner` | 任务更新：…… |
| 玩家选项 | `choice` | 使用黄符 / 不使用 |
| 自由顺序话题 | `topic_menu` | 五个问题任意顺序 |
| 其他功能（见指令表） | `command` | 进探索/设检查点/阴阳眼 |

**演出说明不是台词**：`（屏幕黑屏。）（渐亮——）` 这类镜头指示当前没有演出系统，
不要当旁白导入；确需保留的画面信息改写成玩家可读的旁白，或记入 `notes` 等演出系统。

## 四、多行文本写法

```text
text: |
  第一行。
  第二行：逗号、冒号、“引号”、（括号）都可以随便写。
```

- `|` 之后**换行**开始写正文，每行前面留 2 个空格缩进。
- 直到下一个顶格的字段行或 `--- end` 为止都属于正文。
- 单行短文本可直接 `text: 内容`。

## 五、选项写法

```text
--- node
id: ch01_choice_talisman
type: choice
source_index: 39
choices: |
  opt_use    | 使用黄符   | ch01_talisman_win
  opt_no_use | 不使用黄符 | ch01_talisman_death
next:
--- end
```

- `choices: |` 块内每行一个选项：`选项id | 选项文字 | 跳转节点id`。
- 选项节点**不写 next**（去向全在选项里）。
- 分支汇合：两个选项跳同一个节点即可，不需要特殊语法。

## 六、指令写法

```text
--- node
id: ch01_get_clue_note
type: command
command: give_clue
params: clue_id=zhou_family, title=周家父女, action=add
source_index: 29
next: ch01_after_clue
--- end
```

- 非终止指令（set_flag、give_clue、unlock_lore、checkpoint、toast、document……）
  **必须写 next**。
- 终止指令（`end`、`enter_state … terminal=true`）**不写 next**。
- 参数里**不要出现半角逗号**（用下划线或中文）；值含空格请避免。

## 七、ID 命名约定

- 节点：`<章节>_<场景词>_<两位序号>`，如 `ch01_night_03`；同一文件内唯一。
- 角色：`<拼音蛇形>`，如 `zhao_ye` / `zhou_dawei` / `chen_rong`；
  必须登记在 `scripts/Data/StoryRegistry.lua` 的 speakers 表（含显示名）。
- 线索/世界观/文档：`clue_id` / `lore_id` / `doc_id` 用蛇形英文。
- 策划原始序号写 `source_index`（可写区间 `5-6`），**不要**用它当节点 ID 或跳转目标。

## 八、提交前自查

1. 每条记录只做一件事了吗？
2. 台词里混着括号演出说明吗？（有就拆或改写）
3. 每个说话人都用了注册过的 speaker_id 吗？
4. 文本节点都有 next（或是终止指令）吗？
5. 选项至少 2 个、每个都有跳转目标吗？
6. 运行转换工具，验证报告 0 错误了吗？
