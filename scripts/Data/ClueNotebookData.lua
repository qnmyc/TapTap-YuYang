-- ============================================================================
-- ClueNotebookData：第一至四幕线索簿的唯一展示顺序与推理题配置。
-- entries 必须按剧情发生顺序书写；禁止 pairs() 后排序。
-- 普通线索在左页，kind="soul" 的溯魂记忆在右页。
-- 未获得条目仍占据剧情位置，但 UI 只显示锁定占位，不泄露内容。
-- ============================================================================

local M = {}

M.chapters = {
    { id = "all", label = "全部" },
    { id = 1, label = "第一幕" },
    { id = 2, label = "第二幕" },
    { id = 3, label = "第三幕" },
    { id = 4, label = "第四幕" },
}

M.entries = {
    -- 第一幕：出租屋 → 楼道邮箱 → 车棚 → 次日收束
    { id="notebook_words", chapter=1, kind="clue", source="出租屋·笔记本", summary="最后一页被反复划破的字仍能辨出“行疆旅社、黄静淑、解封术”。", unlockTarget="room_notebook" },
    { id="promotion_letter", chapter=1, kind="clue", source="楼道·邮箱信件", summary="行疆旅社寄来的擢升信，说明赵叶被临时提升并被要求继续介入异常事件。" },
    { id="zhou_family", chapter=1, kind="clue", source="楼道·匿名纸条", summary="匿名纸条把周大伟与女儿周愿安联系起来，提示父女关系是当前事件的主线。" },
    { id="burnt_letter", chapter=1, kind="clue", source="自行车棚·烧焦残片", summary="烧焦纸角上只剩一个清晰的“死”字，阴气与周大伟的执念相连。" },
    { id="zhou_death", chapter=1, kind="clue", source="周大伟残魂", summary="周大伟并非普通病亡；他的死与宝聚永、周愿安及被掩盖的异常力量有关。" },
    { id="golden_snake_payer", chapter=1, kind="clue", source="小区花坛·偷听", summary="有人替周大伟继续给周愿安生活费；来人外表凶悍，身上纹着金蛇。" },
    { id="zhang_contract", chapter=1, kind="clue", source="张风霆·外聘合同", summary="张风霆带来旅社外聘合同，并把市一中异常事件与周愿安的调查合并。" },

    -- 第二幕：赴校 → 校园自由探索 → 车棚战斗 → 战后支线
    { id="baojuyong_zhou", chapter=2, kind="clue", source="赴校途中·案情说明", summary="宝聚永长期关注周愿安，并以生活费维持一种可疑的保护与监视关系。" },
    { id="zhou_school", chapter=2, kind="clue", source="教学楼后·旧通知栏", summary="周大伟四年前参加过市一中教学楼加固工程，熟悉学校及旧仓库的结构。" },
    { id="anchor", chapter=2, kind="clue", source="教学楼后·供奉台", summary="魇祟石刻是宝聚永布下的锚点，会吸引游魂、转化并驱策鬼物。" },
    { id="yin_liquid", chapter=2, kind="clue", source="教学楼后·排水管", summary="排水管上的并非普通水渍，而是阴气凝成的液体，表明锚点正在持续聚阴。" },
    { id="anchor_positions", chapter=2, kind="clue", source="旧仓库外墙·阴阳眼", summary="蛇形涂鸦指出校园内不止一个锚点，五个节点对应五处布置。" },
    { id="zhou_workorder", chapter=2, kind="clue", source="自行车棚·电动车", summary="四年前的折叠工单写着“市一中教学楼加固工程”，属于周大伟。" },
    { id="gray_footprints", chapter=2, kind="clue", source="自行车棚·阴阳眼", summary="一串灰白脚印通向旧仓库，说明近期有人以异常手段来过这里。" },
    { id="locked_gate", chapter=2, kind="clue", source="操场一角·铁门", summary="上锁铁门封住了校园更深处的通道，锁和门后的痕迹都不像普通校方设施。" },
    { id="sun_note", chapter=2, kind="clue", source="传达室附近·铁盒", summary="旧字条提到传达室的老孙，他可能知道周大伟离校前后的细节。" },
    { id="golden_cig", chapter=2, kind="clue", source="旧仓库·墙角", summary="带三道金线的烟头残留在仓库内，和宝聚永执行者的活动相吻合。" },
    { id="spine_root_pattern", chapter=2, kind="clue", source="车棚战斗·折叠鬼", summary="鬼物脊背呈树根般的定魂纹路，显示它被禁术固定、驱策了很长时间。" },
    { id="obs_broken_nails", chapter=2, kind="clue", source="车棚战斗·观察", summary="指甲全部断裂，指尖有干涸血迹，像长期在粗糙墙面反复摩擦。" },
    { id="obs_always_climbing", chapter=2, kind="clue", source="车棚战斗·观察", summary="它总沿墙向上，滑落后重新开始；这不是追击，而是在重复固定动作。" },
    { id="obs_not_aiming_vitals", chapter=2, kind="clue", source="车棚战斗·观察", summary="攻击从不瞄准要害，只把人推开，像是在驱赶挡路者。" },
    { id="obs_muttering_child", chapter=2, kind="clue", source="车棚战斗·观察", summary="近距离能听见它不断轻声念叨“孩子”，像在自言自语。" },
    { id="trace_smoking_building", chapter=2, kind="soul", source="车棚战斗·第一次溯魂", summary="一栋旧居民楼冒着浓烟，四楼窜出火光，消防车还没有到。" },
    { id="trace_climbing_woman", chapter=2, kind="soul", source="车棚战斗·第二次溯魂", summary="女人沿外墙向上攀爬，指甲磨断、鲜血留在墙上，却仍没有停下。" },
    { id="trace_heart_rending_cry", chapter=2, kind="soul", source="车棚战斗·第三次溯魂", summary="女人撕心裂肺地喊着：她的孩子还困在上面。" },
    { id="trace_the_fall", chapter=2, kind="soul", source="车棚战斗·第四次溯魂", summary="女人从四楼坠落，最后仍伸手够向窗口，低语要去救自己的孩子。" },
    { id="yuanan_talisman", chapter=2, kind="clue", source="车棚战后·周愿安", summary="周愿安的护身符与异常标记相互影响，说明她早已被宝聚永纳入计划。" },
    { id="zhou_last_whereabouts", chapter=2, kind="clue", source="传达室支线·老孙", summary="老孙补充了周大伟失踪前最后一次出现的时间、地点和异常举动。" },

    -- 第三幕：安全屋审讯 → 试探 → 巷战交付 → U盘 → 大雁山任务
    { id="bjo_dinghun", chapter=3, kind="clue", source="安全屋·残片审讯", summary="爬壁鬼是被宝聚永禁术“定魂”固定的傀儡，死后执念被强行利用。" },
    { id="bjo_test_mark", chapter=3, kind="clue", source="安全屋·残片审讯", summary="宝聚永借鬼物测试周愿安的阴阳眼强弱，并在她身上留下了标记。" },
    { id="bjo_remote", chapter=3, kind="clue", source="安全屋·残片审讯", summary="戴帽男子通过远程符阵驱策鬼物，说明现场之外还有持续控制者。" },
    { id="yuanan_surveillance", chapter=3, kind="clue", source="安全屋·试探", summary="周愿安早就知道生活费也是监视，她隐瞒事实是因为一直在等待反查机会。" },
    { id="hat_recruit", chapter=3, kind="clue", source="小区巷口·戴帽男子", summary="宝聚永执行者掌握赵叶与解封术的关系，并代表组织试图拉拢赵叶。" },
    { id="yuanan_confess", chapter=3, kind="clue", source="安全屋·周愿安坦白", summary="周愿安承认王灵灵是她的母亲，也知道赵叶与母亲之死存在联系。" },
    { id="lib_borrow", chapter=3, kind="clue", source="监视U盘·文件一", summary="王灵灵三年前频繁借阅符法、解封术与民间神祀资料，批准人是张风霆。" },
    { id="dayan_ticket", chapter=3, kind="clue", source="监视U盘·文件二", summary="大雁山门票背面写着“山涧左转第三块石头下面”，留下明确地点提示。" },
    { id="last_trace", chapter=3, kind="clue", source="监视U盘·文件三", summary="王灵灵在十二月二十五日进入大雁山后山，此后再没有公开行踪。" },
    { id="fuwen_analysis", chapter=3, kind="clue", source="监视U盘·文件四", summary="灵灵的分析写明符纹“不是师父的画法，是叶儿的”，直接指向赵叶。" },
    { id="dayan_quest", chapter=3, kind="clue", source="深夜·线索整理", summary="现有信息共同指向大雁山：下一步要寻找王灵灵留下的线索。" },

    -- 第四幕：图书馆 A-E → 小花园 → 归途知情人 → 战后结算
    { id="ch04_clue_a", chapter=4, kind="clue", source="图书馆·借阅登记册", summary="灵灵在三年前十一月借阅多本限制书籍，记录上的批准人是张风霆。" },
    { id="ch04_clue_b", chapter=4, kind="clue", source="图书馆·旧报纸", summary="大雁山在十二月二十六日发现一具身份不明的男性尸体。" },
    { id="ch04_clue_c", chapter=4, kind="clue", source="图书馆·失踪档案", summary="私家侦探李建国十二月二十日失踪，最后出现地点正是市图书馆。" },
    { id="ch04_clue_d", chapter=4, kind="clue", source="图书馆·寄存柜", summary="李建国事务所的空文件袋内壁留有金蛇纹章划痕，说明宝聚永接触过证据。" },
    { id="ch04_clue_e", chapter=4, kind="clue", source="图书馆·灵灵座位", summary="桌面符纹保留“起手偏左、收笔带钩”的特征，再次表明画法不是黄静淑。" },
    { id="lingling_doubt", chapter=4, kind="clue", source="小花园·旧事复盘", summary="灵灵生前已怀疑解封术的施术者并非黄静淑，并为此继续独自调查。" },
    { id="zhang_confess", chapter=4, kind="clue", source="小花园·张风霆", summary="张风霆坦白自己曾被派去大雁山劝阻灵灵，争执离开后灵灵遇害。" },
    { id="informed_identity", chapter=4, kind="clue", source="归途小巷·阴阳眼", summary="来袭亡魂是失踪的私家侦探李建国，胸口刻着宝聚永的金蛇印。" },
    { id="li_truth", chapter=4, kind="clue", source="知情人战·推理结论", summary="灵灵雇佣李建国调查宝聚永；他查到大雁山据点后被灭口并被驱策成守卫。" },
    { id="informed_memory", chapter=4, kind="soul", source="知情人战·破盾后溯魂", summary="李建国正汇报大雁山线索时遭人闯入；桌上散着后山瀑布和石门的照片。" },
    { id="informed_dying", chapter=4, kind="clue", source="知情人战·超度路线", summary="李建国临终提到笔记本和大雁山第三块石头；这是补充确认，不阻断另一条路线。" },
    { id="dayan_stronghold", chapter=4, kind="clue", source="安全屋·最终整理", summary="众人确认大雁山既藏着灵灵的遗留物，也很可能存在宝聚永据点。" },
}

for index, entry in ipairs(M.entries) do
    entry.storyOrder = index
end


M.byId = {}
for _, entry in ipairs(M.entries) do
    M.byId[entry.id] = entry
end

-- 正确组合来自读表；members 支持二至四条线索，保留第四幕最终归纳原意。
M.cases = {
    {
        id = "ch02_reasoning_shield", chapter = 2,
        title = "爬壁鬼 · 怨气护盾", subtitle = "从锚点、驱策痕迹与生前执念中还原真相",
        required = { "anchor", "spine_root_pattern", "zhou_workorder", "golden_cig", "gray_footprints" },
        pool = { "anchor", "spine_root_pattern", "zhou_workorder", "golden_cig", "gray_footprints" },
        steps = {
            { members={"anchor","spine_root_pattern"}, result="锚点的五节点与定魂纹路互相印证：鬼物被长期固定在锚点网络中。" },
            { members={"zhou_workorder","golden_cig"}, result="周大伟熟悉校舍，而带金线烟头的人后来进入了同一隐蔽区域。" },
            { members={"gray_footprints","golden_cig"}, result="灰白脚印与烟头把近期到访者锁定到宝聚永执行者。" },
            { members={"anchor","spine_root_pattern"}, result="核心矛盾被确认：它的攻击并非本意，而是锚点与定魂禁术共同驱策。" },
        },
        conclusion = "未知带来恐惧，真相削弱怨气。护盾的根源是被利用的执念，而非鬼物主动杀人。",
    },
    {
        id = "ch04_reasoning_informant", chapter = 4,
        title = "知情人 · 李建国旧案", subtitle = "关联图书馆、大雁山与宝聚永留下的四组证据",
        required = { "ch04_clue_a", "ch04_clue_b", "ch04_clue_c", "ch04_clue_d" },
        pool = { "ch04_clue_a", "ch04_clue_b", "ch04_clue_c", "ch04_clue_d", "ch04_clue_e" },
        steps = {
            { members={"ch04_clue_c","ch04_clue_d"}, result="李建国调查期间接触了宝聚永，他的文件袋曾被带金蛇标记的人搜查。" },
            { members={"ch04_clue_c","ch04_clue_b"}, result="失踪和尸体发现时间相接，李建国极可能死在大雁山。" },
            { members={"ch04_clue_a","ch04_clue_c"}, result="灵灵查阅资料后，私家侦探在同一地点失踪：她很可能委托李建国继续调查。" },
            { members={"ch04_clue_a","ch04_clue_b","ch04_clue_c","ch04_clue_d"}, result="证据闭合：李建国查到宝聚永的大雁山据点，被灭口后又被禁术驱策成守卫。" },
        },
        conclusion = "李建国攻击众人并非本意。破除未知后，怨气护盾失去支点，才能继续交涉或战斗。",
    },
}

M.caseById = {}
for _, caseDef in ipairs(M.cases) do M.caseById[caseDef.id] = caseDef end

return M
