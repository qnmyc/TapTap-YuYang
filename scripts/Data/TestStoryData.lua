-- ============================================================================
-- 测试剧情数据（演示用中文剧情文案）
-- 职责：集中存放演示剧情文本、背景、剧情节点。
--       与播放系统（StoryRunner）完全分离，后续替换正式文案时只改本文件。
--
-- 数据格式：Lua Table（理由：项目本身是 Lua，表结构可直接被引擎加载与
--   断言，无需引入解析依赖；字段即文档，便于人工维护与将来批量导入正式
--   文案时按同一 schema 转换）。
--
-- 两代节点格式（StoryRunner 自动识别）：
--   1. 旧格式（lines/choices/onComplete）：intro / investigation 等历史节点，
--      由执行器内部适配为指令流，行为保持不变。
--   2. 新格式（cmds 指令列表，v0.14 起）：test_* 测试树使用。
--
-- 新格式指令（第一阶段）：
--   say { speaker, text }                角色对白
--   thought { speaker, text }            内心独白（类型与样式均区别于对白）
--   narration { text }                   旁白（不显示角色名）
--   choice { options = { { id, text, goto, visibleIf?, enabledIf?, effects? } } }
--   set_flag { key, value }              value 支持 boolean / number / string
--   condition { flag, op, value?, then_goto, else_goto? }
--       op: exists / is_true / is_false / eq / ne / lt / gt / le / ge
--   goto { node }                        跳转（不返回）
--   call { node }                        子节点调用（结束后返回调用位置）
--   return {}                            子节点结束，返回调用位置
--   system_message { mode, text }        mode: toast(短暂) / modal(需确认) / banner(重要)
--   show_phone { sender?, anonymous?, text, requireConfirm? }
--   show_document { docId, title, body, pages? }   pages 预留多页（v1 只显示 body）
--   checkpoint {}                        调用现有存档系统创建检查点
--   enter_state { state }                暂停剧情并进入指定状态
--   end { mode }                         mode: source(返回来源状态) /
--                                        state(需配 state 字段) / node(需配 node 字段)
--
-- 制作/演出指令（本轮预留、未实现，执行到时给出清晰错误，不静默跳过）：
--   set_background / show_portrait / hide_portrait / play_sfx / play_bgm /
--   screen_effect。玩家文本与制作指令分离：剧情数据中不得出现
--   「（屏幕黑屏。）」这类当作旁白显示的演出说明。
-- ============================================================================

local M = {}

-- 新格式测试树入口（由 StartStoryTest("test_opening") 启动）
M.TEST_TREE_START_NODE = "test_opening"


-- 新游戏起始剧情节点
M.START_NODE = "intro"

-- 占位背景：id → 纯色 RGBA。正式版本可替换为真实背景资源 id。
M.backgrounds = {
    bg0 = { 30, 34, 46, 255 },      -- 深海军蓝
    bg1 = { 43, 48, 64, 255 },      -- 深蓝灰
    bg2 = { 62, 48, 70, 255 },      -- 深紫灰
    bg_choice = { 40, 40, 55, 255 },-- 选择测试
}

-- ============================================================================
-- 剧情节点定义
--
-- lines[].type 支持的指令类型：
--   narration  旁白
--   dialogue   角色对白（需 speaker）
--   monologue  内心独白
--   system     系统提示
--
-- lines[].background  可选：该句开始前临时切换背景
-- node.background     可选：节点开始前设置背景
--
-- node.choices        可选：简单选择
--   { text = "选项文字", flag = { key, value }, jump = "节点id" }
--
-- node.onComplete     可选：台词结束后按顺序执行的动作列表
--   { type = "setFlag", key = "...", value = true }
--   { type = "jump", node = "节点id" }
--   { type = "checkpoint" }              创建自动存档检查点
--   { type = "startInvestigation" }      进入调查状态
--   { type = "enterState", state = "MAIN_MENU" }
-- ============================================================================

M.nodes = {

    -- 新游戏起始：旁白 → 对白 → 系统提示 → 进入调查
    intro = {
        id = "intro",
        background = "bg0",
        lines = {
            { type = "narration", text = "深夜的档案馆里，台灯的光圈外浮着细小的灰尘。" },
            { type = "dialogue", speaker = "陈默", text = "编号对不上……有人抽走了卷宗里的一页，又在封底补了批注。" },
            { type = "system", text = "档案出现异常——先检查桌面上的物件。" },
        },
        onComplete = {
            { type = "startInvestigation" },
        },
    },

    -- 首次调查「旧档案盒」的文本
    investigate_item_first = {
        id = "investigate_item_first",
        background = "bg1",
        lines = {
            { type = "narration", text = "你拿起桌角的旧档案盒，盒面贴着「雾桥失踪案」的标签。" },
            { type = "monologue", speaker = "陈默", text = "盒底压着半张烧焦的字条，上面的字迹……像是我认识的人。" },
        },
        onComplete = {
            { type = "startInvestigation" },
        },
    },

    -- 重复调查「旧档案盒」的文本
    investigate_item_repeat = {
        id = "investigate_item_repeat",
        background = "bg1",
        lines = {
            { type = "dialogue", speaker = "陈默", text = "盒里已经没有更多东西了，那张字条我收进了口袋。" },
            { type = "system", text = "该物件的线索已记录在案。" },
        },
        onComplete = {
            { type = "startInvestigation" },
        },
    },

    -- 必要调查完成后的结束文本，并创建自动存档检查点
    investigation_complete = {
        id = "investigation_complete",
        background = "bg2",
        lines = {
            { type = "system", text = "必要线索已全部收集。" },
            { type = "narration", text = "你在值班日志上写下结论，档案袋重新封了口。" },
        },
        onComplete = {
            { type = "setFlag", key = "test_flow_completed", value = true },
            { type = "checkpoint" },
            { type = "enterState", state = "MAIN_MENU" },
        },
    },

    -- 简单选择测试（主菜单「选择测试」进入，不参与主流程）
    choice_demo = {
        id = "choice_demo",
        background = "bg_choice",
        lines = {
            { type = "narration", text = "批注栏末尾留着一道选择题：这条线索该如何归档？" },
        },
        choices = {
            { text = "选择 A", flag = { key = "choice_a", value = true }, jump = "choice_demo_a" },
            { text = "选择 B", flag = { key = "choice_b", value = true }, jump = "choice_demo_b" },
        },
    },

    choice_demo_a = {
        id = "choice_demo_a",
        background = "bg_choice",
        lines = {
            { type = "system", text = "你选择了把线索归档封存。" },
        },
        onComplete = {
            { type = "enterState", state = "MAIN_MENU" },
        },
    },

    choice_demo_b = {
        id = "choice_demo_b",
        background = "bg_choice",
        lines = {
            { type = "system", text = "你选择了把线索移交上报。" },
        },
        onComplete = {
            { type = "enterState", state = "MAIN_MENU" },
        },
    },

    -- 探索模式开场对话：进入 EXPLORATION 场景时播放，不切换状态。
    -- 三句播完后点击对话框 → 出现分支选项（推进/结束）。
    exploration_start = {
        id = "exploration_start",
        lines = {
            { type = "narration", text = "雨夜，你推门走进存放旧卷宗的地下档案室。" },
            { type = "dialogue", speaker = "陈默", text = "先熟悉一下环境——拖动左下摇杆，或用键盘 WASD 四处看看。" },
            { type = "system", text = "点击菜单可暂停，底部「功能」页签藏有线索入口。" },
        },
        choices = {
            { text = "继续追查线索", flag = { key = "exploration_item_advance", value = true }, jump = "exploration_item_advance" },
            { text = "就此收手离开", flag = { key = "exploration_item_exit", value = true }, jump = "exploration_item_exit" },
        },
    },

    -- 探索待命节点：对话盒常驻显示，点击对话框即出现分支选项；
    -- 也可直接点击场景中的「旧档案盒」开始调查对话。
    exploration_idle = {
        id = "exploration_idle",
        lines = {
            { type = "system", text = "暂无新线索：点按对话框查看下一步，或再查一次角落的旧档案盒。" },
        },
        choices = {
            { text = "继续追查线索", flag = { key = "exploration_item_advance", value = true }, jump = "exploration_item_advance" },
            { text = "就此收手离开", flag = { key = "exploration_item_exit", value = true }, jump = "exploration_item_exit" },
        },
    },

    -- 探索内调查物品分支对话：点击场景中的「旧档案盒」后播放
    -- 两个选项：选项1 继续追查（留探索待命），选项2 收手离开（回主菜单）
    exploration_item_probe = {
        id = "exploration_item_probe",
        lines = {
            { type = "narration", text = "你走近查看，角落的旧档案盒半开着，露出一角泛黄的字条。" },
            { type = "system", text = "它似乎藏着什么，你打算怎么处理？" },
        },
        choices = {
            { text = "继续追查线索", flag = { key = "exploration_item_advance", value = true }, jump = "exploration_item_advance" },
            { text = "就此收手离开", flag = { key = "exploration_item_exit", value = true }, jump = "exploration_item_exit" },
        },
    },

    -- 分支选项1：继续追查线索 → 进入 STORY 完整剧情流程（test_opening 测试树，
    -- 覆盖全部对话功能：旁白/对白/独白/选项/条件/分支/汇合/call/enter_state/
    -- 系统提示/手机/文档/检查点），流程结束 end source 回到探索待命。
    -- 修复 v0.15.1：原实现 jump 回 exploration_idle 造成「继续追查线索」无限
    -- 待命循环，流程无法前进。
    exploration_item_advance = {
        id = "exploration_item_advance",
        lines = {
            { type = "system", text = "你决定继续追查——是时候翻开那份真正的卷宗了。" },
        },
        onComplete = {
            { type = "setFlag", key = "exploration_intro_done", value = true },
            { type = "setFlag", key = "exploration_item_probed", value = true },
            { type = "enterState", state = "STORY", node = "test_opening" },
        },
    },

    -- 分支选项2：就此收手（返回主菜单，结束本次探索）
    exploration_item_exit = {
        id = "exploration_item_exit",
        lines = {
            { type = "system", text = "你合上档案盒，决定今晚的调查先告一段落。" },
        },
        onComplete = {
            { type = "enterState", state = "MAIN_MENU" },
        },
    },

    -- ================================================================
    -- 新格式测试树（v0.14 数据驱动剧情系统验证）
    -- 入口：test_opening（由 StartStoryTest("test_opening") 启动）
    -- 覆盖：旁白/对白/独白 → 分支 → 汇合 → call/return →
    --       enter_state INVESTIGATION → 条件选项 → 系统提示三形态 →
    --       手机 → 文档 → checkpoint → end
    -- ================================================================

    test_opening = {
        id = "test_opening",
        cmds = {
            { type = "narration", text = "深夜，档案室的气温比走廊低了许多。" },
            { type = "say", speaker = "陈默", text = "我在雾桥失踪案的卷宗上待了三年，它从没有像今晚这么干净。" },
            { type = "thought", speaker = "陈默", text = "干净得反常，像有人赶在我之前，抽走了最关键的一页。" },
            {
                type = "choice",
                options = {
                    {
                        id = "opt_a",
                        text = "沿走廊左侧的档案架搜索",
                        ["goto"] = "test_branch_a",
                        effects = { { type = "set_flag", key = "test_branch", value = "a" } },
                    },
                    {
                        id = "opt_b",
                        text = "查看走廊右侧的办公桌",
                        ["goto"] = "test_branch_b",
                        effects = { { type = "set_flag", key = "test_branch", value = "b" } },
                    },
                    {
                        -- 显示但暂时不可选择的选项（条件未满足时灰色不可点）
                        id = "opt_locked",
                        text = "打开上锁的保险柜（尚未找到钥匙）",
                        ["goto"] = "test_branch_a",
                        enabledIf = { flag = "test_unlock_hidden", op = "is_true" },
                    },
                },
            },
        },
    },

    test_branch_a = {
        id = "test_branch_a",
        cmds = {
            { type = "say", speaker = "陈默", text = "你在左侧档案架中翻出一本旧词典，书页间夹着一把黄铜钥匙。" },
            { type = "goto", node = "test_merge" },
        },
    },

    test_branch_b = {
        id = "test_branch_b",
        cmds = {
            { type = "say", speaker = "陈默", text = "你在右侧办公桌的抽屉底层，摸到一张被雨浸皱的车票。" },
            { type = "goto", node = "test_merge" },
        },
    },

    -- 两条分支汇合到公共节点（不复制公共剧情）
    test_merge = {
        id = "test_merge",
        cmds = {
            { type = "narration", text = "两条线索，最后都指向窗台边那叠旧报纸。" },
            {
                type = "condition",
                flag = "test_branch",
                op = "eq",
                value = "a",
                then_goto = "test_merge_saw_a",
                else_goto = "test_merge_saw_b",
            },
        },
    },

    test_merge_saw_a = {
        id = "test_merge_saw_a",
        cmds = {
            { type = "say", speaker = "陈默", text = "记录显示，我刚才走的是左侧档案架的路线。" },
            { type = "goto", node = "test_merge_common" },
        },
    },

    test_merge_saw_b = {
        id = "test_merge_saw_b",
        cmds = {
            { type = "say", speaker = "陈默", text = "记录显示，我刚才查的是右侧办公桌的方向。" },
            { type = "goto", node = "test_merge_common" },
        },
    },

    -- 公共节点：验证 call / return；enter_state 暂停后外层恢复点 = 下一条指令，
    -- 调查完成后经外层恢复继续 → goto test_after_investigation。
    test_merge_common = {
        id = "test_merge_common",
        cmds = {
            { type = "narration", text = "该调阅卷宗里夹着的那份目击证词了。" },
            { type = "call", node = "test_sub_call" },
            { type = "narration", text = "证词读毕，线索又回到主线卷宗上。" },
            { type = "set_flag", key = "test_sub_called", value = true },
            { type = "enter_state", state = "INVESTIGATION" },
            { type = "goto", node = "test_after_investigation" },
        },
    },

    -- call 调用的子节点：验证 return 返回调用位置
    test_sub_call = {
        id = "test_sub_call",
        cmds = {
            { type = "narration", text = "证词摘要：雾桥失踪当晚，有人看见一辆没挂牌的黑色轿车停在桥头。" },
            { type = "return" },
        },
    },

    -- enter_state INVESTIGATION 后恢复：验证条件选项（根据已有 Flag 出现额外选项）
    test_after_investigation = {
        id = "test_after_investigation",
        cmds = {
            { type = "narration", text = "你回到值班室，把零散的线索在桌上摊开。" },
            { type = "system_message", mode = "banner", text = "任务更新：前往二楼资料室核对旧索引" },
            {
                type = "choice",
                options = {
                    {
                        id = "continue_normal",
                        text = "继续核对档案索引",
                        ["goto"] = "test_phone_doc",
                    },
                    {
                        -- 根据 Flag 出现的选项：调查过旧档案盒后才可见
                        id = "extra_from_flag",
                        text = "提及旧档案盒里的那张字条",
                        ["goto"] = "test_phone_doc",
                        visibleIf = { flag = "investigated_test_item", op = "is_true" },
                        effects = { { type = "set_flag", key = "test_extra_chosen", value = true } },
                    },
                },
            },
        },
    },

    -- 系统提示（三形态）+ 手机 + 文档 + 检查点
    test_phone_doc = {
        id = "test_phone_doc",
        cmds = {
            { type = "system_message", mode = "toast", text = "手机屏幕亮起：一条没有存号码的消息。" },
            {
                type = "show_phone",
                sender = "陌生号码",
                anonymous = false,
                text = "别再查雾桥案了。有人在看着你。",
                requireConfirm = true,
            },
            { type = "say", speaker = "陈默", text = "我盯着屏幕，拇指悬在键盘上方，迟迟没有按下回复。" },
            {
                type = "show_document",
                docId = "test_doc_01",
                title = "雾桥失踪案 · 物证清册",
                body = "烧焦字条一页，笔迹疑似失踪者本人；雨夜车痕照片一张，车型待比对。卷宗曾被抽页，缺页内容不明，建议继续排查。",
            },
            { type = "system_message", mode = "modal", text = "今晚的调查记录将加密归档，是否确认关闭？" },
            { type = "checkpoint" },
            { type = "goto", node = "test_ending" },
        },
    },

    -- 结束节点：显式指定去向（返回来源状态）
    test_ending = {
        id = "test_ending",
        cmds = {
            { type = "narration", text = "卷宗合拢，档案室重归寂静——雾桥的雾，似乎更浓了。" },
            { type = "end", mode = "source" },
        },
    },

    -- 测试夹具：未知指令 → 必须清晰报错，不得静默跳过
    test_bad_cmd = {
        id = "test_bad_cmd",
        cmds = {
            { type = "bogus_command_for_test" },
        },
    },

    -- 测试夹具：预留演出指令（本轮未实现）→ 必须清晰报错
    test_reserved_cmd = {
        id = "test_reserved_cmd",
        cmds = {
            { type = "play_bgm", name = "test_theme" },
        },
    },
}

return M
