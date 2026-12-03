extends RefCounted

const Story = preload("res://volume1/story.gd")
# Keep the published E2–E5 stage numbers and save envelopes intact.
const FIRST := -100
const TITLES := {"B1":"七岁的生日","B2":"三天的真空","C1":"当众出丑","C2":"重返朝堂","C3":"罗兰的选择","D1":"清退与决斗","D2":"旱灾","D3":"雨后小憩","E1":"腐败调查"}
const PLACES := {"garden":"宫苑","suite":"公主起居室","hall":"议事厅","yard":"骑士校场","well":"村口水渠","office":"政务厅","house":"马尔科宅邸"}
const NAMES := {"guard":"国王近卫","ledger":"值日簿","seal":"封签","model":"平行世界交易系统","list":"点名册","gareth":"加雷斯","well":"量水尺","canal":"渠口","robe":"礼服架","seat":"王座","roll":"报告长卷","basket":"行李篮","parcel":"太阳能空调","paper":"收据副本","book":"运输账簿","clock":"座钟","guardrail":"观礼席","marshal":"礼官","water":"水务官","sealkeeper":"掌印官","guest":"孤儿院的孩子们","cake":"生日蛋糕","scene":"见闻","skip":"去政务厅","bed":"休息椅","maid":"值日女仆","field":"田埂","receipt":"交易终端","letter":"送回的公函","ribbon":"仪仗缎带","order":"处分令","lantern":"门灯","livia":"丽薇雅","noa":"诺娅","ailin":"艾琳","roland":"罗兰","marco":"马尔科","nerisya":"奈莉茜"}
# Each row is an independently resumable interaction. Speakers alternate inside the row.
const STEPS := [
	["B1","garden","livia","帮薇雅铺开生日桌布",["livia","公主，七岁生日想坐哪边？这边能看花，那边能看见宫门。","nerisya","宫门。父王来的时候，一眼就能看见我。桌布交给我吧。","noa","哇！连果酱点都从布上跳起来了！"]],
	["B1","garden","ailin","给孤儿院的孩子分蛋糕",["ailin","院里的弟弟妹妹托我问，花瓣也能吃吗？","nerisya","糖做的。诺娅已经替大家试过两朵了。","noa","还有一朵是替你试的！","livia","我把剩下的包好，没能来的孩子也有份。"]],
	["B1","garden","cake","点亮七支蜡烛",["noa","我挡着风，你来点。七！你的那块要切多大？","nerisya","把开着糖花的一角留下。父王忙完会来的。","scene","孩子们唱完第二遍歌。宫门亮起夜灯，那把椅子还是空的。"]],
	["B1","garden","guard","迎接独自赶来的近卫",["guard","殿下。国王埃德里安今晚遇刺，已经去世了。","nerisya","……把那一角放回盘子里吧。","scene","丽薇雅坐到她旁边。直到蜡油冷下来，两个人都没有挪开。"]],
	["B2","suite","model","第一天 · 咨询如何避免成为傀儡",["nerisya","都没人来告诉我接下来怎么办。要是有人替我决定一切呢？","model","咨询已接通。历史上的东汉宫廷，君主有时依靠身边的近侍传递消息。","nerisya","我身边也有人。薇雅，把我们的点心簿拿来。"]],
	["B2","suite","noa","在点心簿上登记女仆集团",["noa","暗号就叫第二块饼干。我负责尝……探听厨房！","livia","那我去门房。簿子要留一栏写是谁亲眼见的。","nerisya","同意。我们三个人，从今天起正式开会。"]],
	["B2","suite","maid","第一天 · 收集厨房的密报",["maid","今日要事，银匙少了一把。诺娅把它插在果酱罐里当旗杆。","nerisya","记下。王位一栏……先空着。"]],
	["B2","garden","guard","第二天 · 打听宫门的交班",["guard","照旧换岗，给殿下行礼。王室只有您这一位继承人。","nerisya","那他们等什么？","guard","我只管宫门。文书昨晚还没送来。"]],
	["B2","suite","ledger","第三天 · 和薇雅核对消息",["livia","门房簿上没有召见别人的帖子。面包照送，卫兵照领薪，连换印泥都照旧。","noa","我的密报也照旧。银匙找到了！","nerisya","三天下来，朝廷没靠我们办成一件事。看来谁继位，早有规矩。"]],
	["B2","suite","basket","把隐居要带的东西放进篮子",["nerisya","万一他们一直不来，我们找个有树荫的小屋。书放底下，饼干别压碎。","marco","殿下，打扰了。继位文书已经办妥。明日起请您出席朝会。","noa","……那这些饼干，可以在这里吃吗？"]],
	["C1","hall","marco","在马尔科主持的第一次朝会入席",["marco","先照旧例宣读各部报告。殿下自会有机会垂询。","nerisya","好。请先说最要紧的一件。","marshal","遵命。那么，先从上季第一旬的旧例说起……"]],
	["C1","hall","roll","等待礼官念完第一卷",["scene","卷尾落地，又有人捧来第二卷。她刚举手，马尔科便向下一位官员点头。","nerisya","我改过消化系统，吃进去的东西更多地分解成水。早知道今天这么长……","marco","请接着念。诸位都在等。"]],
	["C1","hall","clock","再一次请求休会",["nerisya","等一下，我要休息。","scene","她终于说出口，已经晚了。七岁的奈莉茜在朝会上当众尿了裤子。钟摆走了两下，报告声才停。","livia","公主，把手给我。各位请让路。","scene","礼官垂下眼收起长卷。一位官员拉开侧门，马尔科仍坐在主持席上。"]],
	["C2","suite","robe","选好衣装，再定休会的信号",["nerisya","上次我连离席也要等他点头。这次我来定议程。薇雅，我一举手，你就开门。","livia","好。淡紫礼裙的袖口我收短了，你自己举手试试。","noa","蝴蝶结比印章还大。正好，让最后一排也看见！"]],
	["C2","suite","ribbon","排定女仆仪仗的行进次序",["noa","我领队。两列进门，走到地毯尽头分开！","livia","后排稍慢半步，门口别挤。王座从中间过。"]],
	["C2","hall","seat","随仪仗突入朝堂，升起金饰王座",["scene","朝臣刚摊开议程，两扇门同时打开。缎带掠过肩头，女仆沿红毯分列。金边王座随奈莉茜的小手缓缓升起。","nerisya","不用去请主持人。我已经到了。各位手里的事，请逐个说。"]],
	["C2","hall","marshal","问礼官谁能叫停报告",["marshal","按旧例，得等主持人示意。","nerisya","把休会写进议程。需要离席的人举手即可。"]],
	["C2","hall","water","问水务官修渠的进度",["water","石料在仓，工人也在。只是领料要两处盖印，两边都说在等另一边。","nerisya","人和石头都在原地等印章。下一位，你怎么看？"]],
	["C2","hall","roland","听罗兰提出办法并当场任命",["roland","先让领料人签收，仓吏当天留底，月底再核两份数。能开工，也查得到谁领了多少。","nerisya","罗兰·维尔，今日起由你任宰相。这条办法，明早给我看第一份回单。"]],
	["C3","office","letter","翻看写给两派的同一份请示",["roland","两个署名、两套命令。办事的人只消等输家是谁，就能把责任推过去。我从不想加入这种争斗。","nerisya","你可以离开。你若留下，我想请你帮我结束它。"]],
	["C3","office","roland","听取罗兰留下的条件",["roland","马尔科要保住替王室发令的权力，您却要亲自作决定。这两件事无法长久并存。","roland","我留下。但若您也凭好恶用人，我会当面反对。我要的是明年每张请示只需送一处。","nerisya","那就从骑士团的名册开始。请把反对的理由也带来。"]],
	["D1","yard","list","和罗兰核对空额与实际轮值",["roland","这三人领了两季津贴，却从没轮值。先听本人申辩，确无任事的清退出团。负伤休养的另列。","gareth","你懂账册，可曾替他们守过一夜门？殿下若只会在纸上点兵，我不能认。"]],
	["D1","yard","gareth","走入校场，接受加雷斯的决斗",["nerisya","名单仍由宰相核查。至于我的本事，团长可以亲自看。","gareth","点到为止。我会认真出手。"]],
	["D1","yard","gareth","收起魔法，听团长复命",["gareth","我才换了半步重心，你已经能停在我肩甲前。我看得出那一下还留了多少力。","gareth","殿下，我愿为您统领骑士。名册我亲自带人复核。","nerisya","好。受伤的人，别让他们再跑一趟。"]],
	["D2","suite","receipt","从交易系统订购太阳能空调",["model","太阳能空调一台。收货位置确认，订单已成交。","noa","窗外晒得烫手，它倒把凉风送进来了！","livia","把门开一半吧。洗衣房的人轮班时也能来歇脚。"]],
	["D2","well","well","到村口查看断流的水渠",["water","前日还剩半掌，今早量水尺一格都沾不湿了。","livia","以前我们会等大户打完水再去。现在连最早来的人也只能提空桶。"]],
	["D2","well","roland","查验罗兰的调水和赈济安排",["roland","我把余水先拨给人饮用，免了运水车的路税。可是上游也已见底，公文再快也运不来水。","nerisya","那就请你把渠闸打开，通知田里的人到高处等。剩下的我来。"]],
	["D2","well","canal","在村民面前施法降雨",["nerisya","看量水尺。我说停的时候，记下水到哪一格。","scene","渠边的人都抬起了头。"]],
	["D2","well","field","查看雨后的田埂与水位",["water","第三格！两岸的支渠都进水了，外村的回报也是一样。","scene","农人把接雨的帽子举向她。队尾有人第一次喊了女王陛下，前排的人笑着跟上。","roland","旱情解了。我去安排分水。陛下，您的手还在发抖，今天的公文我来送。"]],
	["D3","suite","bed","在椅上歇脚，或从右侧直接去政务厅",["livia","肩膀累了？我隔着披肩轻轻按，你觉得够了就说。","noa","那手心归我。下一场雨能不能只下一小块，刚好装满我的茶杯？","nerisya","这一次，茶还是拜托你倒吧。","scene","诺娅笑着去拿杯子。窗外的雨声细了，奈莉茜终于把肩膀放松下来。"]],
	["E1","office","paper","检查雨后送来的两张运水收据",["roland","同一辆车、同一天，走了两条相反的路。两张收据却都兑了钱，这是我要求调账的原因。","nerisya","留一份副本在这里。看看批准付款的是谁。"]],
	["E1","office","book","对照账簿上的签章与仓库底联",["roland","仓库只出过一次车。第二张多付的钱进了马尔科管事经手的账，签领人还在别的空单上出现过。","nerisya","能证实哪一笔，就先处理哪一笔。"]],
	["E1","office","order","和罗兰核定外围人员的处分",["roland","两名虚领车资的经办已停职，追缴多付的款。原账封存。要追到上面，还得查签付的去向。","nerisya","准。给真正出车的人结清工钱。"]],
	["E1","office","seal","封存账簿，结束今日的调查",["marco","两个人停了职，账也封了。再查下去，谁还敢替我办事？","marco","不能让他们以为查我的人毫无代价。去安排，我要他们尝尝被人盯上的滋味。","scene","宅邸的门轻轻合上。另一边，午后的风正吹进宫苑。"]]
]
const REMARKS := {"noa":"厨房的银匙找到了，你猜藏在哪儿？","livia":"公主，我在这里。","roland":"原始记录和誊本应当分开保存。","water":"待会请让我把村里的情形讲完。","marshal":"请容我把卷次排好。","ailin":"我答应过给院里的孩子带一朵糖花。","guard":"宫门照常换岗。","gareth":"我看得见整座校场。","marco":"各位按次序来。"}
const FLAGS := {"guard@B1":"king_dead","noa@B2":"maid_group_formed","basket@B2":"nerisya_succeeded","roland@C2":"roland_chancellor","roland@C3":"roland_allied","gareth@D1":"gareth_allied","receipt@D2":"solar_ac_purchased","field@D2":"drought_resolved","bed@D3":"massage_seen","paper@E1":"marco_inquiry_started","order@E1":"clerks_suspended","seal@E1":"marco_preparing_retaliation"}

static func row(stage: int) -> Array:
	return STEPS[stage-FIRST]

static func valid(stage: int) -> bool:
	return stage >= FIRST and stage < FIRST+STEPS.size()

static func event_id(stage: int) -> String:
	return "opening_%d" % (stage-FIRST)

static func next(stage: int) -> int:
	return stage+1 if valid(stage+1) else 0

static func is_duel(stage: int) -> bool:
	var beat := row(stage)
	return beat[0] == "D1" and beat[2] == "gareth" and row(stage+1)[0] == "D1"

static func record(stage: int, clues: Dictionary) -> void:
	var beat := row(stage)
	var key: String = FLAGS.get(beat[2]+"@"+beat[0],"")
	if key != "" and not is_duel(stage): clues[key] = true
	if next(stage) == 0: clues.e1_complete = true

static func prior(stage: int) -> Dictionary:
	var result := {}
	for s in range(FIRST, FIRST+STEPS.size() if stage == 0 else stage):
		record(s,result)
	result.erase("massage_seen")
	return result

static func events() -> Dictionary:
	var result := {}
	for index in STEPS.size():
		var stage := FIRST+index
		var beat := row(stage)
		var commands := []
		if beat[2] == "seal": commands.append(Story.action("cut_to_marco"))
		if beat[2] in ["receipt","model"]: commands.append(Story.action("terminal"))
		for j in range(0,beat[4].size(),2):
			commands.append(Story.talk(beat[4][j],beat[4][j+1]))
		if is_duel(stage): commands.append(Story.action("duel"))
		if beat[2] == "canal": commands.append(Story.action("rain"))
		commands.append(Story.phase(next(stage)))
		result[event_id(stage)] = commands
	return result
