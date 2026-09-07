# 迷雾档案 — 构建与测试（审计实测，2026-08-31）

## 1. 构建环境

| 项 | 值 |
|----|----|
| 构建工具 | Maker MCP `build`（唯一正式构建入口，禁止自写构建脚本） |
| 入口 | `scripts/main.lua`（`.project/project.json` entry=main.lua，version=1.0.2） |
| 引擎运行时 | `/workspace/.cli/UrhoXRuntime`（linux，20260814-1946-675635e） |
| 产物 | `/workspace/dist/`（37M；index.html + assets + 版本目录 1.0.2） |
| 资源打包 | `.project/settings.json` build.asset_dirs = assets + scripts（全量，generate_fs_path=true） |
| 模式 | 单机（@runtime.multiplayer.enabled=false）；发布配置 taptap_publish 已存在（app_id=918641） |

## 2. 构建步骤

1. 修改 `scripts/` 代码后，LSP 诊断（`textDocument/diagnostic` severity≥2）确认 0 Error。
2. 调用 MCP `build`（entry=main.lua, scriptsPath=scripts）。
3. 构建含 Lua LSP 语法校验；成功后 dist 自动刷新（预览服务直接对外，勿起 dev server）。

本次审计结果：**build 成功，0 错误；LSP errors=0（723 warnings，均为测试文件类型收窄类，历史一致）**。

## 3. 运行步骤

- Web 预览：构建后直接访问预览（dist 已托管）。
- headless 运行（测试/截图）：
  `cd /workspace && ./.cli/UrhoXRuntime scripts/<入口>.lua -tapcode_dir=/workspace -tool_mode -skip_login [选项]`
  注意：**`-tapcode_dir` 必须传项目根 `/workspace`**（传 scripts/ 会导致 `Module not found: Core/...`，因为 Lua 搜索路径含 tapcode_dir 根）。
  截图追加：`-graphicssurfaceless -screenshot=<绝对路径> -screenshot-frame=N`。
  完整链路自动验收：主入口追加 `-autotest`。

## 4. 当前测试流程（9 个 headless 入口，均勿删）

| 入口 | 覆盖 | 本次结果 |
|------|------|----------|
| Test/ExplorationUnitTest | 归一化/摇杆优先/钳制/HP-SP 钳制/状态条百分比 | 21 PASS / 0 FAIL |
| Test/ExplorationMoveTest | 摇杆端到端移动/暂停冻结/双模式门控 | 0 FAIL |
| Test/ExplorationFlowTest | PAUSE→PLACEHOLDER 栈、背包占位、存→读恢复 EXPLORATION | 0 FAIL |
| Test/ExplorationDialogueTest | 新游戏开场三句/同屏移动/点对话框出选项/待命常驻 | 0 FAIL（21 断言） |
| Test/ExplorationProbeTest | 物品点击真实鼠标链路/分支两路/重复调查/回主菜单 | 0 FAIL（18 断言） |
| Test/ClickTest | 挂载层子树点击兜底（HUD 暂停→PAUSE→ESC） | 0 FAIL（3） |
| Test/ClickTest2 | 主菜单书脊热区→对话推进→PAUSE 全点击链路 | 0 FAIL（5） |
| Test/StorySystemTest | 剧情系统 16 项验收（分支/汇合/call/enter_state/三形态/手机/文档/检查点/报错夹具/历史/序列化往返） | 78 PASS / 0 FAIL |
| Test/AutoTest（经 main.lua -autotest） | BOOT→菜单→新游戏→探索→剧情→调查→存/重启/读→损坏/版本/缺失→选择 | **44 PASS / 0 FAIL** |
| Test/ExplorationShot | 截图辅助（-state / -mode / -loadtest） | 截图 2 张验证渲染 |

合计断言：21+16+14+21+18+3+5+78+44 ≈ 220 项，全绿。

## 5. 已验证功能（headless + 截图）

启动→BOOT→主菜单；新游戏→IN_GAME+EXPLORATION（场景/摇杆/HUD/对话同屏）；八方向移动与暂停冻结；暂停/恢复；PAUSE 栈（设置占位、存读档入口、退出主菜单）；存 16 槽 + 确认条文案（空/覆盖）；读档恢复（节点/指令下标/flags/调查/HP-SP/历史）；损坏/版本/缺失存档安全拒绝；剧情：逐字两次点击、样式区分、分支汇合、call/return、enter_state 调查后「继续剧情」、toast/banner/modal、手机/文档、checkpoint 自动存档、历史 H；主菜单设置页三滑杆 + 偏好持久化 + 亮度蒙层；16:9 黑边不响应。

## 6. 未验证 / 无法在本环境验证

- 真实触摸设备多点触控、真实音频输出（headless audio 初始化 ERROR 属环境限制，SettingsManager 已静默兜底）。
- Web 预览端真实鼠标/触摸手感（点击链路有 ClickTest2 覆盖，但 headless 合成事件与真机存在差异，见 CLAUDE 避雷）。
- 竖屏/超宽极端比例 UI 表现（仅 16:9 截图）。
- TapTap 发布链路（本次未发布）。

## 7. 常见失败点（实测记录）

1. `-tapcode_dir` 传错 → `Module not found: Core/PlayerController`。
2. headless 无显示 shadercache 报 ShaderError：环境固有警告，不影响逻辑测试与截图。
3. AutoTest 阶段 8 等待沙箱文件写入有延迟：直接运行 `Test/AutoTest.lua` 若超时，改走 `main.lua -autotest`（已验证完整通过）。
4. 测试运行结束引擎不自动退出：用 timeout 包裹，EXIT=124 不代表失败，以 `结果：N 项失败` 行为准。
5. LSP stale buffer：报的行号对不上磁盘时以 probe/headless 实测为准。
