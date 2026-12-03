extends RefCounted

# Stages only advance on completed runner events. Stage 8 is the alley behind the wall.
const GOALS := [
	"循着诺娅的目光，观察东边枝头的风筝", "走到诺娅身边，与她商量办法",
	"向诺娅施放强化魔法", "在大树的低枝旁攀树取物", "检查风筝折损的地方",
	"从南门去街口，找摊主配修理材料", "收好材料，离开摊位往宫门走",
	"打退袭击者后，去西侧矮墙借力翻越", "沿墙后小巷向左走，回到宫苑",
	"回到奈莉茜身边，告诉她街口的事", "去西侧花圃，看看小狗在忙什么", "风筝的故事已收录"
]
const NAMES := {"nerisya":"奈莉茜","noa":"诺娅","merchant":"摊主","stranger":"袭击者","scene":"街口"}
const MARKS := { "kite":"枝上的风筝","noa":"诺娅","nerisya":"奈莉茜","root":"大树的低枝","thread":"树侧的断线","south":"宫苑南门","stall":"线材铺","wall":"矮墙","gate":"宫门","alley":"小巷尽头","dog":"花圃边的小狗","flowers":"花圃"}
# object, eligible stage, required actor, interaction verb, event
const RULES := [
	["kite",0,"nerisya","观察风筝","locate"],["noa",1,"nerisya","和诺娅说话","discuss"],
	["noa",2,"nerisya","施放强化魔法","strengthen"],["root",3,"noa","抓住低枝","climb"],
	["self",4,"noa","检查破损风筝","inspect"],["stall",5,"noa","比对破损处并购买","buy"],
	["wall",7,"noa","借力越墙","vault"],["alley",8,"noa","沿小巷回宫","escape"],
	["nerisya",9,"noa","告诉她街口的事","return"],["dog",10,"nerisya","观察小狗","ending"]
]

static func talk(actor: String, line: String) -> Dictionary:
	return {"op":"Dialogue","actor":actor,"id":line}

static func phase(n: int) -> Dictionary:
	return {"op":"SetFlag","flag":"stage","value":n}

static func switch_to(id: String) -> Dictionary:
	return {"op":"CharacterSwitch","channel":"control","actor":id}

static func action(id: String) -> Dictionary:
	return {"op":"Activity","id":id}

static func events() -> Dictionary:
	return {
		"locate":[{"op":"Camera","to":[1150,317]},talk("nerisya","原来在那儿。每起一阵风，树叶里就露出一角红色。"),phase(1)],
		"discuss":[talk("noa","我收线的时候晚了一步。就差一点……要是我能抓住那根枝条就好了。"),talk("nerisya","把手给我。等你站稳了，再自己上去，好吗？"),talk("noa","嗯！这次我来拿。"),phase(2)],
		"strengthen":[action("cast"),talk("noa","脚底好轻……可踩得比刚才还稳！"),switch_to("noa"),phase(3)],
		"climb":[action("ascend"),action("pluck"),action("descend"),phase(4)],
		"inspect":[{"op":"Condition","flag":"thread","then":[talk("noa","和树皮上缠着的那一截一样，线头都散了。")]},talk("noa","这里的线磨断了，撑起布面的细条也折了。拿给街口卖线的看看吧。"),phase(5)],
		"buy":[talk("merchant","把折的地方给我瞧瞧。嗯，这样细的骨架，得配细竹条。"),talk("noa","还有这里的线。请替我绕一小束，我带回去自己补。"),talk("merchant","竹条和线都齐了。收好，小心别压弯。"),phase(6)],
		"ambush":[
			action("block"),
			talk("stranger","站住！把材料留下。"),
			{"op":"Condition","flag":"wall","then":[talk("noa","刚才经过的那堵矮墙！墙后就是小巷。")]},
			talk("noa","这些材料是我自己买的，不会交给你。"),
			talk("noa","树枝上借来的那股力量……这次就用来保护它们！"),
			action("battle"),
			talk("noa","呼……总算把他打退了。材料还在。"),
			phase(7)
		],
		"vault":[action("vault"),phase(8)],
		"escape":[{"op":"SceneChange","id":"court"},phase(9)],
		"return":[talk("noa","材料带回来了。可是路上有人拦我……我从墙上翻了过去。"),talk("nerisya","还能自己回到我身边，真好。过来坐坐吧。"),talk("noa","你不怪我？……可我心里还是闷闷的。"),switch_to("nerisya"),phase(10)],
		"ending":[action("dig"),talk("nerisya","你看，它把骨头放进去，还用鼻尖把土推平了。"),talk("noa","它倒是忙得挺开心。"),talk("nerisya","那……要不要也找点什么，让你埋起来？"),talk("noa","咦？我也要埋？"),phase(11)]
	}
