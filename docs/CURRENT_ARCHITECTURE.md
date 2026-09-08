# 迷雾档案 — 当前架构（只读审计报告）

> 基线：v0.14.0（2026-08-31 审计，代码零改动）。所有结论以当前代码与 headless 实测为准。
> 引擎：UrhoX；UI：`urhox-libs/UI`（Yoga Flexbox，原生 UI 已废弃）；单机模式（multiplayer.enabled=false）；横屏 16:9。

## 1. 项目目录

```
scripts/
├── main.lua                  入口：Start/Stop/HandleUpdate/HandleKeyDown，xpcall 包裹后转发 GameApp
├── GameApp.lua               应用核心：模块初始化顺序、状态注册、新游戏/读档/检查点流程、Update 调度
├── Core/
│   ├── Display.lua           16:9 安全画面计算（contain）+ 安全区内坐标映射 + 命中过滤
│   ├── UIController.lua      UI 根/黑边/分层容器(scene<gameplay<hud<overlay)/亮度蒙层/通用占位 UI
│   ├── StateStack.lua        状态栈：注册/Push/Pop/Replace/ResetTo/防重入队列/输入只给栈顶
│   ├── GameSession.lua       可序列化进度（SAVE_VERSION=2，MAX_HISTORY=100）
│   ├── SaveSystem.lua        存档：16 手动槽(slot1..16) + auto 自动槽；cjson + File 沙箱读写
│   ├── SettingsManager.lua   偏好（musicVolume/brightness/voiceVolume）→ saves/settings.json
│   ├── StoryRunner.lua       数据驱动剧情执行器（指令流/跳转/调用栈/跨状态暂停/存档同步）
│   ├── InvestigationController.lua  调查数据逻辑（首次/重复调查、必要目标完成判定）
│   └── PlayerController.lua  移动数据：摇杆优先+键盘归一化、死区、边界钳制（无渲染）
├── States/                   12 个注册状态（见 §5）
│   ├── BaseState.lua         统一生命周期 + CollectClickable 手动命中兜底 + 占位状态工厂
│   ├── BootState / MainMenuState / SettingsState / InGameState / StoryState /
│   │   InvestigationState / ExplorationState / BattleState(占位) / ReasoningState(占位) /
│   │   PauseState / SaveLoadState / PlaceholderState
├── UI/
│   ├── HudView.lua           单例：状态条+暂停常驻；BottomMode 由 EXPLORATION 激活
│   ├── StatusBarsView.lua    HP/SP 状态条（只读 GameSession）
│   ├── BottomModeView.lua    MOVEMENT/MENU 双模式容器（页签切换，模式互斥）
│   ├── MovementModeView.lua  虚拟摇杆（pointerId 触点绑定；全局 UI.Input 监听 + enabled 门控）
│   ├── MenuModeView.lua      背包/线索推理/世界观 三占位入口
│   ├── GameSceneView.lua     测试场景：2400×1350 网格世界+白块角色+跟随相机+probeItem 命中
│   ├── DialogueView.lua      对话盒（STORY/EXPLORATION 共用）：逐字显示/样式/选项面板
│   └── SaveLoadView.lua      正式存读档界面（美术图层热区接线，16 槽公告板）
├── Data/
│   ├── TestStoryData.lua     全部剧情文本（旧格式 intro/exploration_* + 新格式 test_* 测试树）
│   └── TestInvestigationData.lua  调查目标与完成规则
└── Test/                     9 个独立 headless 测试入口（勿删）
```

非代码目录：`assets/Fonts`（NotoSansSC 两字重，主题声明使用）、`assets/image/Assets/{StartMenu,SavenLaod,HUD,Inventory,Settings}`（仅前两个被代码引用）、`saves/`（存档+设置）、`docs/`（记忆与本文档）、`.project/`（构建/发布配置）。

## 2. 模块职责与依赖

| 模块 | 职责 | 生命周期 | 公开接口（主要） | 持有数据 | 调用方 → 被调用方 |
|------|------|----------|------------------|----------|-------------------|
| GameApp | 启动/初始化/流程控制 | main.Start 创建，Stop 销毁 | New/Start/Stop/OnUpdate/OnGlobalKeyDown/StartNewGame/LoadGame/StartStoryTest/StartStoryTreeTest/StartExplorationTest/ExitToMainMenu/ExitGame/CreateCheckpoint/AddUpdateHook/Get* 访问器 | session_/ui_/states_/save_/settings_/story_/investigation_/updateHooks_ | main.lua → 全部 Core/States |
| StateStack | 状态栈与输入归属 | GameApp 创建 | RegisterState/Push/Pop/Replace/ResetTo/GetActiveState/GetGameplayState/IsInGame/OnGlobalPointerDown/OnGlobalKeyDown/Update | registry_/stack_/pendingOps_ | GameApp、所有 States → BaseState 子类 |
| GameSession | 可序列化进度 | 新游戏/读档创建 | NewGame/SetHp/SetSp/flags/investigated/dialogueHistory/ToSaveData/RestoreFromSaveData | 见 §8 存档字段 | StoryRunner/States/HUD 读写 → SaveSystem 序列化 |
| SaveSystem | 槽位管理 | GameApp 创建 | Save/SaveAutosave/Load/GetSlotInfo/FileName | SLOT_COUNT=16, AUTO_SLOT="auto" | SaveLoadView/GameApp/AutoTest |
| SettingsManager | 偏好持久化 | GameApp 创建（立即 Load+ApplyAll） | Get/Set/Save/Apply | values（0-100 三项） | SettingsState → audio/UIController.SetBrightness |
| UIController | 根/分层/黑边/亮度 | GameApp 创建 | Init/MountLayer(kind)/UnmountLayer/UpdateSafeRect/SetBrightness/CreateBackground/CreateOverlayCard/GetSafeRect | root_/safePanel_/4 容器/dimLayer_ | 所有 States → urhox-libs/UI, Display |
| Display | 16:9 数学 | 无状态 | GetSafeRect/IsPointInSafeArea/ToSafeLocal | — | UIController/StateStack/MovementModeView |
| StoryRunner | 剧情执行 | GameApp 创建；Begin/Reset 复用 | Begin/Advance/SelectChoice/ConfirmOverlay/Pause/Resume/ResumeFromSession/ResumeOuterStory/AdoptFromSession/RegisterCommand/Get* | currentNode_/cmdIndex_/frames_/waitingFor_ | StoryState/ExplorationState → GameSession, Data |
| InvestigationController | 调查逻辑 | GameApp 创建 | GetTargets/Investigate/IsFlowComplete/AreRequiredInvestigated | data_ | InvestigationState |
| PlayerController | 移动数据 | IN_GAME 进入时创建 | SetJoystickVector/SetKeyboardVector/GetMoveVector/Update/ClearInput/SetSpawn | x/y/speed/bounds/双输入向量 | InGameState(持有) ← HudView 摇杆 / ExplorationState 键盘 |
| HudView | HUD 叠层 | 模块单例 Get()；root 随 IN_GAME 重建 | CreateRoot/Get/SetMovementTarget/SetInputBlocked/SetBottomMode/GetBottomMode/RefreshStatusBars | statusBars_/bottomMode_/movementTarget_ | InGameState/ExplorationState → StatusBarsView/BottomModeView/StateStack |

**单例/全局**：`HudView.instance_`（模块级）、`StoryRunner.pendingCustom_`（静态注册表）、`main.lua app_`（文件局部）。状态实例为模块级单例表（RegisterState 注册同一表），其字段在多次进入间复用（OnEnter 重建 UI 层）。

**事件监听**：入口级 `SubscribeToEvent("Update"/"KeyDown")` 仅 main.lua 使用（规则：游戏代码不得直接订阅 Update，统一走 `GameApp:AddUpdateHook`）。UI 指针：StateStack（PointerDown，默认优先级）+ MovementModeView（PointerDown/Move/Up/Cancel，priority=10）。

**循环依赖**：无 require 级环（States→Core→urhox-libs；GameApp→States 为 require，States→GameApp 仅经 `self.app` 运行时访问）。

**重复初始化防护**：RegisterState 重复注册告警忽略；HudView.Build 前 Shutdown 旧摇杆监听；IN_GAME 退出 RemoveUpdateHook；BaseState.OnExit 卸载层。

## 3. 启动与运行流程（实测）

```
UrhoXRuntime scripts/main.lua
→ Start(): GameApp.New():Start()
→ ① UIController.Init（UI.Init theme=default-dark, scale=DEFAULT；全屏黑根 + 16:9 safePanel + 4 层容器 + 亮度蒙层）
→ ② SaveSystem / SettingsManager(Load+Apply) / StoryRunner / InvestigationController
→ ③ StateStack.New（注册 UI.Input PointerDown）+ RegisterStates(12)
→ ④ SubscribeToEvent("Update","HandleUpdate") / ("KeyDown","HandleKeyDown")
→ ⑤ PushState("BOOT") → 0.8s 后 ReplaceState("MAIN_MENU")
→ （-autotest 时挂载 AutoTest 驱动）

每帧：引擎 Update → main.HandleUpdate → GameApp.OnUpdate
  → UIController.UpdateSafeRect → autoTest? → playTime 累计（仅 GAMEPLAY_STATES 栈顶）
  → StateStack.Update（栈顶 OnUpdate）→ updateHooks（IN_GAME：场景投影 + 状态条刷新）

输入：KeyDown → 栈顶 OnKeyDown；PointerDown → 黑边过滤 → 栈顶 OnPointerDown
     （BaseState 默认实现：CollectClickable 收集层内 onClick widget 布局，倒序手动命中）

退出：main.Stop() → StateStack.Shutdown（逐层 OnExit）→ UIController.Shutdown；
     游戏内 ExitGame → engine:Exit()
```

状态切换语义：覆盖层（PAUSE/SAVE_LOAD/PLACEHOLDER/SETTINGS）= Push/Pop；玩法子状态互换 = Replace（ReplaceGameplay 保留覆盖层）；读档/退出主菜单 = ResetTo；IN_GAME 不可直接 Push/Replace/ResetTo（由 StateStack 自动 EnsureInGame/ExitFlowStates）。

## 4. UI 结构与输入流

层级（挂载顺序=渲染顺序，不用 zIndex）：
`screenRoot(黑) > safePanel(16:9, overflow hidden) > [sceneContainer, gameplayContainer, hudContainer, overlayContainer]`，`dimLayer` 最后挂于根顶（pointerEvents=none）。

- IN_GAME 挂 scene（GameSceneView）+ hud（HudView.CreateRoot）。
- STORY/EXPLORATION/INVESTIGATION 挂 gameplay；覆盖层挂 overlay。
- 输入穿透防护：覆盖层卡片为实体面板拦截安全区；黑边由 StateStack 过滤；EXPLORATION:OnPause → HudView.SetInputBlocked(true) 强制释放摇杆并清零；MENU 模式禁用摇杆+键盘。

## 5. 状态转换表

| 状态 | 实现 | 进入 | 退出清理 | 输入 | 可切换至 | 操作 | 实测 |
|------|------|------|----------|------|----------|------|------|
| BOOT | 完整 | 启动 | 卸层 | 无 | MAIN_MENU | Replace | ✅ |
| MAIN_MENU | 完整（正式封面） | BOOT/退出/剧情结束 | 卸层 | 书脊热区 | EXPLORATION(新游戏)/SAVE_LOAD(读,Push)/SETTINGS(Push)/退出 | Replace/Push | ✅ |
| SETTINGS | 完整 | 主菜单 Push | Save+卸层 | ESC/退出→Pop | 回来源 | Push/Pop | ✅ |
| IN_GAME | 完整（容器） | 进入玩法自动 | 场景+HUD+钩子 | 不接收 | （不直接切换） | 自动 | ✅ |
| STORY | 完整 | 读档/调查/测试入口/enter | 卸层 | 点击推进/H 历史/ESC/SPACE | INVESTIGATION/EXPLORATION/MAIN_MENU/目标态 | Replace | ✅ |
| INVESTIGATION | 占位但可玩 | STORY 请求/enter_state | 卸层 | 目标按钮/ESC | STORY（调查文本/恢复外层） | Replace | ✅ |
| EXPLORATION | 完整（原型） | 新游戏/读档 | 收摇杆+卸层 | 摇杆/WASD/ESC/SPACE/点击对话/点物品/F1-3 | PAUSE/INVESTIGATION(数据)/STORY/MAIN_MENU | Push/Replace | ✅ |
| BATTLE | 仅占位页 | 仅可被 enter_state 数据指向 | 卸层 | 返回按钮 | MAIN_MENU | Replace | ⚠️ 注册未接入玩法 |
| REASONING | 仅占位页 | 同上 | 卸层 | 返回按钮 | MAIN_MENU | Replace | ⚠️ 注册未接入玩法 |
| PAUSE | 完整 | 任意局内 ESC/菜单 | 卸层 | ESC/按钮 | Pop 回来源/SAVE_LOAD/PLACEHOLDER/主菜单 | Push/Pop | ✅ |
| SAVE_LOAD | 完整 | PAUSE 或主菜单 Push | View.Destroy+卸层 | ESC 分级处理 | Pop 回来源 / ResetTo(读档) | Push/Pop/ResetTo | ✅ |
| PLACEHOLDER | 完整 | PAUSE/EXPLORATION Push | 卸层 | ESC/返回 | Pop | Push/Pop | ✅ |

GAMEPLAY_STATES（写回 session.currentState）= STORY/INVESTIGATION/EXPLORATION/BATTLE/REASONING。PAUSE/SAVE_LOAD/PLACEHOLDER/SETTINGS 是覆盖层或局外态，**不会**被写入存档恢复状态（代码保证 + auto.json 实测 currentState=STORY）。

## 6. HUD 与输入（实测）

- 创建：InGameState.EnterInGame → HudView.CreateRoot（StatusBarsView + 右上「菜单」+ BottomModeView 初始隐藏）。
- HP/SP 数据源：GameSession；StatusBarsView.Refresh 每帧由 IN_GAME updateHook 调用，变化才写 UI；F1/F2/F3 调试键改 session 后即时可见。
- 暂停：HUD「菜单」/ESC → PushState("PAUSE")；继续 = Pop。
- 底部模式：页签「移动/功能」切换；MENU 时摇杆 SetEnabled(false)+清零、键盘由 EXPLORATION 依据 GetBottomMode 停用。
- 摇杆：MovementModeView 全局 UI.Input 捕获（CAPTURE_RADIUS=132，MOVE_RADIUS=58，死区 0.05，偏移重映射 0~1）→ onMove → PlayerController.SetJoystickVector；松开/取消/禁用 → Release 清零。
- 键盘：EXPLORATION:UpdateKeyboardInput 每帧读 WASD/方向键 → SetKeyboardVector；GetMoveVector 键盘路径归一化（对角 0.707），摇杆路径保留幅度。
- 输入穿透：覆盖层实体面板 + 黑边过滤 + SetInputBlocked；状态切换时 OnPause/OnExit 清输入（ClearInput/Release）。

## 7. 剧情系统（v0.14 实测）

- 数据：`Data/TestStoryData.lua`（唯一数据源，正式文案未接入）。旧格式 lines/choices/onComplete 与新格式 cmds 自动识别（CompileNode）。
- 已实现指令：say/thought/narration/display_line、choice（visibleIf/enabledIf/effects）、set_flag、condition（exists/is_true/is_false/eq/ne/lt/gt/le/ge）、goto、call、return、system_message(toast/modal/banner)、show_document(单页)、checkpoint、enter_state(terminal 旧语义/跨状态暂停新语义)、end(source/state/node)、return_to_host(编译产物)。手机和短信只作为普通剧情文本，不设独立手机界面或指令。
- 预留（执行到即 FailStory 清晰报错）：set_background/show_portrait/hide_portrait/play_sfx/play_bgm/screen_effect；扩展口 `StoryRunner.RegisterCommand`。
- 表现：DialogueView（对白金/独白紫/旁白灰蓝/系统青；逐字 30 字/秒；headless 启动参数判定瞬时）；StoryState 覆盖层（文档/模态框/历史 H 键）。
- 存档语义：阻塞指令执行时 cmdIndex 回退自身 → 存档=当前等待指令开始；非阻塞指令下标先前进 → 读档不重复结算。call 栈持久化 storyCallStack；enter_state 外层恢复点 storyOuter*。
- 测试树：`test_opening`（GameApp.StartStoryTreeTest / StartStoryTest 进入，主菜单无入口）。
- goto 保留字：数据中用 `["goto"]` 字符串键（Lua 5.4 保留字）。

## 8. 存档结构（实测字段，v2）

文件：`saves/slot1..16.json`、`saves/auto.json`、`saves/settings.json`（cjson，File 沙箱）。
字段（GameSession.ToSaveData + savedAt）：saveVersion, currentState, currentStoryNode, currentCommandIndex, storyCallStack, storySourceState, storyPausedAfterEnter, storyPausedInState, storyOuterReturnPending, storyOuterNode, storyOuterIndex, storyOuterSource, storyOuterFrames, pendingStoryUI, currentBackgroundId, maxHp, hp, maxSp, sp, flags, investigatedTargets, readDialogues, dialogueHistory, playTime。

- 保存：SaveLoadView(SAVE) 点槽→确认(空槽「是否确认存档？」/有档「是否覆盖当前存档？」)→SaveSystem.Save→刷新+成功弹层。
- 读取：LOAD 点有档槽→「是否确认读档？」→GameApp.LoadGame→AdoptFromSession→EnterSessionState(ResetTo)。
- 空槽：LOAD 禁用点击+提示；SAVE 任意槽可存。
- 损坏：cjson.decode 失败→「存档文件损坏」拒绝；版本不等→「版本不兼容」；不存在→「存档不存在」。GetSlotInfo 标 corrupt 显示「存档损坏」。
- resumeState：session.currentState（仅 GAMEPLAY 子态会被写入）；非法值 EnterSessionState 回退 MAIN_MENU。
- 未保存：UI 节点/相机位置/摇杆状态/bottomMode/逐字进度/覆盖层打开状态（pendingStoryUI 仅记录类型，恢复时由宿主重放当前等待指令自然重建）。

## 9. 16:9 与适配

- 逻辑分辨率：`UI.GetViewportSize()` 基准像素（物理/DPR，UI.Scale.DEFAULT）；`graphics:SetMode` 未使用。
- 16:9：Display.GetSafeRect contain 居中；非 16:9 区域黑根填充；safePanel overflow=hidden 裁切。
- 坐标：UI 布局用安全区内 absolute/百分比；触摸事件为全屏基准像素，StateStack 过滤黑边并传 safeX/safeY；世界命中用确定性相机公式（GetCameraOffset 与投影同公式）。
- 每帧 UpdateSafeRect 响应尺寸变化。
- 风险（P3）：字号/卡片宽度为固定基准像素，极窄竖屏下安全画面很小，设置页 480 宽卡片可能超出安全区（未实测竖屏）。

## 10. 资源引用（实测）

- 已加载：StartMenu 7 张（0000-0003,0005-0007）、SavenLaod 9 张（(2)_0001/0002/0003×2/0005、0006/0008/0009/0010）、Fonts 2 个。
- 存在但未引用：`HUD/`（55 张，8.5M，含 主界面(1)_ 重复套）、`Inventory/`（7 张）、`Settings/`（5 张）——仍被打包进 dist（asset_dirs 全量）。
- 代码引用但缺失：无（MainMenu 注释已说明无 0004）。
- 孤儿 meta：SavenLaod 5 个 `存读档_000x_*.png.meta` 无对应 PNG（旧版被 (2)_ 前缀替换）。
- 风险文件名：中文+括号+全角括号（`存读档(2)_…`、`左下边框(遥感）.png`），Web/CDN 需 URL 编码（当前构建已正常处理）。
- 测试产物：screenshots/ 内 audit_*.png 为本次审计截图。
