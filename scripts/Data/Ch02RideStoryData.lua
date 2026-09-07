-- ============================================================================
-- !!! 自动生成文件（Tools/StoryTxtConverter），禁止人工直接修改 !!!
-- 内容修改请回到规范化剧情 TXT（story/ 目录）后重新运行转换工具。
-- 来源: docs/story_原始文案_UTF8.txt
-- 章节: ch02
-- 生成时间: 2026-09-06 10:55:51
-- ============================================================================

local M = {}

M.chapter = "ch02"
M.source_file = "docs/story_原始文案_UTF8.txt"
M.ENTRY_NODE = "ch02_ride_enter"

M.nodes = {}

M.nodes["ch02_ride_enter"] = {
    cmds = {
            {
                text = "张风霆的黑色小轿车停在小区门口，发动机还没熄，低沉地震动着。赵叶拉开副驾坐进去，安全带刚系上，车载广播就响了。",
                type = "narration",
            },
            {
                node = "ch02_ride_radio",
                type = "goto",
            },
        },
    id = "ch02_ride_enter",
}

M.nodes["ch02_ride_radio"] = {
    cmds = {
            {
                text = "「涉川市大雁山5A级景区——云海观澜处，仙踪问道源。千年古刹钟声远，万亩杜鹃映日红。缆车穿云过，栈道绕峰行。春赏花海秋观叶，夏避酷暑冬品雪。大雁归来不看山，人间仙境在此间。景区热线：400——」",
                type = "narration",
            },
            {
                node = "ch02_ride_ad_zy",
                type = "goto",
            },
        },
    id = "ch02_ride_radio",
}

M.nodes["ch02_ride_ad_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "这个广告词，这么多年了还是这么土。",
                type = "say",
            },
            {
                node = "ch02_ride_ad_zft",
                type = "goto",
            },
        },
    id = "ch02_ride_ad_zy",
}

M.nodes["ch02_ride_ad_zft"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "这我常听的广播，你爱听不听。",
                type = "say",
            },
            {
                node = "ch02_ride_ad_zy2",
                type = "goto",
            },
        },
    id = "ch02_ride_ad_zft",
}

M.nodes["ch02_ride_ad_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……不能换个台吗。",
                type = "say",
            },
            {
                node = "ch02_ride_channel",
                type = "goto",
            },
        },
    id = "ch02_ride_ad_zy2",
}

M.nodes["ch02_ride_channel"] = {
    cmds = {
            {
                text = "张风霆翻了个白眼，伸手在广播旋钮上拍了一把。频道跳了一下，换成了另一个电台——正在放保健品广告。他又拍了一下，这回是戏曲频道，一个女声正在咿咿呀呀地唱。他连拍了三四下，最后旋钮弹回来，又落回了原来的频道。大雁山的广告已经播完了，换成了一个男声在念天气预报。",
                type = "narration",
            },
            {
                node = "ch02_ride_channel_zft",
                type = "goto",
            },
        },
    id = "ch02_ride_channel",
}

M.nodes["ch02_ride_channel_zft"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "换了干啥？听个响就行。",
                type = "say",
            },
            {
                node = "ch02_ride_wiper",
                type = "goto",
            },
        },
    id = "ch02_ride_channel_zft",
}

M.nodes["ch02_ride_wiper"] = {
    cmds = {
            {
                text = "赵叶没再说话。车子驶出小区，拐上主路。雨点开始零零散散地砸在前挡风玻璃上，张风霆拨了一下雨刷器，橡胶条拖过玻璃，发出「吱——」的一声，像指甲盖划过黑板。",
                type = "narration",
            },
            {
                node = "ch02_ride_wiper_zy",
                type = "goto",
            },
        },
    id = "ch02_ride_wiper",
}

M.nodes["ch02_ride_wiper_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "你雨刷该换了。",
                type = "say",
            },
            {
                node = "ch02_ride_wiper_zft",
                type = "goto",
            },
        },
    id = "ch02_ride_wiper_zy",
}

M.nodes["ch02_ride_wiper_zft"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "你房租该还了。",
                type = "say",
            },
            {
                node = "ch02_ride_wiper_zy2",
                type = "goto",
            },
        },
    id = "ch02_ride_wiper_zft",
}

M.nodes["ch02_ride_wiper_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……",
                type = "say",
            },
            {
                node = "ch02_ride_dossier_lead",
                type = "goto",
            },
        },
    id = "ch02_ride_wiper_zy2",
}

M.nodes["ch02_ride_dossier_lead"] = {
    cmds = {
            {
                text = "车内安静两秒。张风霆咧嘴一笑，从后视镜里看了他一眼：「说正事。」他单手拉开副驾前方的储物格，抽出一个牛皮纸信封，单手递给赵叶。",
                type = "narration",
            },
            {
                node = "ch02_ride_dossier_read",
                type = "goto",
            },
        },
    id = "ch02_ride_dossier_lead",
}

M.nodes["ch02_ride_dossier_read"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "周愿安。十七岁。父亲周大伟，母亲王灵灵。周愿安遗传了王灵灵阴阳眼能力，目前能力高低未知。她在市一中，高三一班，年级第一，成绩好得离谱。住校，宿舍210，周末偶尔回七号楼306那套房子。",
                type = "say",
            },
            {
                node = "ch02_ride_dossier_doc",
                type = "goto",
            },
        },
    id = "ch02_ride_dossier_read",
}

M.nodes["ch02_ride_dossier_doc"] = {
    cmds = {
            {
                body = "姓名：周愿安。性别：女。年龄：十七岁。班级：高三（一）班。父亲：周大伟（涉川市第三建筑工程队）。母亲：王灵灵（已故）。备注：年级第一，住校，宿舍210。",
                docId = "yuanan_dossier",
                title = "周愿安的学生档案",
                type = "show_document",
            },
            {
                node = "ch02_ride_dossier_look",
                type = "goto",
            },
        },
    id = "ch02_ride_dossier_doc",
}

M.nodes["ch02_ride_dossier_look"] = {
    cmds = {
            {
                text = "赵叶拆信封的手指停了一下，然后继续拆。信封里是几张照片和一份打印出来的学生档案。档案右上角贴着一张一寸照片，照片里的女孩梳着双马尾，脸型偏瘦，颧骨的轮廓跟王灵灵几乎一模一样。眼睛很亮，但嘴角没有弧度，直直地看着镜头，像是被人临时叫住、还没来得及笑就按下了快门。赵叶盯着那张照片看了很久。",
                type = "narration",
            },
            {
                node = "ch02_ride_redlight",
                type = "goto",
            },
        },
    id = "ch02_ride_dossier_look",
}

M.nodes["ch02_ride_redlight"] = {
    cmds = {
            {
                text = "车子在红灯前停了下来。雨下得更大了，雨刷器的节奏从间歇摆成了连续。挡风玻璃上的水痕被反复抹开又聚拢，街景在雨幕中扭曲成模糊的色块，红绿灯的光晕洇开来，像在水中扩散的血。",
                type = "narration",
            },
            {
                node = "ch02_ride_pretend",
                type = "goto",
            },
        },
    id = "ch02_ride_redlight",
}

M.nodes["ch02_ride_pretend"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "她爸爸去世了。见到她，我们就假装是她妈妈的远房亲戚。",
                type = "say",
            },
            {
                node = "ch02_ride_pretend_zft",
                type = "goto",
            },
        },
    id = "ch02_ride_pretend",
}

M.nodes["ch02_ride_pretend_zft"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "嗯。",
                type = "say",
            },
            {
                node = "ch02_ride_payer",
                type = "goto",
            },
        },
    id = "ch02_ride_pretend_zft",
}

M.nodes["ch02_ride_payer"] = {
    cmds = {
            {
                text = "红灯变绿，车子重新启动。轮胎碾过积水，溅起两道水花。",
                type = "narration",
            },
            {
                node = "ch02_ride_payer_zy",
                type = "goto",
            },
        },
    id = "ch02_ride_payer",
}

M.nodes["ch02_ride_payer_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "有个人每个月给周愿安打生活费。",
                type = "say",
            },
            {
                node = "ch02_ride_payer_zft",
                type = "goto",
            },
        },
    id = "ch02_ride_payer_zy",
}

M.nodes["ch02_ride_payer_zft"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "你怎么知道。",
                type = "say",
            },
            {
                node = "ch02_ride_payer_zy2",
                type = "goto",
            },
        },
    id = "ch02_ride_payer_zft",
}

M.nodes["ch02_ride_payer_zy2"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "王大妈说的。她跟邻居闲聊，我听见了。",
                type = "say",
            },
            {
                node = "ch02_ride_payer_zft2",
                type = "goto",
            },
        },
    id = "ch02_ride_payer_zy2",
}

M.nodes["ch02_ride_payer_zft2"] = {
    cmds = {
            {
                text = "张风霆沉默了一会儿，手指在方向盘上轻轻敲了两下，然后忽然笑了。",
                type = "narration",
            },
            {
                node = "ch02_ride_payer_zft3",
                type = "goto",
            },
        },
    id = "ch02_ride_payer_zft2",
}

M.nodes["ch02_ride_payer_zft3"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "有意思啊。替人养闺女。活菩萨？",
                type = "say",
            },
            {
                node = "ch02_ride_baojuyong",
                type = "goto",
            },
        },
    id = "ch02_ride_payer_zft3",
}

M.nodes["ch02_ride_baojuyong"] = {
    cmds = {
            {
                text = "赵叶没有接话。他侧过头，看着车窗上不断滑落的雨水。雨珠顺着玻璃蜿蜒而下，把窗外的城市割裂成无数细碎的碎片。他的脸映在雨幕中，半明半暗。",
                type = "narration",
            },
            {
                node = "ch02_ride_baojuyong_zy",
                type = "goto",
            },
        },
    id = "ch02_ride_baojuyong",
}

M.nodes["ch02_ride_baojuyong_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "……反正，听着不像好人。",
                type = "say",
            },
            {
                node = "ch02_ride_baojuyong_think",
                type = "goto",
            },
        },
    id = "ch02_ride_baojuyong_zy",
}

M.nodes["ch02_ride_baojuyong_think"] = {
    cmds = {
            {
                text = "他说这句话的时候，语气很轻，像是在自言自语。宝聚永。那条缠绕在梯子上的蛇形虚影，忽然浮上他的脑海。他没说。张风霆也没有追问。",
                type = "narration",
            },
            {
                node = "ch02_ride_clue_update",
                type = "goto",
            },
        },
    id = "ch02_ride_baojuyong_think",
}

M.nodes["ch02_ride_clue_update"] = {
    cmds = {
            {
                action = "update",
                clue_id = "baojuyong_zhou",
                title = "宝聚永与周愿安",
                type = "give_clue",
            },
            {
                node = "ch02_ride_clue_update_toast",
                type = "goto",
            },
        },
    id = "ch02_ride_clue_update",
}

M.nodes["ch02_ride_clue_update_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "主线线索更新·宝聚永与周愿安：宝聚永成员在周大伟死后持续给周愿安打生活费，动机不明。",
                type = "system_message",
            },
            {
                node = "ch02_ride_bridge",
                type = "goto",
            },
        },
    id = "ch02_ride_clue_update_toast",
}

M.nodes["ch02_ride_bridge"] = {
    cmds = {
            {
                text = "雨越下越大。车驶上市一中方向的高架桥，两侧的楼房在雨幕中退成灰色的剪影。",
                type = "narration",
            },
            {
                node = "ch02_arrive_school",
                type = "goto",
            },
        },
    id = "ch02_ride_bridge",
}

M.nodes["ch02_arrive_school"] = {
    cmds = {
            {
                text = "张风霆把车停在了市一中门口。雨小了些，变成细密的毛毛雨，落在风挡玻璃上像一层磨砂。校门是那种老式的铁艺大门，漆成墨绿色，顶上是镀金的校名，笔画工整到有些刻板。门口传达室里坐着一个穿保安制服的老头，正低头看手机，茶杯搁在窗台上冒着热气。",
                type = "narration",
            },
            {
                node = "ch02_arrive_zft",
                type = "goto",
            },
        },
    id = "ch02_arrive_school",
}

M.nodes["ch02_arrive_zft"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "怎么进去。",
                type = "say",
            },
            {
                node = "ch02_arrive_zy",
                type = "goto",
            },
        },
    id = "ch02_arrive_zft",
}

M.nodes["ch02_arrive_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "走进去。",
                type = "say",
            },
            {
                node = "ch02_arrive_zft2",
                type = "goto",
            },
        },
    id = "ch02_arrive_zy",
}

M.nodes["ch02_arrive_zft2"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "废话。",
                type = "say",
            },
            {
                node = "ch02_arrive_gift",
                type = "goto",
            },
        },
    id = "ch02_arrive_zft2",
}

M.nodes["ch02_arrive_gift"] = {
    cmds = {
            {
                text = "两人下了车。张风霆从后备箱拎出一袋东西，赵叶看了一眼——是一箱牛奶和一袋水果。不知道他什么时候准备的。张风霆注意到他的目光，耸了耸肩：「空手来学校找人，一看就不像亲戚。」",
                type = "narration",
            },
            {
                node = "ch02_arrive_guard",
                type = "goto",
            },
        },
    id = "ch02_arrive_gift",
}

M.nodes["ch02_arrive_guard"] = {
    cmds = {
            {
                text = "传达室的保安抬起眼皮看了看他们，问了几句。张风霆上前递了根烟，说找高三一班的周愿安，是家里亲戚。",
                type = "narration",
            },
            {
                node = "ch02_arrive_guard_line",
                type = "goto",
            },
        },
    id = "ch02_arrive_guard",
}

M.nodes["ch02_arrive_guard_line"] = {
    cmds = {
            {
                speaker = "校门保安",
                text = "教务处在一楼东头，先去登记。",
                type = "say",
            },
            {
                node = "ch02_office_enter",
                type = "goto",
            },
        },
    id = "ch02_arrive_guard_line",
}

M.nodes["ch02_office_enter"] = {
    cmds = {
            {
                text = "教务处在一楼走廊的尽头。门开着，里面摆着四张办公桌，墙上挂着锦旗和高考倒计时的牌子，红底白字写着「距高考还有54天」。靠窗的办公桌后面坐着一个戴眼镜的中年女人，短发，穿一件深蓝色的开衫，胸口的挂牌上写着「教务处主任 陈蓉」。",
                type = "narration",
            },
            {
                node = "ch02_office_zft_open",
                type = "goto",
            },
        },
    id = "ch02_office_enter",
}

M.nodes["ch02_office_zft_open"] = {
    cmds = {
            {
                text = "张风霆进门就笑，把牛奶和水果往桌边一放：「陈主任您好您好，我们是周愿安家里的亲戚，孩子打电话给我们说想家了，他爸爸没时间，我们替他看看。」",
                type = "narration",
            },
            {
                node = "ch02_office_cr1",
                type = "goto",
            },
        },
    id = "ch02_office_zft_open",
}

M.nodes["ch02_office_cr1"] = {
    cmds = {
            {
                text = "陈蓉抬起头看了看他，又看了看站在后面的赵叶，目光在两个人身上来回扫了一遍。",
                type = "narration",
            },
            {
                node = "ch02_office_cr1_line",
                type = "goto",
            },
        },
    id = "ch02_office_cr1",
}

M.nodes["ch02_office_cr1_line"] = {
    cmds = {
            {
                speaker = "陈蓉",
                text = "周愿安的亲戚？她父母呢？",
                type = "say",
            },
            {
                node = "ch02_office_zft2",
                type = "goto",
            },
        },
    id = "ch02_office_cr1_line",
}

M.nodes["ch02_office_zft2"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "她妈妈是我们表姐。最近家里有点事，姐夫身体不太方便过来，托我们跑一趟，跟孩子说几句话就走。",
                type = "say",
            },
            {
                node = "ch02_office_cr2",
                type = "goto",
            },
        },
    id = "ch02_office_zft2",
}

M.nodes["ch02_office_cr2"] = {
    cmds = {
            {
                text = "陈蓉的眉头微微皱起来。她把桌上的教案往旁边推了推，双手交叉搁在桌面上。",
                type = "narration",
            },
            {
                node = "ch02_office_cr2_line",
                type = "goto",
            },
        },
    id = "ch02_office_cr2",
}

M.nodes["ch02_office_cr2_line"] = {
    cmds = {
            {
                speaker = "陈蓉",
                text = "什么事？马上要高考了，这个节骨眼上，如果不是特别要紧的事，我建议你们等考完再说。孩子的状态不容易维持好。",
                type = "say",
            },
            {
                node = "ch02_office_zft3",
                type = "goto",
            },
        },
    id = "ch02_office_cr2_line",
}

M.nodes["ch02_office_zft3"] = {
    cmds = {
            {
                speaker = "张风霆",
                text = "就是想跟孩子聊聊——",
                type = "say",
            },
            {
                node = "ch02_office_cr3",
                type = "goto",
            },
        },
    id = "ch02_office_zft3",
}

M.nodes["ch02_office_cr3"] = {
    cmds = {
            {
                speaker = "陈蓉",
                text = "什么事？",
                type = "say",
            },
            {
                node = "ch02_office_anomaly",
                type = "goto",
            },
        },
    id = "ch02_office_cr3",
}

M.nodes["ch02_office_anomaly"] = {
    cmds = {
            {
                text = "张风霆的嘴张了一下，笑容僵了零点几秒。他下意识地侧了侧头，像是在等赵叶接话。赵叶站在他身后半步，目光正从走廊窗户往外看。",
                type = "narration",
            },
            {
                node = "ch02_office_anomaly2",
                type = "goto",
            },
        },
    id = "ch02_office_anomaly",
}

M.nodes["ch02_office_anomaly2"] = {
    cmds = {
            {
                text = "教学楼东侧是一排平房，应该是学校的旧仓库或者器材室，房顶长着一层青黑色的苔藓。此刻在赵叶的视野里，那层苔藓的颜色正在发生变化——不是被雨水浸湿的那种变深，而是一种不自然的、从边缘向中心蔓延的灰白色，像是有什么东西正从那个方向渗透过来。",
                type = "narration",
            },
            {
                node = "ch02_office_anomaly_toast",
                type = "goto",
            },
        },
    id = "ch02_office_anomaly2",
}

M.nodes["ch02_office_anomaly_toast"] = {
    cmds = {
            {
                mode = "toast",
                text = "灵力感应——附近存在异常阴气源。",
                type = "system_message",
            },
            {
                node = "ch02_office_anomaly3",
                type = "goto",
            },
        },
    id = "ch02_office_anomaly_toast",
}

M.nodes["ch02_office_anomaly3"] = {
    cmds = {
            {
                text = "他太熟悉这种感觉了。后颈微微发麻，耳压忽然变化，像坐电梯下降时的那种闷胀感。周围的空气变得黏稠了一点点——普通人根本察觉不到，但对他而言，就像有人在他后脑勺吹了一口冷气。阴气。而且是活的。正在往外渗的那种。",
                type = "narration",
            },
            {
                node = "ch02_office_excuse",
                type = "goto",
            },
        },
    id = "ch02_office_anomaly3",
}

M.nodes["ch02_office_excuse"] = {
    cmds = {
            {
                text = "赵叶收回目光，脸上没有任何表情变化。他伸手拍了一下张风霆的肩膀，力道不大不小。",
                type = "narration",
            },
            {
                node = "ch02_office_excuse_zy",
                type = "goto",
            },
        },
    id = "ch02_office_excuse",
}

M.nodes["ch02_office_excuse_zy"] = {
    cmds = {
            {
                speaker = "赵叶",
                text = "我去趟洗手间，你跟陈主任聊。",
                type = "say",
            },
            {
                node = "ch02_office_excuse_zft",
                type = "goto",
            },
        },
    id = "ch02_office_excuse_zy",
}

M.nodes["ch02_office_excuse_zft"] = {
    cmds = {
            {
                text = "张风霆转过头看了他一眼。两个人对视的时间不到一秒。「行。」张风霆说，转回去继续对陈蓉笑，「哎呀陈主任您放心，主要是孩子……」赵叶已经走出了教务处。",
                type = "narration",
            },
            {
                node = "ch02_campus_enter",
                type = "goto",
            },
        },
    id = "ch02_office_excuse_zft",
}

M.nodes["ch02_campus_enter"] = {
    cmds = {
            {
                text = "赵叶从教务处侧门走出，站在教学楼与东侧平房之间的过道上。雨幕里，整座校园安静得有些反常。",
                type = "narration",
            },
            {
                node = "ch02_campus_enter_scene",
                type = "goto",
            },
        },
    id = "ch02_campus_enter",
}

M.nodes["ch02_campus_enter_scene"] = {
    cmds = {
            {
                scene = "ch02_school_campus",
                type = "set_scene",
            },
            {
                node = "ch02_campus_enter_tutorial",
                type = "goto",
            },
        },
    id = "ch02_campus_enter_scene",
}

M.nodes["ch02_campus_enter_tutorial"] = {
    cmds = {
            {
                mode = "modal",
                text = "【自由探索·市一中校园】你可以先在校园内调查，收集线索和道具。探索过程中开启阴阳眼会持续消耗灵力，请留意右上角的蓝条。当准备就绪后，前往旧仓库方向即可继续主线。",
                type = "system_message",
            },
            {
                node = "ch02_campus_enter_end",
                type = "goto",
            },
        },
    id = "ch02_campus_enter_tutorial",
}

M.nodes["ch02_campus_enter_end"] = {
    cmds = {
            {
                mode = "state",
                state = "EXPLORATION",
                type = "end",
            },
        },
    id = "ch02_campus_enter_end",
}

return M

