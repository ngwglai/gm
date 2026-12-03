extends RefCounted

const Story = preload("res://volume1/story.gd")
const FIRST := 12
const COMPLETE := 20
const MAIDS := ["ailin","linen","cook"]
const NAMES := {"ailin":"艾琳","linen":"洗衣女仆","cook":"厨房女仆","marco":"马尔科","livia":"丽薇雅","nerisya":"奈莉茜","door":"侧门","gate":"王宫入口","beds":"窗边的床铺"}
const PLACES := {"manor":"马尔科宅邸","street":"通往王宫的街口","quarters":"王宫女仆住处"}
const GOALS := [
	"去长桌旁，听听艾琳她们在笑什么", "走近书柜旁的马尔科", "到衣架旁，看看大家怎么打算",
	"到侧门和艾琳会合", "陪艾琳沿街向西，走到王宫入口", "在门边找丽薇雅",
	"到茶桌旁，听丽薇雅向奈莉茜说明来意", "和大家一起整理窗边的床铺", "艾琳出走 · 已完成　自由探索"
]
const STEPS := [
	["ailin","laundry"],["marco","rebuke"],["linen","pack"],["door","leave"],
	["gate","arrive"],["livia","recognize"],["nerisya","welcome"],["beds","settle"]
]

static func events() -> Dictionary:
	var scenes := {
		"laundry":[["linen","瞧这条围裙。谁把口袋缝在里头了？"],["ailin","我。上回蹲下擦地，钥匙又掉进水桶，我可不想再捞一次。"],["cook","那请你也给我缝一个！昨天我从面团里揉出一把勺。"]],
		"rebuke":[["marco","笑！隔着一道门都听得见！罗兰和女王已经够让我烦的了，回家还得听你们笑？"],["linen","我把针线收起来……"],["ailin","衣服已经补好了。您嫌吵，我把门带上。可她没耽误活。"],["marco","诺娅在街上出了事，这几天谁都盯着我。你倒替我管起家来了？在我屋里就给我闭嘴！"],["ailin","前天她打碎杯子，我叫她忍一忍。今天她连杯子都没碰。我不会再劝她忍了。"]],
		"pack":[["ailin","我准备去王宫问问有没有活做。谁想同行，自己拿主意。"],["linen","我想走。可要是宫里床都住满了呢？"],["ailin","那就拿我的工钱先住一晚，明早再去问。你的针线别落下。"],["cook","算我一个。我把灶火熄了。你的包袱给我，腾只手拿针线盒。"]],
		"leave":[["ailin","灶火、窗闩，都查过了。钥匙放在门边。我们三个都齐了，走吧。"],["noa","我也回宫。到街口，我们一道走。"]],
		"arrive":[["cook","慢一点，盒盖松了。"],["linen","我托住了。艾琳，你去敲门，我们就在你身后。"]],
		"recognize":[["livia","艾琳？陛下过生日那天，你也是这样，进门先看看后面的人到齐没有。"],["ailin","在孤儿院排队领饭的时候落过一个，你还记得吧？今天三个，都到了。"],["livia","记得。来，把包搁在干处。是来借宿，还是想在这里做工？"],["ailin","马尔科先生拿我们撒气。我辞了活，她们也各自辞了。我们想留下做工。"],["livia","刚出孤儿院那会儿，我最怕人问我肯不肯什么都干。你们各自惯做什么？"],["linen","洗补。她看灶，艾琳管钥匙和杂务。"],["livia","好，我照你们说的去讲。窗边有三张空床，我先把被褥找出来。"]],
		"welcome":[["livia","陛下，艾琳她们三人从马尔科家辞了工，来问宫里能否收留。住处我看过了，衣房和厨房也用得上人。"],["nerisya","艾琳，你带来的两位，也都愿意留下吗？"],["cook","我愿意。她想去衣房，我想看看这里的灶。"],["linen","是我自己挑的衣房，陛下。"],["nerisya","好。三个人都记进宫里的名册，工钱照例。灶明早再看，今晚先尝尝别人做的饭。"]],
		"settle":[["livia","这边三张床。靠窗的亮，早上补衣服省眼睛。换洗衣服放床脚，钥匙一人一把。"],["linen","那我睡窗边。针线盒搁在这儿，大家都找得到。"],["cook","我睡门边，早起去厨房就不惊动你们。"],["ailin","中间这张归我。这回钥匙各人自己收好。明早饭桌见。"]]
	}
	var result := {}
	for i in STEPS.size():
		var id: String = STEPS[i][1]
		var commands := []
		for line in scenes[id]:
			commands.append(Story.talk(line[0],line[1]))
		if id in ["leave","arrive"]:
			commands.append({"op":"SceneChange","id":"street" if id == "leave" else "quarters"})
		commands.append(Story.phase(FIRST+i+1))
		result[id] = commands
	return result

static func valid_map(stage: int, map: String) -> bool:
	if stage == COMPLETE: return map in ["manor","quarters","street"]
	if stage < FIRST or stage > COMPLETE: return false
	return map == ("manor" if stage < 16 else ("street" if stage == 16 else "quarters"))

# Home/work affiliation changes at the queen's decision, independently of travel.
static func affiliation(id: String, stage: int) -> String:
	if id == "marco": return "manor"
	if id in MAIDS:
		if stage < 16: return "manor"
		if stage < 19: return ""
		return "quarters"
	if id in ["livia","nerisya"]: return "quarters"
	return ""

static func residents(stage: int, map: String, walker: Vector2) -> Dictionary:
	var result := {}
	if map == "manor":
		result.marco = Vector2(1210,350) if stage == FIRST else Vector2(980,398)
	if map == "quarters":
		result.livia = Vector2(490,425) if stage == 17 else Vector2(790,415)
		result.nerisya = Vector2(915,406)
	var positions := []
	if stage < 16 and map == "manor":
		positions = [Vector2(690,427),Vector2(570,410),Vector2(785,445)]
		if stage == 15: positions = [Vector2(423,492),Vector2(487,468),Vector2(544,503)]
	elif stage == 16 and map == "street":
		var x := clampf(walker.x,310,1160)
		positions = [Vector2(x-86,365),Vector2(x-35,418),Vector2(x+65,380)]
	elif stage >= 17 and map == "quarters":
		positions = [Vector2(592,448),Vector2(533,493),Vector2(666,474)]
		if stage == 18: positions = [Vector2(865,460),Vector2(747,490),Vector2(985,466)]
		if affiliation("ailin",stage) == "quarters": positions = [Vector2(1040,461),Vector2(1114,410),Vector2(1185,459)]
	for i in positions.size(): result[MAIDS[i]] = positions[i]
	return result

static func points(stage: int, map: String, walker: Vector2) -> Dictionary:
	var result := residents(stage,map,walker)
	if map == "manor": result.door = Vector2(345,515)
	if map == "street":
		result.gate = Vector2(185,365)
		if stage == COMPLETE: result.door = Vector2(1260,390)
	if map == "quarters":
		result.gate = Vector2(360,520)
		result.beds = Vector2(1100,345)
	return result

const SMALL_TALK := {
	"ailin":"我把钥匙缝在口袋里了。","linen":"这盒里细针粗针都有。","cook":"忙了一早上，肚子都叫起来了。",
	"marco":"让我一个人静一静。","livia":"被褥都晒过了，今晚睡得暖。","nerisya":"茶还温着，要坐坐吗？",
	"door":"门闩已经拉开了。","gate":"门边留着放行李的地方。","beds":"窗边并排摆着三张床。"
}
