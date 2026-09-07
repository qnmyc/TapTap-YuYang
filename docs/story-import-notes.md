# 正式剧情导入：审计结论 / 问题清单 / 后续批量整理建议（v0.18.0）

> 本轮范围：建立「策划原始 TXT → 规范化 TXT → 验证 → 转换 → 游戏读取」管线，
> 并人工整理「开场噩梦 → 赵叶惊醒 → 内心 → 匿名短信 → 灵力教程 → 决定下楼 →
> 进入出租屋自由探索」（原始序号 1–8）。其余剧情**未导入**。

---

## 一、现有剧情系统审计结论（2026-09-05）

| 模块 | 结论 |
|------|------|
| StoryRunner | 统一指令引擎，已支持新格式 cmds：say/thought/narration/choice/set_flag/condition/goto/call/return/system_message(toast/modal/banner)/show_phone/show_document/checkpoint/enter_state(含 terminal)/end(source/state/node)；旧格式 lines/choices/onComplete 自动编译；扩展点 RegisterCommand（阴阳眼三命令已示范）；预留演出指令报错不静默 |
| DialogueView | 四样式（对白金/内心紫/旁白灰蓝/系统青）；逐字（headless 瞬时）；speaker 显示名；选项面板；STORY 与 EXPLORATION 共用 |
| 分支/汇合/call/enter_state | 选项 effects+goto；汇合=多目标指向同节点；call/return 栈持久化；enter_state 跨状态暂停+外层恢复点（storyOuter*） |
| 存档恢复 | currentCommandIndex「等待指令开始位置」语义；读档重新完整显示当前句；非阻塞指令不重复结算；检查点=auto 槽 |
| 测试数据 | Data/TestStoryData（测试树，勿动）；新增 Data/Ch01StoryData（自动生成，勿手改） |
| RegisterCommand | 正式占位指令走同一机制（FormalStoryCommands：give_clue/unlock_lore/safehouse/battle_stub） |

**为挂载正式数据对 StoryRunner 做了一处最小扩展**（不改执行循环）：
`RegisterDataSource`（与 RegisterCommand 同一静态注册机制），`GetNode` 在测试数据
未命中时按顺序查附加数据源。既有测试数据优先级不变，回归全绿。

## 二、管线产物

| 产物 | 路径 |
|------|------|
| 格式规范 | docs/story-txt-spec.md |
| 人工填写说明 | docs/story-txt-guide.md |
| 规范化 TXT 示例 | story/ch01_opening.txt（12 节点，序号 1–8 拆分） |
| 全局注册表 | scripts/Data/StoryRegistry.lua（说话人/线索/世界观/文档/场景） |
| 解析+验证+转换工具 | scripts/Tools/StoryTxtConverter.lua（-validate / 缺省生成） |
| 自动生成数据 | scripts/Data/Ch01StoryData.lua（标注自动生成，禁手改） |
| 数据挂载聚合 | scripts/Data/OfficialStoryData.lua（CHAPTERS 表按章渐进） |
| 占位指令 | scripts/Data/FormalStoryCommands.lua |
| 验证报告 | logs/story_convert/report.txt（0 错误；有错误时逐行 TSV 报告并拒绝生成） |
| 全链路测试 | scripts/Test/OfficialStoryTest.lua（本轮 0 失败：U1–U5 单元 + E0–E5 端到端） |
| 截图辅助 | scripts/Test/OfficialStoryShot.lua（-step=narration/inner/tutorial/exploration） |
| 截图 | screenshots/official_story_{narration,inner,tutorial,exploration}.png |

运行命令：
```bash
# 转换（项目根下）
./.cli/UrhoXRuntime scripts/Tools/StoryTxtConverter.lua -tapcode_dir=/workspace \
    -tool_mode -skip_login -storytxt-run -input=story/ch01_opening.txt
# 测试 / 截图
./.cli/UrhoXRuntime scripts/Test/OfficialStoryTest.lua -tapcode_dir=/workspace -tool_mode -skip_login
```

## 三、原始 TXT 暂无法自动判断的问题清单（需人工确认）

| # | 位置（序号） | 问题 | 当前处理 | 建议 |
|---|------|------|---------|------|
| 1 | 1,2,33,44,119 | （屏幕黑屏/渐亮/扭曲/暗角）等是**演出指示**，不是玩家台词；当前无演出系统 | 改写为玩家可读旁白或记 notes | 后续为 set_background/screen_effect/play_sfx 注册正式实现（已预留报错位） |
| 2 | 39,42 / 68 | 原始「选项分支」写成**两行**，实为同一选择组的两个选项 | 人工合并为一个 choice 节点 | 规范文档已说明选项块写法 |
| 3 | 43 | 「自动读档，返回选择节点」= 死亡回退机制，需要「死亡 → 自动读检查点」链路 | 未导入 | 接 checkpoint + battle_stub（占位）后实现 |
| 4 | 32,91 | 文案「灵力每秒/每秒‑2%」与现有 CONFIG.spCostPerSecond=5（每秒 5 点）数值口径不一致 | 文案保留「灵力」，不接数值 | 策划确认数值口径后统一（SP 唯一资源） |
| 5 | 32 | 「屏幕右下角技能轮盘」与现有 UI（HUD 阴阳眼三态按钮）不符 | 按现有 UI 执行 | 文案随正式 UI 美术定稿修订 |
| 6 | 35,54 | 「鬼魂」至少两个角色（低阶游魂 / 周大伟） | 登记 ghost_soul / zhou_dawei 两个 speaker | 批量导入时逐行核对说话人 |
| 7 | 71,99 | `**赵叶：**`、`""` 等 Markdown/引号残留 | 整理时清理 | 规范化 TXT 不允许残留标记 |
| 8 | 74-77 | 房梁寻物（三块可点铁皮）= 微型交互玩法 | 未导入 | 后续按「探索物品」或专用交互节点接入 |
| 9 | 84-90 | 「若再次点击」= 重复调查分支文本 | 未导入 | 接 GameSession.IsTargetInvestigated（机制已存在） |
| 10 | 98-115 | 五问题自由话题（topic_menu） | 格式已支持、数据未整理 | 按 topic_menu 整理五个话题子节点 |
| 11 | 121-123 | 安全屋（打坐/道具/存档/审讯/休息） | safehouse 占位指令已注册 | 安全屋系统接入替换占位 |
| 12 | 129,151 | 原文件混排多章（# 五、第二天 / # 第二幕） | 本轮只取 1–8 | 批量整理时按章拆文件（ch01/ch02…） |
| 13 | 126 | 张风霆短信有具名发件人 | phone 支持 sender（本轮未用） | 正式手机模块接入时建联系人登记 |
| 14 | 多处 | 旁白+内心/旁白+对话复合行的拆分边界（谁在想、动作归谁） | 人工拆分（拆分依据在 notes） | 整理者按 guide 拆分，拿不准记问题清单 |

## 四、后续批量整理剧情建议步骤

1. **按章拆文件**：一个章节一个 `story/chXX_*.txt`；定 chapter 与 entry。
2. **登记注册表**：新角色/线索/世界观/文档先进 StoryRegistry。
3. **人工整理**：复合行拆分、演出指示处理、Markdown 清理、speaker_id 化。
4. **验证**：跑 `-validate`，按 `logs/story_convert/report.txt` 逐条修复至 0 错误。
5. **转换+挂载**：生成 `scripts/Data/ChXXStoryData.lua`；把章节号加入
   OfficialStoryData.CHAPTERS。
6. **回归+截图**：OfficialStoryTest + StorySystemTest + FullFlowTest；
   OfficialStoryShot 目验样式。
7. **演出/系统类需求**（黑屏、BGM、战斗、安全屋）逐项以 RegisterCommand 升级，
   不在数据里写死。
