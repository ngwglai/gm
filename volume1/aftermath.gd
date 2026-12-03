extends RefCounted

const Story = preload("res://volume1/story.gd")
const Visit = preload("res://volume1/visit.gd")
const START := Visit.COMPLETE
const STEPS := [
	["quarters","livia","af_notice","去住处问丽薇雅，讣告该怎么回"],
	["street","merchant","af_street","去街口取茶，听听摊主怎么说"],
	["quarters","livia","af_roll","把茶送回去，帮丽薇雅收好名册"],
	["quarters","nerisya","af_question","跟丽薇雅到茶桌边"],
	["quarters","roland","af_pause","到门边接一接罗兰的公文"],
	["quarters","nerisya","af_work","把公文送到奈莉茜桌边"]
]
const COMPLETE := START + 6
const NAMES := {"roland":"罗兰","visitor":"贵族来客","merchant":"摊主"}
const REMARKS := {
	"roland":"今天的签呈放我这里。","visitor":"车到了，我也该走了。","merchant":"茶叶扎紧了，回去路上别受潮。",
	"nerisya":"把杯子放这儿吧。","livia":"那页名册我收好了。","ailin":"厨房在等茶。还好我们三个都在这儿。"
}
const DIALOGUE := [
	[["livia","昨晚还在他那里做客……我早上念到他的名字，差点以为拿错了信。"],["noa","门房又来人问了。要怎么回呢？"],["nerisya","马尔科做魔法实验出了事故，昨夜过世了。谁来问，都这样告诉他吧。"],["livia","我去回话。诺娅，回来时顺道取包茶好吗？"]],
	[["merchant","给宫里的茶，包好了。唉，昨儿还见他家的门开着，做个魔法实验，人就没了。"],["visitor","我家也接到了消息。前阵子罗兰查账，我们桌上多少封信都是替马尔科说情的。"],["merchant","那您今儿还替他家送信吗？"],["visitor","今天？我只是来买茶的。劳驾，也给我包一份。"]],
	[["livia","这页写着昨天的日期。出门前我亲手点过她们三个的名字。你们回宫时，已经点灯了吧？"],["noa","嗯。我走的时候，他还说要送我们到门口。"],["livia","白天还在商量这三个人往后归谁照料，才过了一夜……把名册给我吧。我想问她一句。"]],
	[["livia","陛下，昨天您同他说话的时候，他像是正要去做实验吗？"],["nerisya","他给我倒了茶。怎么，你也想知道他家用的是什么茶叶？"],["livia","我是想问，为什么偏偏在您回来以后……"],["nerisya","我走以后他做什么，我怎么会看见呢？诺娅，茶带回来啦？"],["livia","……带回来了。给我吧，今天我来泡。"]],
	[["roland","先别接。最上面这份，原是要马尔科答复的。查到一半的账，人已经不能再答了。"],["noa","那我替您把这一份拿掉？"],["roland","让我自己收着。丽薇雅刚才问完，又去泡茶了。换作平时，还有一句话，我一定要当面问陛下。"],["noa","我去请她听您说？"],["roland","等一等。底下这些是积了许久的签呈。以前每送一份，都先得看是谁的人。把这些送进去吧。"]],
	[["nerisya","罗兰，这些今天都能办？"],["roland","能。往后也用不着分成两摞递了。请您先看第一份。"],["nerisya","好，你坐下来，一起看。"],["livia","茶放在您手边了。"],["roland","谢谢。我就在这儿等批复。"]]
]

static func events() -> Dictionary:
	var result := {}
	for i in STEPS.size():
		var commands := []
		for line in DIALOGUE[i]:
			commands.append(Story.talk(line[0],line[1]))
		commands.append(Story.phase(START+i+1))
		result[STEPS[i][2]] = commands
	return result

static func residents(stage: int, map: String) -> Dictionary:
	var people := Visit.residents(Visit.COMPLETE,map,Vector2.ZERO)
	if map == "street":
		people.merchant = Vector2(1090,364)
		people.visitor = Vector2(1160,360)
	if map == "quarters":
		people.livia = Vector2(710,412) if stage < START+3 else Vector2(830,423)
		if stage >= START+4:
			people.roland = Vector2(487,436) if stage == START+4 else Vector2(1002,398)
	return people
