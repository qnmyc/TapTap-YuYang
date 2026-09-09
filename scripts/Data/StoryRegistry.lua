-- ============================================================================
-- StoryRegistry：正式剧情全局注册表
-- 职责：登记稳定 ID（说话人 / 线索 / 世界观 / 文档 / 场景），供
--       规范化剧情 TXT 验证器检查引用合法性；转换工具把 speaker_id
--       翻译成显示名写入生成数据（运行时不依赖本表）。
-- 新增角色/条目时只改这里；禁止在剧情 TXT 里使用未登记的 ID。
-- ============================================================================

local LoreBookData = require("Data/LoreBookData")

local M = {}

-- 说话人：稳定 speaker_id → 显示名
-- （NPC 对话与配角对话共用 dialogue 类型，靠 speaker 区分，不做两套）
M.speakers = {
    zhao_ye = { display_name = "赵叶" },              -- 主角
    ethereal_voice = { display_name = "空灵之声" },    -- 开场噩梦中的飘忽声音
    -- 以下为原始剧本中已出现、后续导入会用到的角色（提前登记，避免二次改名）
    ghost_soul = { display_name = "鬼魂" },            -- 低阶游魂（序号35）
    zhou_dawei = { display_name = "周大伟" },          -- 周大伟鬼魂（序号54+）
    zhang_fengting = { display_name = "张风霆" },      -- 行疆旅社第三队前任队长
    chen_rong = { display_name = "陈蓉" },             -- 市一中教务处主任（NPC对话）
    wang_dama = { display_name = "王大妈" },           -- 房东（房东的亲妈）
    wang_lingling = { display_name = "王灵灵" },       -- （回忆/信件中出现）
    zhou_yuanan = { display_name = "周愿安" },         -- 周大伟之女
    unknown_curly_haired_woman = { display_name = "卷发女人" }, -- 花坛闲聊者（身份未确认；确认后只改显示名不改机器 ID）
    gate_guard = { display_name = "校门保安" },        -- 第二幕：市一中门口传达室保安
    old_sun = { display_name = "老孙" },               -- 第二幕：传达室保安（周大伟旧工友）
    -- 第三幕（试探与监视记录）
    hat_man = { display_name = "戴帽男子" },           -- 宝聚永执行者（巷口街角交付 U 盘）
    old_doctor = { display_name = "老医生" },          -- 第三幕新版巷战：被锚点扰动的社区医生亡魂
    -- 第四幕（图书馆与知情人）
    li_jianguo = { display_name = "李建国" },          -- 私家侦探亡魂（知情人；归途小巷 PvE，超度路线临终遗言）
}

-- 线索条目：clue_id → 描述（give_clue 指令引用）
M.clues = {
    promotion_letter = { title = "行疆旅社的擢升信" },  -- 邮箱信一（决策6：擢升信关键物品+线索双轨）
    zhou_family = { title = "周家父女" },              -- 序号29 获得主线线索（邮箱信二·匿名纸条）
    notebook_words = { title = "笔记本划掉的字" },      -- 序号10（后续导入用）
    zhou_death = { title = "周大伟的死因" },            -- 序号116（后续导入用）
    baojuyong_zhou = { title = "宝聚永与周愿安" },      -- 序号168（后续导入用）
    burnt_letter = { title = "烧焦的纸角（死）" },      -- 序号95 车棚残片
    golden_snake_payer = { title = "纹着金蛇的付钱人" }, -- 次日花坛偷听（第一幕）
    zhang_contract = { title = "张风霆的外聘合同" },     -- 次日合同收束（第一幕末【主线线索更新】）
    -- 第二幕（市一中异常事件）
    anchor = { title = "锚点" },                        -- 报废扫帚下魇祟石刻【主线线索更新·锚点】
    anchor_positions = { title = "其余锚点位置" },       -- 外墙涂鸦（阴阳眼）四处锚点提示
    yin_liquid = { title = "阴液痕迹" },                -- 滴水水管（阴阳眼）
    zhou_school = { title = "周大伟与市一中" },          -- 旧通知栏
    zhou_workorder = { title = "周大伟的工单" },         -- 雨披电动车储物箱
    gray_footprints = { title = "灰白脚印" },            -- 车棚地面痕迹（阴阳眼）
    locked_gate = { title = "上锁的铁门" },              -- 操场一角铁门（指向后续章节）
    sun_note = { title = "传达室孙爷爷" },               -- 藤蔓下铁盒字条（老孙可选支线前置）
    golden_cig = { title = "三道金线的烟头" },           -- 旧仓库内部墙角（戴帽男子曾停留）
    spine_root_pattern = { title = "脊椎树根纹路" },     -- 车棚战斗：折叠鬼身上的定魂年限痕迹
    yuanan_talisman = { title = "周愿安的护身符" },      -- 车棚战后【获得剧情线索】
    zhou_last_whereabouts = { title = "周大伟的最后行踪" }, -- 老孙支线【主线线索更新】
    -- 第三幕（试探与监视记录）
    bjo_dinghun = { title = "定魂傀儡" },               -- 审讯残片：爬壁鬼是宝聚永禁术「定魂」固定的傀儡
    bjo_test_mark = { title = "测试与标记周愿安" },      -- 审讯残片：宝聚永测试周愿安阴阳眼并标记她
    bjo_remote = { title = "戴帽男子远程驱策" },         -- 审讯残片：戴帽男子通过远程符阵驱策鬼物
    yuanan_surveillance = { title = "周愿安早知被监视" }, -- 试探：她早知道宝聚永打生活费/监视，一直在等
    lib_borrow = { title = "灵灵的图书馆借阅记录" },     -- U盘文件1：三年前11月借阅符法书籍（张风霆批准）
    dayan_ticket = { title = "大雁山门票存根" },         -- U盘文件2：三年前12月25日门票，背面「山涧左转第三块石头下面」
    last_trace = { title = "灵灵的最后行踪" },           -- U盘文件3：12月25日进入大雁山后山未再出来
    fuwen_analysis = { title = "灵灵的符纹分析" },       -- U盘文件4：「不是师父的画法，是叶儿的」——指向赵叶为真凶
    yuanan_confess = { title = "周愿安的坦白" },         -- 返回坦白：母亲是王灵灵，等了半年，知道赵叶与母死有关
    hat_recruit = { title = "戴帽男子的拉拢" },          -- 巷口街角：戴帽男子知赵叶是解封术真凶，代表宝聚永拉拢
    dayan_quest = { title = "前往大雁山" },             -- 深夜收束：主线任务（寻找灵灵留下的线索）
    -- 第三幕新版老医生亡魂战（story2.docx）：四条观察 + 四条溯魂 + 结论。
    doctor_white_coat = { title = "洗白的白大褂" },
    doctor_stethoscope = { title = "攥着听诊器" },
    doctor_avoids_vitals = { title = "不瞄准要害" },
    doctor_muttering_patient = { title = "念叨「病人」" },
    doctor_clinic_light = { title = "诊所的灯" },
    doctor_midnight_knock = { title = "半夜的敲门声" },
    doctor_bloodless_wound = { title = "不流血的伤口" },
    doctor_last_stitch = { title = "最后一针" },
    doctor_truth = { title = "老医生的执念" },
    -- 第四幕（图书馆与知情人）：线索池 A-E（怨气盾推理连线用）+ 坦白/知情人线索
    ch04_clue_a = { title = "灵灵的借阅记录" },         -- 图书馆探索·借阅登记册（推理连线A）
    ch04_clue_b = { title = "大雁山不明尸体报道" },     -- 图书馆探索·旧报纸合订本（推理连线B）
    ch04_clue_c = { title = "私家侦探李建国失踪记录" }, -- 图书馆探索·失踪人口档案（推理连线C，需张风霆工作证）
    ch04_clue_d = { title = "侦探事务所文件袋" },       -- 图书馆探索·储物柜（内壁金蛇纹章划痕，推理连线D）
    ch04_clue_e = { title = "灵灵刻在桌面的符纹" },     -- 图书馆探索·灵灵的座位（「起手偏左，收笔带钩。不是师父。」）
    zhang_confess = { title = "张风霆的大雁山坦白" },   -- 小花园：三年前被派去劝阻灵灵、争执后离开、灵灵遇害
    lingling_doubt = { title = "灵灵的怀疑" },          -- 小花园：灵灵说解封术的人不是黄静淑
    informed_identity = { title = "知情人的身份" },     -- 归途小巷：亡魂是私家侦探李建国，自己滞留于此
    li_truth = { title = "李建国遇害真相" },            -- 推理结论：为女儿筹款两头收钱，最终被宝聚永设局灭口
    informed_memory = { title = "李建国的生前记忆", legacy_only = true }, -- 旧存档兼容聚合 ID；新版拆成下列四条溯魂线索，不再显示
    informed_dying = { title = "知情人的临终遗言" },    -- 超度路线专属：「笔记本……藏在……大雁山……第三块石头……」
    dayan_stronghold = { title = "前往大雁山据点" },    -- 第四幕收束：寻找灵灵日记与宝聚永据点（同行赵叶/周愿安/张风霆）
    -- 第四幕新版李建国亡魂战（story2.docx）。
    li_obs_old_coat = { title = "旧风衣与笔记本" },
    li_obs_clenched_hand = { title = "攥紧的右手" },
    li_obs_camera_recorder = { title = "相机与录音笔" },
    li_obs_muttering_not_enough = { title = "念叨「不够」" },
    li_trace_hospital_bench = { title = "医院的长椅" },
    li_trace_lingling_commission = { title = "灵灵的委托" },
    li_trace_hat_deal = { title = "戴帽男子的交易" },
    li_trace_mountain_trap = { title = "大雁山的陷阱" },
    -- ------------------------------------------------------------------
    -- 第二幕车棚战斗·观察线索（战斗中按触发条件经统一线索接口获得）。
    -- battle 规则现已接入，旧式线索列表不再屏蔽这些记录；因果簿仍以
    -- clue_<id> 剧情旗标判断玩家是否真正获得。id 与 BattleData 一致。
    obs_broken_nails = { title = "断裂的指甲", source = "battle", locked = false },
    obs_always_climbing = { title = "总是向上爬", source = "battle", locked = false },
    obs_not_aiming_vitals = { title = "不瞄准要害", source = "battle", locked = false },
    obs_muttering_child = { title = "念叨「孩子」", source = "battle", locked = false },
    -- 第二幕车棚战斗·溯魂线索（读表四：战斗中使用溯魂技能逐次获得）。
    trace_smoking_building = { title = "冒烟的旧楼", source = "battle", locked = false },
    trace_climbing_woman = { title = "攀爬的女人", source = "battle", locked = false },
    trace_heart_rending_cry = { title = "撕心裂肺的喊声", source = "battle", locked = false },
    trace_the_fall = { title = "坠落", source = "battle", locked = false },
}

--- 旧式列表的可见性过滤。因果簿不调用本函数；它按实际获得旗标显示内容。
---@param clueId string
---@return boolean
function M.IsClueVisible(clueId)
    local def = M.clues[clueId]
    if not def then
        return false
    end
    return def.locked ~= true
end

--- 返回旧式列表当前可见（未锁定）的线索 id；因果簿使用 ClueNotebookData。
---@return string[]
function M.GetVisibleClueIds()
    local ids = {}
    for clueId, def in pairs(M.clues) do
        if def.locked ~= true then
            ids[#ids + 1] = clueId
        end
    end
    table.sort(ids)
    return ids
end

-- 世界观条目：lore_id → 完整词条（unlock_lore 指令与世界观页面共用）。
M.lore = LoreBookData.byId

-- 文档：doc_id → 描述（document 指令引用）
M.documents = {
    waipin_contract = { title = "外聘合同" },          -- 次日张风霆交付（第一幕末）
    yuanan_dossier = { title = "周愿安的学生档案" },   -- 第二幕：车上张风霆交付牛皮纸信封
    -- 第三幕：戴帽男子交付的宝聚永监视记录 U 盘（WL-1225 文件夹，四份文件）
    usb_lib_borrow = { title = "市图书馆_借阅记录.txt" },   -- U盘文件1
    usb_dayan_record = { title = "大雁山_出入记录.jpg" },   -- U盘文件2
    usb_last_trace = { title = "最后行踪.txt" },           -- U盘文件3
    usb_fuwen = { title = "符纹分析_截图.png" },            -- U盘文件4
    -- 第四幕：张风霆带来的借阅记录打印件
    borrow_printout = { title = "灵灵借阅记录（打印件）" },  -- 次日上午张风霆交付（决定去图书馆）
    -- 后续（行疆擢升公函等）在此登记
}

-- 场景/探索区域：scene_id → 描述（调查触发剧情引用；GameSceneView 按 current_scene flag 显隐调查物品）
-- scene_id 采用统一规格全名；旧短 ID 由 M.scene_alias 兼容映射（旧存档/旧测试）。
M.scenes = {
    ch01_rental_room = { title = "出租屋" },                    -- 序号8 自由探索——屋内
    ch01_apartment_corridor = { title = "楼道" },               -- 序号15 自由探索——楼道
    ch01_mailbox_landing = { title = "一楼邮箱区" },             -- 场景2电梯下行；邮箱位于场景3
    ch01_building_yard = { title = "楼外空地" },                 -- 场景3左侧连续移动进入场景5
    ch01_abandoned_carport = { title = "废车棚" },
    ch01_carport_loft = { title = "车棚夹层" },
    ch01_safehouse = { title = "安全屋" },                      -- 复用出租屋资源；安全屋模式不触发敌袭
    ch01_rental_room_next_day = { title = "出租屋（次日下午）" }, -- 复用出租屋资源；日间状态，无调查物
    -- 第二幕（市一中异常事件）
    ch02_school_office = { title = "教务处" },                   -- STORY 线性段（陈蓉交涉），无探索
    ch02_school_campus = { title = "市一中校园" },               -- 自由探索（11 个调查物）
    ch02_old_warehouse = { title = "旧仓库内部" },               -- 可选小型探索区（2 个调查物）；后窗=主线战斗入口
    ch02_guard_room = { title = "传达室" },                      -- 老孙可选对话（内嵌于校园，无独立调查物；预留）
    ch02_safehouse_night = { title = "安全屋（第二幕当晚）" },    -- 复用出租屋资源；第二幕收束待命（第三幕入口预留）
    -- 第三幕（试探与监视记录）：线性 STORY 场景（无调查物，复用出租屋/巷战美术）
    ch03_safehouse = { title = "安全屋（审讯/试探）" },          -- 第二幕当晚延续：审讯残片 + 周愿安试探
    ch03_residential_alley = { title = "小区楼下小巷" },         -- 引出跟踪者，两只低阶鬼 PvE（battle_stub 占位）
    ch03_street_corner = { title = "巷口街角" },                 -- 戴帽男子正式接触，交付 U 盘
    ch03_safehouse_return = { title = "安全屋（返回/深夜）" },    -- 周愿安坦白 + 读 U 盘 + 深夜收束待命（第四幕入口预留）
    -- 第四幕（图书馆与知情人）
    ch04_safehouse_morning = { title = "安全屋（次日上午）" },    -- 张风霆送早餐 + 借阅记录打印件（线性 STORY，无调查物）
    ch04_library_archive_room = { title = "市图书馆旧报刊阅览室" }, -- 自由探索（5 个调查物 → 线索 A-E）
    ch04_library_garden = { title = "图书馆外小花园" },           -- 张风霆坦白（线性 STORY 过场）
    ch04_return_alley = { title = "归途小巷" },                   -- 知情人（李建国亡魂）PvE + 怨气盾推理占位 + 超度/灭杀选择
    ch04_safehouse_evening = { title = "安全屋（整理线索/深夜）" }, -- 整理线索 + 决定出发大雁山 + 深夜收束待命（第五幕入口预留）
}

-- 旧场景 ID → 统一规格全名（兼容既有存档 flag 与旧测试；读取侧统一经
-- M.ResolveScene 归一化，不删除旧 ID 语义）
M.scene_alias = {
    rental_room = "ch01_rental_room",
    corridor = "ch01_apartment_corridor",
    bike_shed = "ch01_abandoned_carport",
    school = "ch02_school_campus",
    office = "ch02_school_office",
    warehouse = "ch02_old_warehouse",
    guard_room = "ch02_guard_room",
}

--- 归一化场景 ID（旧短名 → 规格全名；未知值原样返回）
---@param sceneId string|nil
---@return string|nil
function M.ResolveScene(sceneId)
    if type(sceneId) ~= "string" then
        return nil
    end
    return M.scene_alias[sceneId] or sceneId
end

-- 剧情物品：item_id → 定义（give_item 指令引用；同时在此注册进背包模型）
-- 关键物品：不可消耗、不可丢弃（usable/droppable=false），用于触发或阅读剧情。
M.items = {
    burned_letter_fragment = {
        name = "烧焦的纸角",
        description = "从车棚铁盒缝隙里拈出的一片烧焦纸角，边缘蜷曲发黑。"
            .. "阴阳眼下只剩一个字：「死」。他认识这个字迹——那个人教过他画符。",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
        story_flags = { "clue_burnt_letter" },
    },
    -- 第二幕（市一中异常事件）关键物品：均不可消耗/丢弃（剧情载体）
    anchor_stone_carving = {
        name = "魇祟锚点石刻",
        description = "一尊粗糙的石刻，蛇身人面，身上缠绕着藤蔓般的纹路。宝聚永供奉的魇祟，"
            .. "被埋在市一中墙根下作为驱策鬼物的锚点。石刻上残留着「标记」活人的邪气——"
            .. "携带此物者会被附近的鬼物优先锁定。",
        icon = "stone",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
        story_flags = { "clue_anchor" },
    },
    yuanan_old_exam_paper = {
        name = "周愿安的旧试卷",
        description = "一张三年前的满分数学月考卷，姓名栏写着「周愿安」，字迹工整。"
            .. "空白处用铅笔写着一行极小的字：「爸爸今天来接我放学。他说工地的事忙完了。」",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    sealed_wall_climber_fragment = {
        name = "封存的爬壁鬼残片",
        description = "一只即将消散的爬壁鬼碎片，被赵叶以符纸封印。回到安全屋后可以审讯它，"
            .. "询问来历和被驱赶的指令。审讯需要消耗灵力（15 点），且残片的意识可能不完整。",
        icon = "fragment",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    old_sun_card = {
        name = "老孙的名片",
        description = "一张手写的纸条，上面是老孙的电话号码。「如果找到大伟，告诉我一声。」",
        icon = "card",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    -- 第三幕（试探与监视记录）关键物品
    bjo_usb = {
        name = "宝聚永监视记录U盘",
        description = "戴帽男子交给赵叶的金属外壳 U 盘，标签写着「12-25」。里面是宝聚永三年前"
            .. "监视王灵灵的活动记录——文件夹「WL-1225」，含四份文件：市图书馆借阅记录、"
            .. "大雁山出入记录、最后行踪、符纹分析截图。",
        icon = "card",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    low_wall_climber_fragment = {
        name = "爬壁鬼残片",
        description = "巷战击杀的低阶爬壁鬼残片，灰白色、仍在微微蠕动。可用于安全屋审讯，"
            .. "但低阶鬼物的残魂意识稀薄，信息价值很低。",
        icon = "fragment",
        max_stack = 2,
        category = "material",
        usable = false,
        droppable = true,
    },
    old_stethoscope = {
        name = "陈旧的听诊器",
        description = "第三幕巷战中，社区老医生亡魂被超度后留下的听诊器。",
        icon = "card",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    broken_stethoscope = {
        name = "碎裂的听诊器",
        description = "第三幕巷战中，社区老医生亡魂被灭杀后留下的碎裂听诊器。",
        icon = "card",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    -- 第四幕（图书馆与知情人）关键物品
    borrow_record_paper = {
        name = "灵灵借阅记录（纸质）",
        description = "张风霆从组织查到的灵灵借阅记录打印件：三年前11月3日至11月20日，"
            .. "借阅《行疆旅社内部符法图鉴》《解封术案例汇编》《涉川地区民间神祀考》，"
            .. "批准人：张风霆。",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    -- ------------------------------------------------------------------
    -- 读表数据（行疆1_第一二幕_线索读表数据）增量物品：把原本仅作线索/旁白
    -- 呈现的「载体物」物品化进背包（台词仍以原始文案为准，物品只补数据）。
    -- 第一幕·邮箱两封信（信一=擢升信，信二=匿名纸条；信二同时产出线索周家父女）。
    mailbox_envelopes = {
        name = "邮箱里的信封",
        description = "从一楼306邮箱中取出的两个黄色信封，分别装着行疆旅社的擢升信和提醒赵叶帮助周家父女的匿名纸条。信件已取出，信封一并留存。",
        icon = "note",
        image = "image/MailboxItems/3.png",
        max_stack = 1, category = "key", usable = false, droppable = false,
    },
    xingjiang_promotion_letter = {
        image = "image/MailboxItems/4.png",
        name = "行疆旅社擢升信",
        description = "盖有行疆旅社公章（展翅鸿雁剪影）的正式信函。确认赵叶举报黄静淑"
            .. "滥用解封术一事属实，并擢升赵叶为第三队队长。出租屋 306 邮箱中信一。",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
    },
    anonymous_note_zhou = {
        image = "image/MailboxItems/5.png",
        name = "匿名纸条（周家父女）",
        description = "没有公章的对折纸条，纸质粗糙像是从笔记本上撕下来的，字迹潦草墨迹洇开："
            .. "「遇周家父女，务必相助，小心…」后面模糊不清。出租屋 306 邮箱中信二。",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
        story_flags = { "clue_zhou_family" },
    },
    -- 第二幕·自行车棚电动车储物箱（同时产出线索 zhou_workorder；与名片严格区分）。
    zhou_dawei_workorder = {
        name = "周大伟的工单",
        description = "四年前的折叠工单，施工地点一栏写着「市一中教学楼加固工程」。"
            .. "周大伟对这所学校的建筑结构了如指掌——包括旧仓库车棚的房梁夹层。",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
        story_flags = { "clue_zhou_workorder" },
    },
    -- 第二幕·操场一角藤蔓下小铁盒里的字条（老孙转交遗物所留）。
    -- 🔴 与 old_sun_card（老孙的名片）是两个不同物品，绝不可合并：
    --   old_sun_note = 铁盒字条「愿安：你爸爸让我把这个放在这儿……——传达室孙」
    --   old_sun_card = 传达室支线对话后获得的名片「如果找到大伟，告诉我一声」
    old_sun_note = {
        name = "老孙的字条",
        description = "操场一角藤蔓下小铁盒里的折叠字条，字迹工整：「愿安：你爸爸让我把这个"
            .. "放在这儿。他说如果你遇到奇怪的事，就打开盒子。里面有你妈妈留下的东西。"
            .. "——传达室孙」。盒子是空的，只有这张字条。",
        icon = "note",
        max_stack = 1,
        category = "key",
        usable = false,
        droppable = false,
        story_flags = { "clue_sun_note" },
    },
    -- 第二幕·车棚战斗结束后获得的残留物（安全屋审讯其他残片时的辅助道具）。
    enslaved_obsession = {
        name = "一缕被奴役的执念",
        description = "战斗结束后从折叠鬼身上剥离的残留物——「定魂」禁术的核心执念，焦黑、"
            .. "仍在微微蠕动。可在安全屋审讯其他残片时作为辅助道具使用。",
        icon = "fragment",
        max_stack = 1,
        category = "material",
        usable = false,
        droppable = true,
    },
}

-- ---------------------------------------------------------------------------
-- 读表数据增量：SHOP 预留 / 固有物品（数据引用，不注册进背包、不接线）
--   读表第五节列出的消耗品与固有物品。便利店/贩卖机购买交互本轮不实现
--   （[接口：SHOP，未实现]），故仅在此登记数据引用，不进 M.items（不会被
--   FormalStoryCommands 注册进背包模型，也不由 give_item 发放）。
--   🔴 决策4：便利店与贩卖机继续只保留 SHOP 数据和接口——不做购买 UI、限购逻辑、
--   货币系统或任何数值改变。effect/source 字段仅为策划数据引用，运行时无消费方。
--   空白黄符遵守既定规则：黄符不入背包、不扣 SP，只写剧情 flag。
-- ---------------------------------------------------------------------------
M.shop_reserved = {
    mineral_water = {
        name = "矿泉水",
        description = "普通的水。在安全屋可以烧开泡朱砂茶，无直接恢复效果。",
        source = "自行车棚自动贩卖机购买",
        effect = "none",
    },
    canned_coffee = {
        name = "罐装咖啡",
        description = "微苦的咖啡，提神醒脑。使用后 5 分钟内阴阳眼灵力（SP）消耗降低 50%。",
        source = "自行车棚自动贩卖机购买（3 小时内限购 3 罐）",
        effect = "yinyang_sp_cost_-50%/5min",
    },
    mint_candy = {
        name = "薄荷糖",
        description = "一颗普通的薄荷糖。使用后可以立刻回复 20 点精神力（SP）。",
        source = "自行车棚自动贩卖机购买（40 分钟内限购 3 颗）",
        effect = "sp+20",
    },
    -- 固有物品（出租屋内固有，调查物 room_notebook 已覆盖；不进背包）
    zhao_ye_notebook = {
        name = "赵叶的笔记本",
        description = "赵叶记录退队后日常的笔记本，最近几页几乎全是空白，最后一页有一行被"
            .. "划掉的字：「行疆旅社……黄静淑……解封术……」。出租屋内固有物品。",
        inherent = true,
        investigate_item = "room_notebook",
    },
    -- 黄符（遵守规则：不入背包、不扣 SP，只写 flag）
    blank_yellow_talisman = {
        name = "空白黄符",
        description = "赵叶给周愿安的新符，折成三角形，和旧护身符放在一起。",
        not_inventory = true,
        flag_on_given = "ch02_blank_talisman_given",
    },
}

-- ---------------------------------------------------------------------------
-- 读表数据增量：战斗 / 溯魂 / 推理接口数据引用（BATTLE/REASONING 占位）
--   第一、二章所有战斗、溯魂、推理内容只创建接口节点与数据引用，不写正式
--   战斗台词/技能数值/敌人行为/胜负结算。运行时仍走现有 battle_stub 占位；
--   正式战斗系统接入后读取本表（battle_id/reasoning_id/entry_state/win_next/
--   lose_next/checkpoint_id + 观察线索 + 溯魂线索 + 推理连线 + 结算选择）。
--   🔴 决策2：settle_choice 的超度 SP+15 / 灭杀 SP+25 只保留在本表，当前不接线、
--   不发放任何 SP；正式战斗实现时再由战斗结算读取本字段统一发放。
--   🔴 决策3：observation_clues / soul_trace_clues 已登记进 M.clues（source=battle,
--   locked=true），当前线索 UI 不显示；战斗实现后按 trigger 顺序解锁（置 locked=false）。
-- ---------------------------------------------------------------------------
-- 旧读表结构仅保留作迁移对照；运行时正式数据在 Data/BattleData.lua。
local legacyBattleData = {
    -- 第二幕·旧仓库车棚：爬壁鬼群 + 折叠鬼（怨气护盾）
    ch02_wall_climber = {
        battle_id = "ch02_wall_climber",
        reasoning_id = "ch02_reasoning_shield",
        entry_state = "BATTLE",            -- 现有占位状态（battle_stub）
        win_next = "ch02_wh_battle_win",   -- 胜利出口（现有结算节点）
        lose_next = "ch02_wh_battle_lose", -- 失败出口（auto_reload 回检查点）
        checkpoint_id = "auto",            -- 战斗前 checkpoint（auto 槽）
        enemy = "爬壁鬼群 + 折叠鬼（怨气护盾·锁血）",
        shield_rule = "怨气护盾破除前所有伤害强制为 0；推理连线 4 次成功（每次 +25%）破盾",
        -- 读表三：观察线索（战斗中即时获得，无需操作）
        observation_clues = {
            { id = "obs_broken_nails",      title = "断裂的指甲",   trigger = "战斗第一回合自动" },
            { id = "obs_always_climbing",   title = "总是向上爬",   trigger = "观察到移动模式后自动" },
            { id = "obs_not_aiming_vitals", title = "不瞄准要害",   trigger = "被爬壁鬼攻击后自动" },
            { id = "obs_muttering_child",   title = "念叨「孩子」", trigger = "封灵符近距离攻击后自动" },
        },
        -- 读表四：溯魂线索（战斗中使用溯魂技能逐次获得）
        soul_trace_clues = {
            { id = "trace_smoking_building",  title = "冒烟的旧楼",     order = 1 },
            { id = "trace_climbing_woman",    title = "攀爬的女人",     order = 2 },
            { id = "trace_heart_rending_cry", title = "撕心裂肺的喊声", order = 3 },
            { id = "trace_the_fall",          title = "坠落",           order = 4 },
        },
        -- 推理连线（REASONING 占位；线索池 + 正确连线，原文/读表）
        reasoning_pool = {
            "anchor",                -- 魇祟锚点石刻（蛇咬尾·五节点）
            "spine_root_pattern",    -- 脊椎树根纹路（定魂年限痕迹）
            "zhou_workorder",        -- 周大伟工单（教学楼加固工程）
            "golden_cig",            -- 三道金线烟头（宝聚永遗留）
            "gray_footprints",       -- 灰白脚印（戴帽男子今日行踪）
        },
        reasoning_links = {
            { a = "anchor",             b = "spine_root_pattern" },
            { a = "zhou_workorder",      b = "golden_cig" },
            { a = "gray_footprints",      b = "golden_cig" },
            { a = "spine_root_pattern",   b = "anchor" }, -- 第四次·核心矛盾
        },
        -- 读表六：破盾后结算选择（超度/灭杀；占位，数值待统一为 SP）
        -- 🔴 决策2：sp_reward 仅数据引用，当前不接线不发放；正式战斗结算时消费。
        settle_choice = {
            chaodu = { label = "超度", sp_reward = 15, story_closed = true },
            miesha = { label = "灭杀", sp_reward = 25, story_closed = false },
        },
    },
}

-- 对外战斗接口始终返回策划最新数值，不再暴露上面的旧占位定义。
M.battle_data = require("Data/BattleData").battles
M.legacy_battle_data = legacyBattleData

-- 调查物品（数据驱动；与测试「旧档案盒」并存互不影响）：
--   id = 稳定机器 ID；scene = 所在场景；label = 场景内标签；
--   first_node = 首次调查剧情节点；repeat_node = 可选的重复调查节点。
--   原始文案无重复内容时省略 repeat_node，再次点击安全无操作。
--   interaction_mode（可选，缺省 "normal"；《阴阳眼对象与中轴滑动交互规格》）：
--     normal        普通状态可见可调查
--     yinyang_only  阴阳眼专属：普通状态完全不显示、不进入交互候选
--                   （血字 / 蛇形虚影 / 灰白脚印）
--     yinyang_reveal 物理物件普通状态以「环境细节」暗色占位存在（不可调查、
--                   不进候选）；阴阳眼下显出意义并可调查
--                   （烧焦信残片 / 锚点供奉台 / 阴液水管 / 蛇形涂鸦 / 单杠雾气）
--     story_reveal  剧情事件驱动（楼道执念残片），不参加普通候选刷新
--   坐标/半径/优先级不在本表：场景几何全部配置在 Data/SceneData.lua（graybox）。
M.investigate_items = {
    room_sofa     = { scene = "ch01_rental_room", label = "沙发",   first_node = "ch01_room_sofa_first",     repeat_node = "ch01_room_sofa_repeat" },
    room_notebook = { scene = "ch01_rental_room", label = "笔记本", first_node = "ch01_room_notebook_first", repeat_node = "ch01_room_notebook_repeat" },
    room_candle   = { scene = "ch01_rental_room", label = "蜡烛",   first_node = "ch01_room_candle_first",   repeat_node = "ch01_room_candle_repeat" },
    corr_door     = { scene = "ch01_apartment_corridor",    label = "邻居的门", first_node = "ch01_corr_door_first", repeat_node = "ch01_corr_door_repeat" },
    corr_ad       = { scene = "ch01_apartment_corridor",    label = "传单",     first_node = "ch01_corr_ad_first",   repeat_node = "ch01_corr_ad_repeat" },
    -- 原始文案无重复调查内容；空间适配层补一条状态反馈，避免留下无响应热点。
    corr_mailbox  = { scene = "ch01_mailbox_landing",      label = "邮箱",         first_node = "ch01_corr_mailbox_first", repeat_node = "ch01_corr_mailbox_repeat" },
    shed_bike     = { scene = "ch01_abandoned_carport",   label = "自行车",     first_node = "ch01_shed_bike_first",   repeat_node = "ch01_shed_bike_repeat" },
    shed_tools    = { scene = "ch01_abandoned_carport",   label = "修理工具架", first_node = "ch01_shed_tools_first",  repeat_node = "ch01_shed_tools_repeat" },
    shed_box      = { scene = "ch01_abandoned_carport",   label = "发霉纸箱",   first_node = "ch01_shed_box_first",    repeat_node = "ch01_shed_box_repeat" },
    shed_ladder   = { scene = "ch01_abandoned_carport",   label = "断梯",       first_node = "ch01_shed_ladder_first", repeat_node = "ch01_shed_ladder_repeat" },
    shed_cig      = { scene = "ch01_abandoned_carport",   label = "地上烟头",   first_node = "ch01_shed_cig_first",    repeat_node = "ch01_shed_cig_repeat" },
    shed_blood    = { scene = "ch01_abandoned_carport",   label = "墙面血字",   first_node = "ch01_shed_blood_first",  repeat_node = "ch01_shed_blood_repeat", interaction_mode = "yinyang_only" },
    shed_shadow   = { scene = "ch01_abandoned_carport",   label = "蛇形虚影",   first_node = "ch01_shed_shadow_first", repeat_node = "ch01_shed_shadow_repeat", interaction_mode = "yinyang_only" },
    shed_scrap    = { scene = "ch01_carport_loft", label = "烧焦纸角", first_node = "ch01_shed_scrap_first", repeat_node = "ch01_shed_scrap_repeat", interaction_mode = "yinyang_reveal" },
    loft_left = { scene = "ch01_carport_loft", label = "左边铁盒", first_node = "ch01_ladder_p3", repeat_node = "ch01_loft_box_repeat" },
    loft_middle = { scene = "ch01_carport_loft", label = "中间铁盒", first_node = "ch01_ladder_p1", repeat_node = "ch01_ladder_p1" },
    loft_right = { scene = "ch01_carport_loft", label = "右边铁盒", first_node = "ch01_ladder_p2", repeat_node = "ch01_ladder_p2" },
    -- 第二幕·市一中校园（ch02_school_campus）：自由探索调查物
    -- 阴阳眼专属（规格《阴阳眼对象与中轴滑动交互规格》第二章）：
    --   sch_broom=锚点供奉台(yinyang_reveal：扫帚物理存在，阴阳眼读出锚点意义)
    --   sch_pipe=阴液/水管(yinyang_reveal：水管本体可见，阴阳眼确认阴液)
    --   sch_graffiti=蛇形涂鸦(yinyang_reveal：普通墙面，阴阳眼成蛇形标记)
    --   sch_footprint=灰白脚印(yinyang_only：普通状态完全不进候选)
    sch_notice    = { scene = "ch02_school_campus",   label = "旧通知栏",     first_node = "ch02_sch_notice_first",    repeat_node = "ch02_sch_notice_repeat" },
    sch_broom     = { scene = "ch02_school_campus",   label = "报废扫帚",     first_node = "ch02_sch_broom_first",     repeat_node = "ch02_sch_broom_repeat", interaction_mode = "yinyang_reveal" },
    sch_pipe      = { scene = "ch02_school_campus",   label = "滴水水管",     first_node = "ch02_sch_pipe_first",      repeat_node = "ch02_sch_pipe_repeat", interaction_mode = "yinyang_reveal" },
    sch_desks     = { scene = "ch02_school_campus",   label = "废旧课桌椅",   first_node = "ch02_sch_desks_first",     repeat_node = "ch02_sch_desks_repeat" },
    sch_graffiti  = { scene = "ch02_school_campus",   label = "外墙涂鸦",     first_node = "ch02_sch_graffiti_first",  repeat_node = "ch02_sch_graffiti_repeat", interaction_mode = "yinyang_reveal" },
    sch_bike      = { scene = "ch02_school_campus",   label = "雨披电动车",   first_node = "ch02_sch_bike_first",      repeat_node = "ch02_sch_bike_repeat" },
    sch_vending   = { scene = "ch02_school_campus",   label = "自动贩卖机",   first_node = "ch02_sch_vending_first",   repeat_node = "ch02_sch_vending_repeat" },
    sch_footprint = { scene = "ch02_school_campus",   label = "车棚地面痕迹", first_node = "ch02_sch_footprint_first", repeat_node = "ch02_sch_footprint_repeat", interaction_mode = "yinyang_only" },
    sch_gate      = { scene = "ch02_school_campus",   label = "上锁铁门",     first_node = "ch02_sch_gate_first",      repeat_node = "ch02_sch_gate_repeat" },
    sch_vine      = { scene = "ch02_school_campus",   label = "藤蔓下地面",   first_node = "ch02_sch_vine_first",      repeat_node = "ch02_sch_vine_repeat" },
    -- 第二幕·旧仓库内部（ch02_old_warehouse）：可选小型探索区
    -- wh_bar=单杠灰白雾气(yinyang_reveal：单杠物理存在，阴阳眼显雾气残留)
    wh_bar        = { scene = "ch02_old_warehouse",   label = "生锈单杠部件", first_node = "ch02_wh_bar_first",        repeat_node = "ch02_wh_bar_repeat", interaction_mode = "yinyang_reveal" },
    wh_corner     = { scene = "ch02_old_warehouse",   label = "墙角烟头",     first_node = "ch02_wh_corner_first",     repeat_node = "ch02_wh_corner_repeat" },
    -- 第四幕·市图书馆旧报刊阅览室（ch04_library_archive_room）：自由探索（线索 A-E）
    lib_register  = { scene = "ch04_library_archive_room", label = "借阅登记册",   first_node = "ch04_lib_register_first",  repeat_node = "ch04_lib_register_repeat" },
    lib_newspaper = { scene = "ch04_library_archive_room", label = "旧报纸合订本", first_node = "ch04_lib_newspaper_first", repeat_node = "ch04_lib_newspaper_repeat" },
    lib_archive   = { scene = "ch04_library_archive_room", label = "失踪人口档案", first_node = "ch04_lib_archive_first",   repeat_node = "ch04_lib_archive_repeat" },
    lib_locker    = { scene = "ch04_library_archive_room", label = "储物柜",       first_node = "ch04_lib_locker_first",    repeat_node = "ch04_lib_locker_repeat" },
    lib_seat      = { scene = "ch04_library_archive_room", label = "灵灵的座位",   first_node = "ch04_lib_seat_first",      repeat_node = "ch04_lib_seat_repeat" },
}

-- ---------------------------------------------------------------------------
-- 交互模式 → 阴阳眼显隐类型映射（YinYangSystem.VIS_*）
--   normal / story_reveal → NORMAL（始终可见；story_reveal 由剧情节点驱动，
--     不作为地图物体重复拾取，探索层不为它建候选）
--   yinyang_only          → YINYANG_ONLY（普通隐藏，开启才可见可调查）
--   yinyang_reveal        → BOTH_DIFFERENT（物理本体两种状态都在；普通=环境
--     细节暗色不可调查，阴阳眼=显出意义可调查。可调查门控在探索层按
--     interaction_mode 判定，不完全等同「可见」）
-- 探索层（GameSceneView/ExplorationState）注册阴阳眼对象时调用本函数，
-- 不在系统层写死任何具体剧情对象 ID。
local YY_VIS_BY_MODE = {
    normal        = "NORMAL",
    story_reveal  = "NORMAL",
    yinyang_only  = "YINYANG_ONLY",
    yinyang_reveal = "BOTH_DIFFERENT",
}

--- 调查物 interaction_mode → 阴阳眼显隐类型字符串（缺省 normal）
---@param itemId string
---@return string YinYangSystem.VIS_* 之一
function M.ResolveYinYangVis(itemId)
    local def = M.investigate_items[itemId]
    local mode = def and def.interaction_mode or "normal"
    return YY_VIS_BY_MODE[mode] or "NORMAL"
end

--- 调查物 interaction_mode 原值（缺省 "normal"）
---@param itemId string
---@return string
function M.GetInteractionMode(itemId)
    local def = M.investigate_items[itemId]
    return def and def.interaction_mode or "normal"
end

--- interaction_mode 是否为「阴阳眼才可调查」（yinyang_only / yinyang_reveal）。
--- 普通状态这些物品不进入交互候选（yinyang_reveal 物理本体可见但不可调查）。
---@param itemId string
---@return boolean
function M.RequiresYinYangToInvestigate(itemId)
    local mode = M.GetInteractionMode(itemId)
    return mode == "yinyang_only" or mode == "yinyang_reveal"
end

return M
