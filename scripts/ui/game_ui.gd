extends CanvasLayer

signal save_slot_requested(slot: int)
signal load_slot_requested(slot: int)
signal load_autosave_requested
signal resume_requested

var _interaction_label: Label
var _objective_label: Label
var _toast_label: Label
var _toast_time: float = 0.0
var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _portrait_texture: TextureRect
var _expression_label: Label
var _dialogue_text: Label
var _choices_container: HBoxContainer
var _dialogue_hint: Label
var _pause_panel: PanelContainer
var _slot_labels: Array[Label] = []
var _slot_load_buttons: Array[Button] = []
var _autosave_label: Label
var _autosave_button: Button


func _ready() -> void:
	_create_hud()
	_create_dialogue_panel()
	_create_pause_panel()
	DialogueManager.line_changed.connect(_on_dialogue_line_changed)
	DialogueManager.choices_changed.connect(_on_choices_changed)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast_label.visible = false


func set_interaction_prompt(prompt: String) -> void:
	_interaction_label.visible = not prompt.is_empty() and not DialogueManager.is_active() and not GameState.is_paused
	_interaction_label.text = prompt


func refresh_objective() -> void:
	if GameState.get_flag("story_complete", false):
		_objective_label.text = "今日纪事 · 已完成\n奈莉茜已经休息，可以自由探索。"
	elif GameState.get_flag("water_brought", false):
		_objective_label.text = "照顾奈莉茜\n到床边和奈莉茜交谈。"
	elif GameState.get_flag("promised_water", false):
		_objective_label.text = "照顾奈莉茜\n调查床头柜上的温水杯。"
	else:
		_objective_label.text = "今日纪事 · 今天也要乖乖躺着\n与丽薇雅交谈，了解情况。"


func show_toast(message: String, duration: float = 2.4) -> void:
	_toast_label.text = message
	_toast_label.visible = true
	_toast_time = duration


func show_pause_menu() -> void:
	_refresh_save_slots()
	_pause_panel.visible = true


func hide_pause_menu() -> void:
	_pause_panel.visible = false


func is_pause_menu_open() -> bool:
	return _pause_panel.visible


func refresh_save_slots() -> void:
	_refresh_save_slots()


func _create_hud() -> void:
	var help_panel := PanelContainer.new()
	help_panel.position = Vector2(22, 22)
	help_panel.custom_minimum_size = Vector2(360, 86)
	help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.12, 0.17, 0.88)))
	add_child(help_panel)

	var help_margin := MarginContainer.new()
	_set_margins(help_margin, 14, 10, 14, 10)
	help_panel.add_child(help_margin)

	var help_label := Label.new()
	help_label.text = "P0 测试地图  /  诺娅   ·   F1 返回测试大厅\nWASD 移动   E 交互/继续   1-3 选项   Esc 菜单   F5/F9 存读档"
	help_label.add_theme_font_size_override("font_size", 14)
	help_label.add_theme_color_override("font_color", Color("#f8f0e8"))
	help_margin.add_child(help_label)

	var objective_panel := PanelContainer.new()
	objective_panel.position = Vector2(868, 22)
	objective_panel.custom_minimum_size = Vector2(390, 78)
	objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#424459")))
	add_child(objective_panel)
	_objective_label = Label.new()
	_objective_label.add_theme_font_size_override("font_size", 16)
	objective_panel.add_child(_objective_label)
	GameState.flag_changed.connect(func(_key: String, _value: Variant) -> void: refresh_objective())
	refresh_objective()

	_interaction_label = Label.new()
	_interaction_label.position = Vector2(24, 656)
	_interaction_label.add_theme_font_size_override("font_size", 19)
	_interaction_label.add_theme_color_override("font_color", Color("#fff6d9"))
	_interaction_label.add_theme_color_override("font_shadow_color", Color(0.1, 0.08, 0.1, 0.9))
	_interaction_label.add_theme_constant_override("shadow_offset_x", 2)
	_interaction_label.add_theme_constant_override("shadow_offset_y", 2)
	_interaction_label.visible = false
	add_child(_interaction_label)

	_toast_label = Label.new()
	_toast_label.position = Vector2(450, 24)
	_toast_label.size = Vector2(380, 42)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 17)
	_toast_label.add_theme_color_override("font_color", Color("#fff2d6"))
	_toast_label.visible = false
	add_child(_toast_label)


func _create_dialogue_panel() -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.position = Vector2(36, 480)
	_dialogue_panel.size = Vector2(1208, 212)
	_dialogue_panel.visible = false
	_dialogue_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.105, 0.16, 0.96)))
	add_child(_dialogue_panel)

	var outer_margin := MarginContainer.new()
	_set_margins(outer_margin, 16, 12, 16, 12)
	_dialogue_panel.add_child(outer_margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	outer_margin.add_child(row)

	var portrait_panel := PanelContainer.new()
	portrait_panel.custom_minimum_size = Vector2(152, 152)
	portrait_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#76617f")))
	row.add_child(portrait_panel)

	var portrait_content := VBoxContainer.new()
	portrait_content.alignment = BoxContainer.ALIGNMENT_CENTER
	portrait_content.add_theme_constant_override("separation", 2)
	portrait_panel.add_child(portrait_content)

	_portrait_texture = TextureRect.new()
	_portrait_texture.custom_minimum_size = Vector2(132, 132)
	_portrait_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_content.add_child(_portrait_texture)

	_expression_label = Label.new()
	_expression_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_expression_label.add_theme_font_size_override("font_size", 12)
	_expression_label.add_theme_color_override("font_color", Color("#fff2e9"))
	portrait_content.add_child(_expression_label)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 5)
	row.add_child(content)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 19)
	_speaker_label.add_theme_color_override("font_color", Color("#f0d3ec"))
	content.add_child(_speaker_label)

	_dialogue_text = Label.new()
	_dialogue_text.custom_minimum_size = Vector2(800, 70)
	_dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_text.add_theme_font_size_override("font_size", 18)
	_dialogue_text.add_theme_color_override("font_color", Color("#fffaf4"))
	content.add_child(_dialogue_text)

	_choices_container = HBoxContainer.new()
	_choices_container.add_theme_constant_override("separation", 10)
	content.add_child(_choices_container)

	_dialogue_hint = Label.new()
	_dialogue_hint.text = "E / Enter  继续"
	_dialogue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dialogue_hint.add_theme_font_size_override("font_size", 12)
	_dialogue_hint.add_theme_color_override("font_color", Color("#c9bccc"))
	content.add_child(_dialogue_hint)


func _create_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.position = Vector2(370, 110)
	_pause_panel.size = Vector2(540, 500)
	_pause_panel.visible = false
	_pause_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.12, 0.17, 0.98)))
	add_child(_pause_panel)

	var margin := MarginContainer.new()
	_set_margins(margin, 24, 20, 24, 20)
	_pause_panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	var title := Label.new()
	title.text = "游戏菜单"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#f6e4f2"))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "手动存档 · 读取进度"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color("#d0c3d2"))
	content.add_child(subtitle)

	for slot in range(1, 4):
		var slot_row := HBoxContainer.new()
		slot_row.add_theme_constant_override("separation", 8)
		content.add_child(slot_row)

		var info := Label.new()
		info.custom_minimum_size = Vector2(235, 46)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		info.add_theme_font_size_override("font_size", 13)
		info.add_theme_color_override("font_color", Color("#f7efe8"))
		slot_row.add_child(info)
		_slot_labels.append(info)

		var save_button := Button.new()
		save_button.text = "保存"
		save_button.custom_minimum_size = Vector2(82, 40)
		save_button.pressed.connect(_on_save_button_pressed.bind(slot))
		slot_row.add_child(save_button)

		var load_button := Button.new()
		load_button.text = "读取"
		load_button.custom_minimum_size = Vector2(82, 40)
		load_button.pressed.connect(_on_load_button_pressed.bind(slot))
		slot_row.add_child(load_button)
		_slot_load_buttons.append(load_button)

	_autosave_label = Label.new()
	_autosave_label.add_theme_font_size_override("font_size", 12)
	_autosave_label.add_theme_color_override("font_color", Color("#c9bccc"))
	content.add_child(_autosave_label)

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(button_row)

	_autosave_button = Button.new()
	_autosave_button.text = "读取自动存档"
	_autosave_button.custom_minimum_size = Vector2(150, 42)
	_autosave_button.pressed.connect(func() -> void: load_autosave_requested.emit())
	button_row.add_child(_autosave_button)

	var resume_button := Button.new()
	resume_button.text = "继续游戏"
	resume_button.custom_minimum_size = Vector2(150, 42)
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	button_row.add_child(resume_button)


func _on_dialogue_line_changed(line: Dictionary) -> void:
	_dialogue_panel.visible = true
	_speaker_label.text = str(line.get("speaker", ""))
	_dialogue_text.text = str(line.get("text", ""))
	var portrait_id: String = str(line.get("portrait", ""))
	var portrait_paths := {
		"livia": "res://assets/portraits/livia.jpg",
		"nerisya": "res://assets/portraits/nerisya.jpg",
		"noa": "res://assets/portraits/noa.jpg"
	}
	var portrait_path: String = portrait_paths.get(portrait_id, "")
	_portrait_texture.texture = load(portrait_path) if not portrait_path.is_empty() else null
	var expression_names := {
		"concerned": "担心",
		"gentle": "温柔",
		"smile": "微笑",
		"tired": "疲惫",
		"neutral": "平静"
	}
	_expression_label.text = expression_names.get(str(line.get("expression", "")), "")
	_dialogue_hint.visible = line.get("choices", []).is_empty()


func _on_choices_changed(choices: Array) -> void:
	for child in _choices_container.get_children():
		_choices_container.remove_child(child)
		child.queue_free()

	for index in range(choices.size()):
		var choice: Dictionary = choices[index]
		var button := Button.new()
		button.text = "%d. %s" % [index + 1, str(choice.get("text", "继续"))]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 38)
		button.pressed.connect(_on_choice_pressed.bind(index))
		_choices_container.add_child(button)

	_dialogue_hint.visible = choices.is_empty() and DialogueManager.is_active()


func _on_choice_pressed(index: int) -> void:
	DialogueManager.choose_choice(index)


func _on_dialogue_finished() -> void:
	_dialogue_panel.visible = false
	for child in _choices_container.get_children():
		child.queue_free()


func _on_save_button_pressed(slot: int) -> void:
	save_slot_requested.emit(slot)


func _on_load_button_pressed(slot: int) -> void:
	load_slot_requested.emit(slot)


func _refresh_save_slots() -> void:
	for index in range(_slot_labels.size()):
		var slot := index + 1
		var summary := SaveManager.get_slot_summary(slot)
		if summary.get("has_save", false):
			_slot_labels[index].text = "存档 %d · %s\n%s" % [
				slot,
				str(summary.get("map_id", "未知地点")),
				str(summary.get("saved_at", ""))
			]
			_slot_load_buttons[index].disabled = false
		else:
			_slot_labels[index].text = "存档 %d · 空" % slot
			_slot_load_buttons[index].disabled = true

	var autosave := SaveManager.get_autosave_summary()
	if autosave.get("has_save", false):
		_autosave_label.text = "自动存档：%s · %s" % [
			str(autosave.get("map_id", "未知地点")),
			str(autosave.get("saved_at", ""))
		]
	else:
		_autosave_label.text = "自动存档：暂无"
		_autosave_button.disabled = true
		return
	_autosave_button.disabled = false


func _make_panel_style(background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color(0.75, 0.66, 0.78, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _set_margins(container: MarginContainer, left: int, top: int, right: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)
