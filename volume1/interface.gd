extends CanvasLayer
signal chosen(id: String)
const Art = preload("res://scripts/characters/character_art.gd")
const MILK := Color("#fff3d7")
const GOLD := Color("#edc77d")
const INK := Color("#172b30")
var overlay := Control.new()
var hud := Control.new()
var banner: Label
var objective: Label
var hint: Label
var caption: Label
var portrait := TextureRect.new()
var buttons := VBoxContainer.new()
var headline: Label
var blurb: Label
var eyebrow: Label
var foot: Label
var dialog_box: Panel
var speaker: Label
var words: Label

func box(parent: Control, at: Vector2, dims: Vector2, color: Color) -> Panel:
	var p := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#cba967")
	style.border_width_left = 3
	p.add_theme_stylebox_override("panel",style)
	p.position = at
	p.size = dims
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func line(parent: Control, at: Vector2, dims: Vector2, size_px: int, color: Color) -> Label:
	var label := Label.new()
	parent.add_child(label)
	label.position = at
	label.size = dims
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _ready() -> void:
	var font_theme := Theme.new()
	font_theme.default_font = preload("res://volume1/art/chapter-ui.otf")
	hud.theme = font_theme
	overlay.theme = font_theme
	add_child(hud)
	var info := box(hud,Vector2(24,22),Vector2(520,76),Color("#152a30ef"))
	banner = line(info,Vector2(16,4),Vector2(490,28),16,GOLD)
	objective = line(info,Vector2(16,30),Vector2(490,40),20,MILK)
	hint = line(box(hud,Vector2(24,651),Vector2(740,46),Color("#152a30e9")),Vector2(16,0),Vector2(710,46),19,MILK)
	caption = line(hud,Vector2(650,25),Vector2(600,32),18,MILK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption.add_theme_constant_override("outline_size",5)
	dialog_box = box(hud,Vector2(84,480),Vector2(1112,155),Color("#152a30f5"))
	dialog_box.add_child(portrait)
	portrait.position = Vector2(24,20)
	portrait.size = Vector2(114,114)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	speaker = line(dialog_box,Vector2(166,11),Vector2(850,36),23,GOLD)
	words = line(dialog_box,Vector2(166,49),Vector2(892,85),24,MILK)
	add_child(overlay)
	var panel := box(overlay,Vector2(65,66),Vector2(565,592),Color("#14282ef4"))
	eyebrow = line(panel,Vector2(47,45),Vector2(480,38),18,GOLD)
	headline = line(panel,Vector2(45,97),Vector2(492,85),49,MILK)
	blurb = line(panel,Vector2(47,192),Vector2(471,116),23,MILK)
	panel.add_child(buttons)
	buttons.position = Vector2(47,330)
	buttons.size.x = 360
	buttons.add_theme_constant_override("separation",9)
	foot = line(panel,Vector2(47,532),Vector2(490,48),16,GOLD)

func menu(kicker: String, title: String, description: String, options: Dictionary) -> void:
	hud.hide()
	overlay.show()
	eyebrow.text = kicker
	headline.text = title
	blurb.text = description
	foot.text = "方向键选择　·　回车确认　·　支持鼠标"
	for old in buttons.get_children():
		buttons.remove_child(old)
		old.queue_free()
	for id in options:
		var b := Button.new()
		b.text = options[id]
		b.custom_minimum_size = Vector2(360,44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",21)
		for state in ["normal","hover","pressed","focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#365456") if state == "normal" else Color("#576960")
			style.content_margin_left = 17
			if state == "focus":
				style.draw_center = false
				style.set_border_width_all(2)
				style.border_color = GOLD
			b.add_theme_stylebox_override(state,style)
		buttons.add_child(b)
		b.pressed.connect(func(): chosen.emit(id))
	buttons.get_child(0).grab_focus()

func play() -> void:
	overlay.hide()
	hud.show()
	dialog_box.hide()

func dialogue(id: String, name_text: String, body: String) -> void:
	speaker.text = name_text
	words.text = body
	portrait.texture = Art.portrait_texture(id)
	if id == "merchant" or id == "stranger":
		portrait.texture = load("res://volume1/art/"+id+".png")
	if preload("res://volume1/departure_room.gd").SPRITES.has(id):
		portrait.texture = preload("res://volume1/departure_room.gd").SPRITES[id]
	dialog_box.show()
