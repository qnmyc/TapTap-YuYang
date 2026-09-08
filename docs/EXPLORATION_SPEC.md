# EXPLORATION 统一规格（第一至第四章）

> 版本：v0.25.0 后只读分析产物（本轮不修改任何玩法代码）。
> 用途：为下一阶段逐章接入正式探索玩法提供统一规格与审计基线。
> 来源交叉比对：
> - 代码：`scripts/States/{ExplorationState,InGameState,StoryState,InventoryState,InvestigationState,BattleState,ReasoningState}.lua`、`scripts/UI/{GameSceneView,HudView,BottomModeView,MovementModeView,MenuModeView,DialogueView,InventoryView,StatusBarsView}.lua`、`scripts/Core/{PlayerController,YinYangSystem,GameSession,InventoryModel,SaveSystem,StoryRunner,InvestigationController,StateStack,Display,UIController}.lua`、`scripts/Data/{StoryRegistry,OfficialStoryData,FormalStoryCommands,YinYangStoryCommands}.lua`、`scripts/Test/*`
> - 文档：`docs/行疆_第一至四幕_统一内容规格.md`、`docs/story_原始文案_UTF8.txt`、`docs/行疆1_第一二幕_线索读表数据_UTF8.txt`、`docs/行疆1_第三四章_读表数据_UTF8.txt`
>
> 边界约定（与用户指示一致）：
> - 战斗 / 推理 / 商店只记录「探索中的触发入口与返回结果」，内部玩法一律不展开、不实现；战斗内容继续完全跳过，仅保留既有接口（battle_stub / battle_data / BATTLE·REASONING 占位状态）。
> - 剧情系统（story/*.txt 管线、StoryRunner、DialogueView、give_item/give_clue 等）已实现的功能**不重做**，探索层只做「调用方」。
> - 本文所有「推荐默认值」均为提案，未经用户确认前不得当作已定规则实施（见 §D）。

---

## A. 现有实现盘点

### A1. 已存在、可直接复用的探索相关模块

| 模块 | 位置 | 现有能力（可直接复用） |
| --- | --- | --- |
| ExplorationState | `States/ExplorationState.lua` | 探索状态本体：激活摇杆/三入口；内嵌 DialogueView 与场景同屏；点击命中分流（选项按钮 > 剧情调查物品 > 测试物品 > 阴阳眼方块 > 对话盒）；首次/重复调查分流（`IsTargetInvestigated` → first_node/repeat_node）；交互候选刷新（显隐过滤 + 距离过滤 + 选中目标失效自动切换）；覆盖层压入时输入阻断（OnPause/OnResume）；F1/F2/F3 调试 |
| InGameState | `States/InGameState.lua` | 场景 + HUD 常驻容器；持有 PlayerController 与 GameSceneView；每帧驱动相机投影 / 状态条 / 阴阳眼按钮三态；归属边界已定（摇杆+三入口专属 EXPLORATION，状态条/暂停/场景/角色归 IN_GAME） |
| PlayerController | `Core/PlayerController.lua` | 八方向归一化移动（摇杆模拟量优先，键盘归一化）；边界钳制（AABB bounds）；出生点放置 `SetSpawn`；统一输入接口 `SetJoystickVector/SetKeyboardVector/ClearInput` |
| GameSceneView | `UI/GameSceneView.lua` | 2D 正俯视世界（2400×1350 网格占位）；跟随相机（边缘钳制，确定性公式 `GetCameraOffset`）；剧情调查物品按 `current_scene` flag 显隐（`RefreshStoryItems`，含旧短 ID 归一化）；屏幕命中（story item / 阴阳眼方块 / 测试物品，命中半径放大 1.5×）；`DistanceToBlock` 距离判定；场景色板（17 场景配色已登记） |
| HudView + BottomModeView | `UI/HudView.lua` 等 | 摇杆（MovementModeView，全局 UI.Input 指针机制）；MENU 三入口（背包→INVENTORY 真实覆盖层；线索推理/世界观→PLACEHOLDER）；阴阳眼按钮三态（普通/开/竭）；MENU 模式禁用移动 |
| YinYangSystem | `Core/YinYangSystem.lua` | 阴阳眼开关状态机（TryEnable/Disable/Toggle）；SP 持续消耗（唯一配置出处 CONFIG.spCostPerSecond=5/s，栈顶驱动、覆盖层自然停耗）；对象显隐注册（NORMAL / YINYANG_ONLY / NORMAL_ONLY / BOTH_DIFFERENT）；场景可用性开关；瞬时状态不进存档（ResetForSession）；flag `yinyang_active` 同步供剧情 condition 使用 |
| StoryRunner + 指令集 | `Core/StoryRunner.lua`、`Data/FormalStoryCommands.lua`、`Data/YinYangStoryCommands.lua` | 数据驱动剧情：line/choice/document/modal/topic_menu/condition/checkpoint/goto/call/enter_state + give_item/give_clue/unlock_lore/set_scene/safehouse/auto_reload/battle_stub/set_yinyang(_available)/require_yinyang；手机与短信仅作普通剧情旁白；存档不变量（阻塞指令回退下标）已验证 |
| OfficialStoryData | `Data/OfficialStoryData.lua` | 章节模块挂载（ch01–ch04 全部已导入）；`IDLE_NODES` 场景→待命节点解析（11 键）；`ResolveIdleNode`（STORY end→回探索待命） |
| StoryRegistry | `Data/StoryRegistry.lua` | 稳定 ID 注册表：speakers 12 / clues 41（含 locked 战斗线索 8）/ lore 2 / documents 7 / scenes 19（+alias 兼容）/ items 13 / investigate_items 32 / shop_reserved（SHOP 接口数据）/ battle_data（ch02_wall_climber 接口数据） |
| GameSession | `Core/GameSession.lua` | HP/SP、flags（支持 bool/number/string 原始值）、investigatedTargets、dialogueHistory、背包 v3 序列化；阴阳眼不进存档（既定规则） |
| InventoryModel + InventoryState/View | `Core/InventoryModel.lua`、`States/InventoryState.lua` | 32 格多堆叠背包；4×4 可视网格 + 拖拽滚动；物品定义注册（StoryRegistry.items 已由 FormalStoryCommands 自动注册）；`GameApp:AddItem` 统一入口 |
| SaveSystem | `Core/SaveSystem.lua` | auto 检查点 + 16 手动槽；「存在即优先」槽位解析；`auto_reload` 死亡回退已接线 |
| Display / StateStack / UIController | `Core/Display.lua` 等 | 16:9 安全画面（contain 居中 + 黑边不响应）；状态栈（Push/Pop/Replace + 全局指针转发 + 坐标归一化）；分层容器（scene/gameplay/hud/overlay） |
| InvestigationController | `Core/InvestigationController.lua` | 静态调查流程（首次/重复、isRequired、completionRule）——当前服务于旧测试 INVESTIGATION 流程；正式探索的 first/repeat 分流已由 ExplorationState 直接走 Registry，本模块保留不重写 |
| 既有测试 | `scripts/Test/` | Act1–Act4FlowTest、OfficialStoryFlowTest、Exploration{Unit,Move,Flow,Dialogue,Probe,YinYang}Test、ChoiceClickTest、FullFlowTest、ClickTest2 等 30 个（回归基线，勿删） |

### A2. 已有但不完整的接口（探索正式化时需补）

| 接口 | 现状 | 缺口 |
| --- | --- | --- |
| 靠近交互 | 仅阴阳眼测试方块（YY_BLOCKS）有 140px 交互半径候选机制；剧情调查物品（investigate_items）是「可见即可点」，无距离门控 | 剧情调查物是否统一加「靠近才可交互」待确认（§D-3） |
| 多交互物列表/切换 | `interactCandidates_` + 选中首个有效目标 + 文本提示「可交互：X（候选 N）」；无切换输入（按钮/拨轮） | 切换交互方式未定义（§D-4） |
| 场景切换 | `set_scene` 只改 flag → 调查物品显隐 + 色板 + 待命节点解析；世界几何/出生点/背景不随场景变化（所有场景共用同一 2400×1350 网格世界） | 每场景地图、出生点、出口未实现（§D-1/5/8） |
| 场景出口 / 区域锁定 | 未实现。当前幕间/场景间推进全靠对话选项（如 opt_to_wh）与 enter_state，不是「走到出口」 | 出口表示方式、黄符事件前楼道锁路等区域锁定待定义（§D-5/9） |
| 碰撞 | 仅世界边界 AABB 钳制；无障碍物碰撞 | 是否需要障碍物碰撞体待确认（§D-2） |
| SHOP | `shop_reserved` 数据已登记（矿泉水/罐装咖啡/薄荷糖 + 限购规则文本）；贩卖机调查物 sch_vending 目前只播对话节点 | 购买交互仅接口，不实现（既定规则） |
| BATTLE / REASONING | battle_stub 占位指令 + BATTLE/REASONING 占位状态 + battle_data 接口数据（ch02）；第四幕知情人战为 battle_stub×2 + 推理占位 | 正式战斗系统接入前保持占位；探索侧只保留触发入口/返回结果 |
| 线索 / 世界观 UI | give_clue/unlock_lore 只 toast + flag（clue_*/lore_*）；HUD 入口走 PLACEHOLDER | 线索列表 UI 消费 `GetVisibleClueIds()` 未接线（不属本轮） |
| 锚点支线（0/5） | 原文有「清除锚点」任务与 5 处锚点位置；当前仅在对话节点内线性呈现，无任务计数/摧毁交互 | v0.25.0 遗留待确认项，未接线 |
| 安全屋菜单 | safehouse 指令（meditate=instant_full 即时回满 / save=开 SAVE_LOAD / use_item、interrogate=占位 toast / rest）；由对话选项驱动，不是探索内交互菜单 | 探索内安全屋交互入口（走到某处打开菜单）未定义 |
| 房梁三铁皮点击谜题 | v0.17.1-design 有设计，未接线（待用户指示） | 保持待指示状态 |

### A3. 不应重写、只应由探索层调用的既有功能

- **剧情管线**：story/*.txt 是唯一人工编辑源 → StoryTxtConverter 0 错误生成 ChXXStoryData.lua（禁手改）→ StoryRunner 执行。探索层通过 `BeginDialogue(nodeId)` / `enter_state` / `ResolveIdleNode` 与之衔接，**不得**在探索代码里内嵌台词或另建剧情执行器。
- **物品发放**：一律走 `give_item` 指令 → `GameApp:AddItem` → InventoryModel。探索层拾取结果应表达为剧情节点内的 give_item，不直接改背包。
- **线索/世界观**：`give_clue` / `unlock_lore` → flag `clue_*` / `lore_*`。探索层的门控判断用标准 condition（exists/is_true/…），不执行任意 Lua。
- **阴阳眼**：一切开关/消耗/显隐走 YinYangSystem（CONFIG 是 SP 消耗唯一出处）。探索层只做对象注册（进入时 Register、离开时 Unregister + Disable），不复制消耗逻辑、不多处订阅 Update。
- **存读档 / 检查点**：SaveSystem + checkpoint 指令 + auto_reload。探索层不新建存档管理器。
- **状态栈 / 输入**：StateStack 全局指针转发 + BaseState 手动命中（引擎 findWidgetAt 对挂载层子树失效是已知坑）；坐标必须按 `UI.GetScale()` 归一化。探索层新交互沿用此链路，不回退到 widget onClick。
- **HUD 归属边界**：摇杆+三入口专属 EXPLORATION；状态条/暂停/场景/角色归 IN_GAME（用户已明确，勿动）。
- **UI 分层**：UIController 容器（挂载顺序即层级），禁用 zIndex。

---

## B. 明确的探索规则（已由文档 + 用户决定 + 现有代码三方一致确认）

### B1. 移动与输入

- 手机虚拟摇杆（左下，MovementModeView）：模拟量输入，幅度可控速；八方向。
- 键盘 WASD/方向键：八方向，对角归一化（与摇杆统一进 PlayerController，不写两套移动逻辑）。
- 移动失效条件：HUD 切到 MENU 模式（三入口）、任何覆盖层（PAUSE/SAVE_LOAD/INVENTORY/PLACEHOLDER）压入（OnPause → SetInputBlocked 强制释放摇杆+清空向量）。
- 黑色留边（16:9 安全画面外）不响应任何触摸。

### B2. 视角与画面

- 16:9 纯 2D 正俯视（top-down）；世界为逻辑像素平面，当前占位世界 2400×1350（大于安全画面，产生相机跟随空间）。
- 本阶段纯功能原型：纯色矩形/白块占位，不接正式美术。
- 相机跟随玩家、在世界边缘钳制（不露出世界外空白）；命中判定使用与投影完全相同的确定性相机公式（不依赖布局反推）。

### B3. 碰撞与边界

- 现状（已确认保留）：角色被 AABB 钳制在世界边界内；无障碍物碰撞。
- 剧情性区域锁定（楼道黄符事件前其他出路锁死、车棚无形墙）在原文中存在，当前用「对话叙述 + 选项」表达；正式探索的表达方式待确认（§D-9）。

### B4. 靠近交互

- 阴阳眼显隐对象：交互半径 140 世界像素（YY_INTERACT_RADIUS），进入半径才入候选；隐藏对象既不可见也不可交互、不可命中。
- 剧情调查物品：当前为「场景内可见即可点击」（命中框 = 视觉尺寸 ×1.5），无距离门控——是否统一为「靠近交互」列入 §D-3 待确认。
- 点击命中优先级（已验证）：等待中的选项按钮 > 剧情调查物品 > 测试物品 > 阴阳眼方块 > 对话盒推进。

### B5. 多交互物同时可用

- 现状：候选列表按注册顺序收集，选中第一个有效目标；HUD 文本提示「可交互：{label}（候选 N）」；选中目标被隐藏/离开范围时自动切换下一个。
- 玩家主动切换方式（点击候选/按钮轮换/最近优先）未定义 → §D-4。

### B6. 调查后的可能结果（全部经既有指令表达，探索层不新造）

| 结果 | 承载指令/机制 | 现状 |
| --- | --- | --- |
| 播放剧情（首次/重复） | investigate_items.first_node/repeat_node → EXPLORATION 内嵌 DialogueView | ✅ 已实现 |
| 获得物品 | give_item → AddItem | ✅ 已实现（含读表物品化 5 件） |
| 获得/更新线索 | give_clue（flag clue_*） | ✅ 占位（toast+flag），正式线索 UI 未接 |
| 解锁世界观 | unlock_lore（flag lore_*） | ✅ 占位 |
| 改 flag | set_flag / SetFlagValue | ✅ 已实现 |
| 扣/回 SP | 阴阳眼持续消耗（YinYangSystem.Update）；打坐回满（safehouse meditate=instant_full） | ✅ 已实现；「调查单次扣 SP」（如锚点-10）当前只在台词叙述，数值未接线 → §D-11 |
| 切场景 | set_scene（flag current_scene → 物品显隐 + 待命节点解析） | ⚠️ 部分（无地图/出生点/出口切换） |
| 进入全屏剧情 | enter_state STORY（terminal 语义，end 后按 source/场景回待命） | ✅ 已实现 |
| 进入阴阳眼模式 | set_yinyang on/off（剧情强制）+ HUD 按钮（玩家主动） | ✅ 已实现 |
| 战斗入口 | battle_stub { battle_id, result } + checkpoint + auto_reload 失败回退 | ✅ 占位（本轮不动） |
| 商店入口 | sch_vending 对话节点 + shop_reserved 数据 | ✅ 仅接口 |
| 门控放行 | condition 链（then=命中目标 + next=落空目标，不写 else） | ✅ 已实现（ch04 离开门控为范例） |

### B7. 安全屋 / 打坐 / 存档 / 阴阳眼在探索中的规则

- 安全屋与出租屋共用场景资源；安全屋模式不触发敌袭。菜单动作：打坐恢复 / 使用道具 / 存档 / 直接休息；审讯残片为第三幕剧情节点（非探索菜单项）。
- 打坐 = SP 即时回满（SAFEHOUSE_CONFIG.meditate_mode="instant_full"，配置化；原文 30 秒/10 秒矛盾已按用户既定决策不阻塞）。
- 存档：safehouse action=save → PushState SAVE_LOAD(mode=SAVE)，关闭 PopState 回来源；不消耗夜间行动。rest 才汇合睡觉→次日段。
- 阴阳眼：瞬时状态，不进存档；新游戏/读档默认关；开启即在探索中稳定扣 SP（含内嵌对话播放时，绝不绑 storyActive_ 暂停）；覆盖层压入自然停耗；离开 EXPLORATION 强制关闭 + 反注册；SP 耗尽自动关闭 + 提示一次。
- 检查点：checkpoint 指令写 auto 槽；战斗失败/死亡走 auto_reload 读档回退（返回真实事件 + suppressSync_，不重复结算）。

---

## C. 第一至第四章探索清单

> 图例：**主线** = 推进章节必需；**可选** = 支线/重复/风味。
> 结果列引用指令与稳定 ID（clue_* = give_clue 产生的 flag；物品 = StoryRegistry.items ID）；不抄台词。
> 「交互物 ID」即 StoryRegistry.investigate_items 键（GameSceneView.STORY_ITEM_POS 已有坐标）。
> 战斗/推理/商店行只写触发入口与返回结果。

### 第一章（第一幕 周家父女）

#### 场景 `ch01_rental_room` 出租屋（探索型；待命节点 ch01_room_idle）

| 交互物 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| room_sofa 沙发 | 开场剧情播完、移动解锁 | first/repeat 内心独白 | 可选 | ch01_room_sofa_first / _repeat |
| room_notebook 笔记本 | 同上 | first 呈现「行疆旅社…黄静淑…解封术…」（线索 notebook_words 预留）；固有物品 zhao_ye_notebook 不入背包 | 可选 | ch01_room_notebook_first / _repeat |
| room_candle 蜡烛 | 同上 | first/repeat 独白 | 可选 | ch01_room_candle_first / _repeat |
| 出口→楼道 | 屋内调查无硬性门控（原文未要求） | set_scene ch01_apartment_corridor + 进入楼道段 | 主线 | ch01_corridor 段（enter_state STORY 切入，含 modal 教程） |

首次进入触发：开场噩梦→醒来→匿名短信剧情旁白→灵力教程（tutorial）后解锁移动（当前以 STORY 全屏段实现，经 enter_state 回到探索）。

#### 场景 `ch01_apartment_corridor` 楼道（探索型；ch01_corr_idle）

| 交互物 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| corr_light 灯光闪烁 | 进入楼道 | first/repeat 独白 | 可选 | ch01_corr_light_first / _repeat |
| corr_door 隔壁大爷家门口 | 进入楼道 | first/repeat 独白（福字/鬼故事背景） | 可选 | ch01_corr_door_first / _repeat |
| corr_ad 门上小广告 | 进入楼道 | first/repeat 独白 | 可选 | ch01_corr_ad_first / _repeat |
| corr_mailbox 邮箱 | 进入楼道 | first：两封信 → give_item xingjiang_promotion_letter（擢升信，线索 promotion_letter 双轨）+ give_item anonymous_note_zhou（flag story→clue_zhou_family 主线线索「周家父女」）；原始文案无 repeat，再次点击安全无操作 | **主线** | ch01_corr_mailbox_first |
| 游魂缠身事件 | 读完邮箱信后自动（剧情触发，非点击） | 阴阳眼教程 + 黄符选择：使用黄符→继续（flag ch01_talisman_used，黄符不入背包不扣 SP）；不使用→死亡红字→auto_reload 回选择前检查点 | 主线 | ch01_corridor.txt 游魂段 |
| 出口→废车棚 | 黄符事件前**其余出路锁定**（原文：无形墙） | set_scene ch01_abandoned_carport | 主线 | 车棚段入口 |

#### 场景 `ch01_abandoned_carport` 废车棚（探索型；ch01_shed_idle）

| 交互物 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 周大伟鬼魂（NPC 对话） | 进入车棚（剧情自动） | 承诺分支：沉默/答应 与 拒绝 两路**汇合**为协助周愿安 → 房梁寻物指引 | 主线 | ch01 车棚对话段（choice） |
| 房梁三铁皮（点击谜题） | 周大伟指引后 | 第一块→老鼠干扰、第二块→蟑螂干扰、第三块（正确）→铁盒已空；下梯后梯子断裂（为断梯 repeat 铺垫）。**v0.17.1-design 待接线，当前以对话叙述表达** | 主线 | 房梁寻物段 |
| shed_bike 自行车 | 车棚内 | first/repeat 独白（老周遗物） | 可选 | ch01_shed_bike_first / _repeat |
| shed_tools 修理工具架 | 车棚内 | first/repeat（重复=不想碰） | 可选 | ch01_shed_tools_first / _repeat |
| shed_box 发霉纸箱 | 车棚内 | first 表象；repeat 发现**脚印**（有人来过） | 可选（repeat 有信息增量） | ch01_shed_box_first / _repeat |
| shed_ladder 断梯 | 房梁事件后 | first 晃动感想；repeat 发现**锯痕**（人为破坏） | 可选（repeat 有信息增量） | ch01_shed_ladder_first / _repeat |
| shed_cig 地上烟头 | 车棚内 | 三道金线中华（指向宝聚永/戴帽男子） | 可选 | ch01_shed_cig_first / _repeat |
| shed_blood 墙面血字 | **需阴阳眼开启**（原文「开启阴阳眼——新的线索」；当前数据未标 yinyang_mode，见 §D-7） | 「我一直在看着你。跟我们合作吧。」 | 可选 | ch01_shed_blood_first / _repeat |
| shed_shadow 蛇形虚影 | 需阴阳眼（同上） | unlock_lore baojuyong（世界观·宝聚永） | 可选（世界观产出） | ch01_shed_shadow_first / _repeat |
| shed_scrap 烧焦纸角 | 需阴阳眼（同上） | give_item burned_letter_fragment（关键物品，max_stack=1 不可弃；线索 burnt_letter 双轨） | **主线载体**（第三/五幕伏笔） | ch01_shed_scrap_first / _repeat |
| 五问题提问（topic_menu） | 获得烧焦纸角后 | 五问任意顺序（女儿/铁盒/抽烟/收尸者/真正死因）；flag topic_q1..q5_done；「结束提问」由转换器自动生成 enabledIf=all(topic_qX_done is_true) 门控；第五问后周大伟消散 → 主线线索 zhou_death 更新 | **主线** | ch01 topic_menu 段 |
| 出口→返回出租屋 | 五问完成 | 匿名短信剧情旁白「问完了吗？」→ set_scene ch01_safehouse（复用出租屋） | 主线 | 返回段 |

#### 场景 `ch01_safehouse` 安全屋（复用出租屋资源；ch01_room_idle）

| 交互物/动作 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 打坐恢复（safehouse action=meditate） | 安全屋解锁 | SP 即时回满（instant_full 配置） | 可选 | 安全屋菜单段 |
| 使用道具（use_item） | 同上 | 占位接口 | 可选 | 同上 |
| 存档（save） | 同上 | PushState SAVE_LOAD(SAVE)，关闭回来源；不消耗夜间行动 | 可选 | 同上 |
| 审讯残片（interrogate） | 同上 | **第三幕预留占位**（第一幕无残片可审） | — | 同上 |
| 直接休息（rest） | 同上 | 汇合睡觉 → 次日段（张风霆短信 → ch01_rental_room_next_day） | 主线 | 休息→次日游标 |

#### 场景 `ch01_rental_room_next_day` 出租屋·次日下午（复用资源；ch01_nextday_idle；无调查物）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 张风霆到访（线性 STORY 段） | 休息后自动 | document waipin_contract（外聘合同）；线索 zhang_contract / golden_snake_payer / baojuyong_zhou 更新；第二幕入口（opt_start_ch02 预留于 ch01_nextday_idle） | 主线 | ch01_nextday.txt |

第一章获得汇总：线索 zhou_family、zhou_death（+promotion_letter/notebook_words/burnt_letter/golden_snake_payer/zhang_contract）；世界观 baojuyong；物品 xingjiang_promotion_letter、anonymous_note_zhou、burned_letter_fragment；flag ch01_talisman_used、topic_q1..q5_done、ch01_act1_complete（如数据已设）。

### 第二章（第二幕 市一中异常事件）

#### 场景 `ch02_school_office` 教务处（线性 STORY，无探索）

张风霆交涉 + 陈蓉起疑 + 赵叶感应阴气借口离开 → enter_state 切入校园探索。仅记录：入口=第二幕开场（车上→校门→教务处），出口=set_scene ch02_school_campus。

#### 场景 `ch02_school_campus` 市一中校园（探索型；ch02_campus_idle；10 交互物）

| 交互物 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| sch_notice 旧通知栏（教学楼后过道） | 进入校园 | clue zhou_school（周大伟与市一中） | 可选（推理素材） | ch02_sch_notice_first / _repeat |
| sch_broom 报废扫帚（同上） | 原文标注**开阴阳眼**（当前数据未标 yinyang_mode，§D-7） | 移开扫帚→魇祟供奉台：世界观 chisha + clue anchor（锚点）+ confirm「是否带走」→ give_item anchor_stone_carving + 原文 SP-10（数值未接线，§D-11）+ 支线任务「清除锚点 0/5」（未接线） | 可选（支线任务入口） | ch02_sch_broom_first / _repeat |
| sch_pipe 滴水水管（同上） | 原文标注开阴阳眼 | clue yin_liquid（阴液痕迹） | 可选 | ch02_sch_pipe_first / _repeat |
| sch_desks 废旧课桌椅（旧仓库外围） | 进入校园 | give_item yuanan_old_exam_paper（周愿安旧试卷） | 可选（后续对话可提起） | ch02_sch_desks_first / _repeat |
| sch_graffiti 外墙涂鸦（同上） | 原文标注开阴阳眼 | clue anchor_positions（其余 4 处锚点位置 + 新旧强弱排序） | 可选（支线） | ch02_sch_graffiti_first / _repeat |
| sch_bike 雨披电动车（自行车棚） | 进入校园 | give_item zhou_dawei_workorder（flag→clue zhou_workorder） | 可选（**推理连线素材**） | ch02_sch_bike_first / _repeat |
| sch_vending 自动贩卖机（同上） | 进入校园 | **SHOP 触发入口**：购买/离开选项 → 矿泉水/罐装咖啡/薄荷糖（shop_reserved 数据；限购规则仅文本）。**当前仅接口，不实现购买** | 可选 | ch02_sch_vending_first / _repeat |
| sch_footprint 车棚地面痕迹（同上） | 原文标注开阴阳眼 | clue gray_footprints（灰白脚印，戴帽男子今日行踪；**推理连线素材**） | 可选 | ch02_sch_footprint_first / _repeat |
| sch_gate 上锁铁门（操场一角） | 进入校园 | clue locked_gate（新锁；点击挂锁提示无法打开；指向后续章节钥匙） | 可选（跨章伏笔） | ch02_sch_gate_first / _repeat |
| sch_vine 藤蔓下地面（同上） | 进入校园 | 小铁盒字条 → give_item old_sun_note（flag→clue sun_note「传达室孙爷爷」；🔴 与 old_sun_card 名片严格区分）= **老孙支线前置** | 可选（支线前置） | ch02_sch_vine_first / _repeat |
| 待命选项 opt_to_wh 走向旧仓库 | 无硬性门控（原文提示建议 SP≥60% 在仓库段 confirm） | enter_state STORY → set_scene ch02_old_warehouse | 主线 | ch02_campus_idle |

#### 场景 `ch02_old_warehouse` 旧仓库内部及周边（可选小型探索区 + 主线战斗入口；ch02_wh_idle）

| 交互物/事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| wh_bar 生锈单杠部件 | 进入仓库内部 | 原文标注开阴阳眼：灰白雾气残留提示（鬼物曾停留） | 可选 | ch02_wh_bar_first / _repeat |
| wh_corner 墙角烟头 | 进入仓库内部 | clue golden_cig（三道金线烟头，戴帽男子曾长时间停留；**推理连线素材**） | 可选 | ch02_wh_corner_first / _repeat |
| 后窗翻出→主线确认 | 玩家主动（自由探索结束） | confirm（建议 SP≥60%/线索/准备）→ checkpoint（auto）→ **BATTLE 触发入口** battle_stub ch02_wall_climber | **主线** | ch02_wh_approach / ch02_wh_battle_stub |
| 战斗胜利返回结果 | battle_stub result=win | give_item sealed_wall_climber_fragment + give_item enslaved_obsession（读表物品化）；线索 yuanan_talisman（周愿安护身符）+ 戴帽男子强行开阴阳眼线索；递空白黄符 → set_flag ch02_blank_talisman_given（**黄符不入背包**）；战后周愿安对话 → 教务处汇合 | 主线 | ch02_wh_battle_win 段 |
| 战斗失败返回结果 | battle_stub result=lose | auto_reload 读 auto 检查点回战前；无 auto 档时兜底停 ch02_wh_idle 可重新准备 | 主线 | ch02_wh_battle_lose |
| （接口记录）怨气盾推理 | 战斗内 HP 锁血触发 | REASONING 占位；线索池/连线数据在 StoryRegistry.battle_data.ch02_wall_climber（reasoning_pool×5 / reasoning_links×4）；结算 settle_choice 超度/灭杀（数值未接线）。**本轮不实现** | — | battle_data 引用 |

#### 场景 `ch02_guard_room` 传达室（老孙可选支线；无独立调查物，预留场景 ID）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 老孙对话 | 战斗胜利后、离开校园前；额外选项门控 = clue sun_note（藤蔓字条） | clue zhou_last_whereabouts（周大伟最后行踪：去年秋天与戴帽男子同乘黑车）+ give_item old_sun_card（老孙名片） | **可选支线** | ch02 传达室段 |

#### 场景 `ch02_safehouse_night` 安全屋·第二幕当晚（复用出租屋；ch02_night_idle）

走出校门（黑色轿车监视）→ 车上周愿安结尾对话（线性 STORY）→ 返回安全屋待命；第三幕入口（opt_start_ch03）预留于 ch02_night_idle。无调查物。

第二章获得汇总：物品 anchor_stone_carving、yuanan_old_exam_paper、zhou_dawei_workorder、old_sun_note、sealed_wall_climber_fragment、enslaved_obsession、（可选）old_sun_card；线索 zhou_school、anchor、anchor_positions、yin_liquid、zhou_workorder、gray_footprints、locked_gate、sun_note、golden_cig、yuanan_talisman、zhou_last_whereabouts；世界观 chisha；flag ch02_blank_talisman_given、battle_ch02_wall_climber；任务「清除锚点 0/5」**未接线**。

### 第三章（第三幕 试探与监视记录）——全部为线性 STORY 段，无自由探索场景

> 第三章读表与规格中 `ch03_residential_alley` 标注 [接口：EXPLORATION]，当前实现为线性 STORY（set_scene 仅登记场景色板与 flag）。若未来改为探索场景需用户确认（§D-12）。以下只列探索相关的触发入口与返回结果。

#### 场景 `ch03_safehouse` 安全屋·审讯/试探（复用出租屋；线性）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 审讯残片选择 | 持有 sealed_wall_climber_fragment（第二幕胜利） | A 直接审讯（原文 SP≥15，数值门控留 notes）→ 4 条信息（clue bjo_dinghun / bjo_test_mark / bjo_remote 等）；B 先打坐（safehouse meditate 回满）→ 自动触发审讯 | 主线 | ch03_safehouse.txt 审讯段 |
| 周愿安试探 | 审讯完成自动 | 对话推进关系（clue yuanan_surveillance）；引出「出门引跟踪者」 | 主线 | ch03_safehouse.txt 试探段 |

#### 场景 `ch03_residential_alley` 小区楼下小巷（线性；战斗触发入口）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| **BATTLE 触发入口**：巷战（两只低阶爬壁鬼） | 进入小巷自动（阴阳眼发现阴气的叙述） | battle_stub 占位；胜利结果（读表）：SP 恢复 10 + give_item low_wall_climber_fragment ×2（max_stack=2）；失败结果：auto_reload 回安全屋上次检查点 | 主线 | ch03_alley.txt |

#### 场景 `ch03_street_corner` 巷口街角（线性）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 戴帽男子接触 | 巷战胜利后自动 | give_item bjo_usb（宝聚永监视记录U盘「12-25」）；clue hat_recruit（拉拢/知晓解封术真凶） | 主线 | ch03_alley.txt 街角段 |

#### 场景 `ch03_safehouse_return` 安全屋·返回/深夜（复用出租屋；ch03_night_idle）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 周愿安坦白 | 返回安全屋自动（门虚掩） | clue yuanan_confess；关系=互相利用同盟 | 主线 | ch03_night.txt |
| 读取 U 盘（4 份 document） | 坦白后 | documents usb_lib_borrow / usb_dayan_record / usb_last_trace / usb_fuwen → clues lib_borrow / dayan_ticket / last_trace / fuwen_analysis（是否强制全读=待确认，原文按顺序播放） | 主线 | ch03_night.txt U盘段 |
| 深夜打坐 + 匿名短信 | U盘读完 | safehouse meditate + phone（宝聚永威胁短信）→ clue dayan_quest（主线任务：前往大雁山）→ ch03_night_idle 待命（第四幕入口 opt_start_ch04） | 主线 | ch03_night.txt 深夜段 |

第三章获得汇总：物品 bjo_usb、low_wall_climber_fragment×2；线索 bjo_dinghun / bjo_test_mark / bjo_remote / yuanan_surveillance / lib_borrow / dayan_ticket / last_trace / fuwen_analysis / yuanan_confess / hat_recruit / dayan_quest。

### 第四章（第四幕 图书馆与知情人）

#### 场景 `ch04_safehouse_morning` 安全屋·次日上午（线性 STORY；无调查物）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 张风霆送借阅记录 | 章节开始自动（ch04_morning_enter，由 ch03_night_idle opt_start_ch04 进入） | give_item borrow_record_paper + document borrow_printout → 决定去图书馆 → set_scene ch04_library_archive_room + tutorial | 主线 | ch04_morning.txt |

#### 场景 `ch04_library_archive_room` 市图书馆旧报刊阅览室（**第二个自由探索场景**；ch04_lib_idle；5 交互物 → 线索 A–E）

| 交互物 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| lib_register 借阅登记册 | 进入阅览室 | clue ch04_clue_a（灵灵借阅记录；推理连线 A） | 主线（门控必需） | ch04_lib_register_first / _repeat |
| lib_newspaper 旧报纸合订本 | 进入阅览室 | clue ch04_clue_b（大雁山不明尸体报道；连线 B） | 主线（门控必需） | ch04_lib_newspaper_first / _repeat |
| lib_archive 失踪人口档案 | **需张风霆工作证**（原文；剧情内自动满足——张风霆随行刷证，无独立物品检查） | clue ch04_clue_c（李建国失踪记录；连线 C） | 主线（门控必需） | ch04_lib_archive_first / _repeat |
| lib_locker 储物柜 | 进入阅览室 | clue ch04_clue_d（侦探事务所文件袋·金蛇纹章划痕；连线 D） | 主线（门控必需） | ch04_lib_locker_first / _repeat |
| lib_seat 灵灵的座位 | 进入阅览室 | clue ch04_clue_e（桌面刻字符纹分析） | 主线（门控必需） | ch04_lib_seat_first / _repeat |
| 「离开阅览室」待命选项 | **condition 链门控 ×5**：clue_ch04_clue_a..e 全部 is_true 才放行（落空→锁提示节点） | enter_state STORY ch04_garden_enter（小花园坦白段） | 主线 | ch04_library.txt 门控段 |

#### 场景 `ch04_library_garden` 图书馆外小花园（线性 STORY 过场；无调查物）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 张风霆坦白 | 线索 A–E 集齐后自动 | clue zhang_confess + lingling_doubt（解封术的人不是黄静淑）；归途 set_scene ch04_return_alley + **set_yinyang on**（阴阳眼提示触发） | 主线 | ch04_garden.txt |

#### 场景 `ch04_return_alley` 归途小巷（线性；战斗触发入口）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| **BATTLE 触发入口**：知情人战（李建国亡魂，怨气盾） | set_yinyang on 后发现阴气；checkpoint（auto，失败回退=图书馆入口语义） | battle_stub ×2 占位（知情人战 + 怨气盾推理占位）；clue informed_identity / li_truth / informed_memory（溯魂，占位） | 主线 | ch04_evening.txt 战斗段 |
| 战后结算选择 | 破盾后 | A 超度（原文 SP-20）→ clue informed_dying（临终遗言「第三块石头」，第五章补充确认、非必需）+ flag ch04_informed_mercy；B 灭杀（原文 SP+15 恢复）→ flag ch04_informed_slain（故事未闭环）。两路**汇合** | 主线（双路汇合） | ch04_evening.txt 结算段 |
| 「第三块石头」战后对话 | **condition 门控**：仅 flag ch04_informed_mercy（超度路线） | 补充确认线索对话 | 可选（路线专属） | ch04_evening.txt |
| 阴阳眼收尾 | 汇合后 | set_yinyang off | 主线 | ch04_evening.txt |

#### 场景 `ch04_safehouse_evening` 安全屋·整理线索/深夜（复用出租屋；ch04_night_idle）

| 事件 | 前置条件 | 结果 | 主线/可选 | 关联 story_id |
| --- | --- | --- | --- | --- |
| 整理线索 + 决定出发 | 返回安全屋自动 | clue dayan_stronghold（主线任务：大雁山据点；同行=赵叶/周愿安/张风霆）+ checkpoint + 第四幕完成 banner → end 停 ch04_night_idle（**第五幕入口预留**） | 主线 | ch04_evening.txt 收束段 |

第四章获得汇总：线索 ch04_clue_a..e、zhang_confess、lingling_doubt、informed_identity、li_truth、informed_memory、（超度路线）informed_dying、dayan_stronghold；物品 borrow_record_paper；flag ch04_informed_mercy / ch04_informed_slain、ch04_act4_complete。

---

## D. 缺失且必须由用户确认的工程规格

> 以下每项均给推荐默认值，但**全部是提案**。未获确认前不得写入代码/数据。

| # | 待确认项 | 现状 | 推荐默认值（提案） |
| --- | --- | --- | --- |
| D-1 | **地图尺寸与场景地图**：所有场景目前共用一张 2400×1350 占位网格世界，仅调查物显隐不同 | 共用世界 | 维持「单世界 + 场景过滤」直到正式美术；若需每场景独立尺寸，建议登记进 StoryRegistry.scenes（如 `size = {w,h}`），默认 2400×1350，室内小场景（阅览室/出租屋）可 1920×1080（一屏无相机滚动） |
| D-2 | **玩家碰撞体与障碍物碰撞**：当前仅世界边界 AABB，角色 44×44px 白块 | 无障碍物碰撞 | 保持无障碍物（原型阶段）；正式化时玩家碰撞体=AABB 44×44（halfSize 22），障碍物用矩形列表静态数据，不做物理引擎 |
| D-3 | **交互半径**：阴阳眼方块 140px 有距离门控；剧情调查物品「可见即可点」无距离门控 | 双轨 | 统一「靠近交互」：剧情调查物品也加距离门控，半径建议 160 世界像素（略大于方块 140，因调查物视觉 48px 较小）；点击命中框维持视觉 ×1.5 |
| D-4 | **多交互物同时可用的列表与切换**：当前自动选第一个有效目标 + 文本提示，无玩家切换手段 | 无切换 UI | **优先沿用并行会话已定设计 D-017**（memory-index「有效决策」：六类对象统一字段 id/type/label/x/y/radius/priority/yinyangMode/once/enabled+payload；候选排序=距离升序→同档(ε=24) priority→声明顺序，选中粘性；切换/交互按钮右下挂状态层手动命中；TRIGGER 被动触发不进候选）。本文不再另提排序方案，实施前确认 D-017 是否仍为最终决定 |
| D-5 | **场景出口表示方式**：目前无出口概念，场景推进全靠对话选项 | 未实现 | 出口 = 特殊交互物（investigate_items 增加 `kind="exit"` 或独立 exits 表），结果=confirm（可选）+ set_scene + SetSpawn + BeginDialogue(目标场景 idle/enter 节点)；视觉占位=门形色块 |
| D-6 | **镜头跟随范围**：相机中心跟随+世界边缘钳制已实现；无死区/平滑 | 硬跟随 | 维持现状（原型够用）；正式化建议加死区（±60px 内不动）与 lerp 平滑（k=8/s），参数进 GameSceneView 常量 |
| D-7 | **阴阳眼显隐对象的标记规则**：YY_BLOCKS 有 mode 字段；剧情调查物品全部按 NORMAL 常显（shed_blood/shadow/scrap、sch_broom/sch_pipe/sch_graffiti/sch_footprint、wh_bar 原文均标注需阴阳眼） | 未标记 | 在 StoryRegistry.investigate_items 增加可选字段 `yinyang_mode`（默认 NORMAL；上述 8 项标 YINYANG_ONLY）；ExplorationState 进入时按字段注册进 YinYangSystem；未开启阴阳眼时这些物品不可见不可点。**属于数据+注册小改，需确认后实施** |
| D-8 | **出生点**：规格只给了 ch01_rental_room=bedside；其余场景出生点未定义 | IN_GAME 固定世界中心 | StoryRegistry.scenes 增加 `spawn = {x,y}`（或命名出生点表），切场景时 SetSpawn；默认=世界中心；出租屋 bedside 建议 (900,750) 邻近沙发组 |
| D-9 | **区域锁定**：楼道黄符事件前锁其他出路、车棚无形墙、校园无锁定 | 未实现 | 出口交互物支持 `enabledIf`（复用 condition 声明式 op：flag exists/is_true），锁定期间点击出口播「锁提示」节点；不做物理墙 |
| D-10 | **交互物与 HUD 提示的正式呈现**：当前是开发用文本 Label | 占位 | 保持占位直到 UI 素材指示（用户既定：不接未指示的功能图） |
| D-11 | **调查单次扣/回 SP 数值接线**：锚点带走 SP-10、水管/涂鸦/脚印各标消耗、超度-20/灭杀+15、审讯-15 等均为台词叙述，数值层未接线 | 未接线 | 待数值统一确认后，用 StoryRunner 新指令（如 `modify_sp { delta }`）或并入既有指令；**不自行猜测数值**（与「黄符不扣 SP」同级别的用户决策事项） |
| D-12 | **第三章是否探索化**：读表给 ch03_residential_alley 标 [接口：EXPLORATION]，当前为线性 STORY | 线性 | 维持线性 STORY（战斗触发/返回结果语义完整）；若改探索需新调查物与地图，属新功能，须用户明确指示 |
| D-13 | **锚点 0/5 支线、便利店 SHOP、清除锚点交互**：v0.25.0 遗留待确认项 | 仅接口数据 | 维持接口现状，待用户逐项确认（battle_data/shop_reserved 已登记数据引用） |
| D-14 | **安全屋探索内入口**：安全屋菜单当前由对话选项驱动；是否要在探索中「走到沙发/蒲团交互打开菜单」 | 对话驱动 | 短期维持对话驱动（safehouse 指令已验证）；长期可加交互物 room_meditate_spot 之类，须确认 |

---

## E. 推荐的最小实现切片：出租屋 → 楼道 → 废弃车棚

> 只选第一幕这条链的原因：三个场景全部已登记（scenes/investigate_items/IDLE_NODES/色板齐全）、剧情数据 0 错误已生成、Act1FlowTest/Act1InputTest 已覆盖对话链路——缺口只剩「探索工程化」本身，改动面最小且可被既有测试回归保护。

### E1. 需要的场景（全部已登记，无需新增 ID）

| 场景 | 待命节点 | 出生点（提案） | 出口（提案） |
| --- | --- | --- | --- |
| ch01_rental_room | ch01_room_idle | bedside（屋内，提案坐标见 D-8） | 门 → ch01_apartment_corridor |
| ch01_apartment_corridor | ch01_corr_idle | 三楼楼梯口（提案） | 下楼出口 → ch01_abandoned_carport（黄符事件前其余方向锁定，D-9） |
| ch01_abandoned_carport | ch01_shed_idle | 车棚入口（提案） | 返回 → ch01_safehouse（五问完成门控，D-9） |

### E2. 需要的交互物（全部已在 investigate_items，无需新增台词）

- 出租屋：room_sofa / room_notebook / room_candle（+出口）
- 楼道：corr_light / corr_door / corr_ad / corr_mailbox（+出口×N，含锁定）
- 车棚：shed_bike / shed_tools / shed_box / shed_ladder / shed_cig / shed_blood / shed_shadow / shed_scrap + 周大伟 NPC（对话入口）+ topic_menu（既有）+（房梁三铁皮**不在本切片**，维持对话叙述，待 v0.17.1-design 指示）

### E3. 需要的 flag / 物品 / 线索（全部已存在，仅列依赖）

- flag：current_scene（set_scene 已接）、ch01_talisman_used（黄符）、topic_q1..q5_done（门控）、clue_*（give_clue）、yinyang_active
- 物品：xingjiang_promotion_letter、anonymous_note_zhou（邮箱）；burned_letter_fragment（车棚阴阳眼）
- 线索：zhou_family（邮箱）、zhou_death（第五问）、burnt_letter（纸角）；世界观 baojuyong（蛇影）
- 检查点：黄符选择前 checkpoint + auto_reload 死亡回退（已实现）

### E4. 切片要做的工程项（= 把 §D 提案落地的最小子集，逐项需确认）

1. 出口交互物机制（D-5）：三个场景各 1–2 个出口点，走到/点击 → confirm（可省）→ set_scene + SetSpawn + BeginDialogue(idle)。
2. 出生点表（D-8）：三场景 spawn 坐标。
3. 交互距离门控（D-3）：剧情调查物品加半径 160 门控（与阴阳眼方块候选机制合流，复用 RefreshInteractCandidates）。
4. 阴阳眼标记（D-7）：shed_blood / shed_shadow / shed_scrap 标 YINYANG_ONLY 并在 EXPLORATION 进入时注册（楼道游魂事件后车棚三线索必须开阴阳眼才可见——与原文一致）。
5. 区域锁定（D-9）：楼道出口在 ch01_talisman_used 之前锁提示；车棚返回出口在 topic_q1..q5_done 全 true 之前锁提示（复用 condition 声明式门控，不写 Lua 判断）。

### E5. 验收流程（headless 测试 + 真实端各一遍）

1. 新游戏 → 开场 STORY 段 → enter_state 回 EXPLORATION，current_scene=ch01_rental_room，出生在 bedside，三调查物可见。
2. 摇杆/键盘八方向移动；走近沙发出现交互提示，远离消失；点击沙发播 first，再点播 repeat（investigatedTargets 分流）。
3. 走到门口出口 → 切场景楼道：色板变化、调查物换为 corr_*、出生点=楼梯口；出租屋物品全部隐藏。
4. 点邮箱 → 两封信物品入包（断言背包含 xingjiang_promotion_letter + anonymous_note_zhou）+ clue_zhou_family=true。
5. 游魂事件 → 选「不使用黄符」→ 死亡 → auto_reload 回检查点（断言会话恢复、无重复结算）；选「使用黄符」→ ch01_talisman_used=true → 车棚方向出口解锁。
6. 进车棚：未开阴阳眼时 shed_blood/shadow/scrap 不可见不可点；开阴阳眼（SP 开始持续扣）→ 三者可见；点纸角 → burned_letter_fragment 入包。
7. 五问未完成时返回出口锁提示；topic_q1..q5_done 全 true 后放行 → 回出租屋（安全屋）→ 打坐 SP 回满 → 休息 → 次日段（Act1FlowTest 既有断言不破）。
8. 覆盖层回归：探索中开背包/暂停 → 摇杆阻断、阴阳眼停耗标记保留；关闭后恢复。
9. 全程回归：Act1FlowTest / Act1InputTest / ExplorationMoveTest / ExplorationYinYangTest / FullFlowTest / ClickTest2 0 失败；LSP 0 Error；build 成功。

---

## 附：审计结论（文档 ↔ 代码差异摘要）

1. **一致项（无需动作）**：八方向移动、16:9 安全画面/黑边、相机跟随+边缘钳制、靠近交互（阴阳眼对象）、显隐过滤进候选、调查七类结果中的六类（剧情/物品/线索/flag/切场景标记/阴阳眼模式）、安全屋打坐 instant_full、存档入口、检查点+auto_reload、战斗/推理/商店仅接口、黄符不入背包、名片与字条区分、condition 门控链——均已实现且有测试覆盖。
2. **主要缺口（按影响排序）**：① 场景切换只换物品显隐，无地图/出生点/出口（D-1/5/8）；② 剧情调查物品无距离门控，与「靠近交互」规格双轨（D-3）；③ 阴阳眼专属调查物未标 yinyang_mode，8 个原文标注需阴阳眼的物品当前常显（D-7，**与原文语义偏差最大的一项**）；④ 区域锁定未实现（D-9）；⑤ 多候选切换无玩家输入手段（D-4；注意并行会话已有「通用交互系统设计 D-017」待实施决策，覆盖六类对象统一字段/候选排序/切换按钮，实施时应以 D-017 为基线而非本文另起方案）。
3. **数值悬置项（不得自行接线）**：调查单次 SP 扣/回（锚点-10、超度-20、灭杀+15、审讯-15、巷战+10）、锚点 0/5 任务计数、SHOP 购买与限购、打坐 30 秒 vs 即时——全部维持 v0.25.0「待确认冲突项」状态。
4. **第三章定位差异**：读表给小巷标 [接口：EXPLORATION]，实现为线性 STORY；语义（触发入口/返回结果）完整，是否探索化列为 D-12 待确认。
5. **不重写承诺**：本规格所有落地项均为「探索层调用既有系统」——出口/锁定复用 condition 与 set_scene，物品复用 give_item，显隐复用 YinYangSystem 注册，命中复用 StateStack 手动链路；StoryRunner/SaveSystem/InventoryModel/GameSession 零改动（investigate_items/scenes 仅增可选字段，向后兼容）。
