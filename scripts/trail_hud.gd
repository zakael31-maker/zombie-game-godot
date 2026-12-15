extends Control

signal exit_requested
signal journal_opened
signal save_requested

const Ui = preload("res://scripts/interface_art.gd")
const Inhabitant = preload("res://scripts/inhabitant.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Roster = preload("res://scripts/roster.gd")
const Joystick = preload("res://scripts/joystick.gd")
const ActionButton = preload("res://scripts/action_button.gd")
const Minimap = preload("res://scripts/trail_minimap.gd")
const RosterArt = preload("res://scripts/roster_art.gd")
const Avatar = preload("res://scenes/avatar.tscn")
const INK := Color("#ebedd4")
const PANEL := Color("#1b302ceb")
const EDGE := Color("#536951")
const COMBAT_BUTTON_FILL := {&"attack": Color("#3b2927"), &"bite": Color("#332c42"), &"eat": Color("#3b3226")}
const COMBAT_BUTTON_EDGE := {&"attack": Color("#b77969"), &"bite": Color("#9a84bb"), &"eat": Color("#b39661")}

var stick := Joystick.new()
var player: CharacterBody2D
var safe: Control
var portrait: TextureRect
var identity: Label
var power_text: Label
var speed_text: Label
var allies_text: Label
var health_text: Label
var health_bar: ProgressBar
var region: Label
var minimap: Control
var actions: Dictionary = {}
var touch_layout := OS.has_feature("mobile")
var combat_state: StringName = &""
var interaction_action: StringName = &""
var desktop_hints: Panel
var encounter_message: Label
var companion_count := 0
var clock := ""
var journal_shade: ColorRect
var journal: Panel
var journal_text: RichTextLabel
var journal_close: Button
var journal_save: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Ui.THEME
	safe = Control.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)
	place(safe, Vector2.ZERO, Rect2(Vector2.ZERO, size))
	safe.add_child(stick)
	place(stick, Vector2(0, 1), Rect2(20, -170, 148, 148))
	build_status()
	build_navigation()
	build_actions()
	desktop_hints = make_panel(safe, Vector2(0, 1), Rect2(20, -56, 286, 30))
	var hint := make_label(desktop_hints, Vector2.ZERO, Rect2(10, 5, 270, 20), 13)
	hint.text = "WASD 이동   L 달리기   C 자세   R 휴식"
	stick.touch_started.connect(enable_touch_layout)
	update_controls()
	build_journal()
	var message_frame := make_panel(safe, Vector2(0.5, 1), Rect2(-165, -88, 330, 62))
	encounter_message = make_label(message_frame, Vector2.ZERO, Rect2(10, 4, 310, 54), 14)
	encounter_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	encounter_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	encounter_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_encounter_message("")
	resized.connect(update_safe_area)
	update_safe_area()

func bind_player(body: CharacterBody2D) -> void:
	player = body
	minimap.player = player
	identity.text = "%s  /  %s" % [player.member.name, Roster.RACES[player.member.race]]
	var portrait_path := "res://art/characters/%s/portrait.png" % player.member.id
	if ResourceLoader.exists(portrait_path, "Texture2D"):
		portrait.texture = load(portrait_path)
	elif RosterArt.supports(player.member.id):
		portrait.texture = RosterArt.portrait(player.member.id)
	else:
		var fallback := Avatar.instantiate()
		fallback.configure(player.member)
		fallback.position = Vector2(28, 51)
		portrait.add_child(fallback)
	player.stats_changed.connect(update_stats)
	update_stats()

func update_safe_area() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var window := get_window()
		var window_rect := Rect2(Vector2(window.position), Vector2(window.size))
		var display_safe := Rect2(DisplayServer.get_display_safe_area())
		var usable := window_rect.intersection(display_safe)
		if usable.has_area() and window_rect.has_area():
			var logical_scale := size / window_rect.size
			area = Rect2((usable.position - window_rect.position) * logical_scale, usable.size * logical_scale)
	safe.position = area.position
	safe.size = area.size

func build_status() -> void:
	var panel := make_panel(safe, Vector2.ZERO, Rect2(20, 20, 265, 99))
	panel.name = "StatusFrame"
	portrait = TextureRect.new()
	portrait.name = "Portrait"
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(portrait)
	place(portrait, Vector2.ZERO, Rect2(7, 13, 56, 64))
	identity = make_label(panel, Vector2.ZERO, Rect2(72, 8, 185, 23), 17)
	add_status_icon(panel, &"heart", Vector2(72, 33))
	health_text = make_label(panel, Vector2.ZERO, Rect2(93, 31, 155, 22), 14)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.add_theme_stylebox_override("background", Roster.panel(Color("#3b4a42"), 3))
	health_bar.add_theme_stylebox_override("fill", Roster.panel(Color("#a7bf83"), 3))
	panel.add_child(health_bar)
	place(health_bar, Vector2.ZERO, Rect2(72, 56, 176, 7))
	add_status_icon(panel, &"power", Vector2(72, 71))
	add_status_icon(panel, &"speed", Vector2(122, 71))
	add_status_icon(panel, &"allies", Vector2(184, 71))
	power_text = make_label(panel, Vector2.ZERO, Rect2(89, 69, 32, 23), 12)
	speed_text = make_label(panel, Vector2.ZERO, Rect2(139, 69, 44, 23), 12)
	allies_text = make_label(panel, Vector2.ZERO, Rect2(201, 69, 60, 23), 12)

func add_status_icon(panel: Control, icon_key: StringName, at: Vector2) -> void:
	var icon := TextureRect.new()
	icon.texture = Ui.icon(icon_key)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)
	place(icon, Vector2.ZERO, Rect2(at, Vector2(16, 16)))

func build_navigation() -> void:
	var map_frame := make_panel(safe, Vector2(1, 0), Rect2(-196, 20, 176, 114))
	minimap = Minimap.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(minimap)
	place(minimap, Vector2.ZERO, Rect2(3, 3, 170, 98))
	region = make_label(map_frame, Vector2.ZERO, Rect2(0, 92, 176, 19), 13)
	region.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := make_button("캐릭터", false, &"characters")
	safe.add_child(back)
	place(back, Vector2(0.5, 0), Rect2(-69, 20, 138, 44))
	back.pressed.connect(func() -> void: exit_requested.emit())

func build_actions() -> void:
	var controls := [
		[&"attack", "공격", "J", Rect2(-279, -154, 79, 62)],
		[&"bite", "물기", "K", Rect2(-190, -154, 79, 62)],
		[&"eat", "먹기", "E", Rect2(-101, -154, 79, 62)],
		[&"talk", "대화", "F", Rect2(-279, -84, 79, 62)],
		[&"run", "달리기", "L", Rect2(-222, -84, 101, 62)],
		[&"crawl", "기어가기", "C", Rect2(-116, -84, 94, 62)],
		[&"rest", "휴식", "R", Rect2(181, -75, 108, 50)],
	]
	for entry: Array in controls:
		var button := make_button(entry[1], true, entry[0])
		if COMBAT_BUTTON_FILL.has(entry[0]):
			var fill: Color = COMBAT_BUTTON_FILL[entry[0]]
			var edge: Color = COMBAT_BUTTON_EDGE[entry[0]]
			button.add_theme_stylebox_override("normal", Roster.panel(fill, 12, edge))
			button.add_theme_stylebox_override("hover", Roster.panel(fill.lightened(0.13), 12, edge))
			button.add_theme_stylebox_override("pressed", Roster.panel(fill.lightened(0.19), 12, edge.lightened(0.18)))
		button.tooltip_text = entry[2]
		safe.add_child(button)
		place(button, Vector2(0, 1) if entry[0] == &"rest" else Vector2.ONE, entry[3])
		button.pressed.connect(send_action.bind(entry[0]))
		actions[entry[0]] = button

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		enable_touch_layout()

func enable_touch_layout() -> void:
	if not touch_layout and is_instance_valid(desktop_hints):
		touch_layout = true
		update_controls()

func set_action_context(combat: StringName, interaction: StringName) -> void:
	if combat_state == combat and interaction_action == interaction:
		return
	combat_state = combat
	interaction_action = interaction
	update_controls()

func update_controls() -> void:
	stick.visible = touch_layout
	desktop_hints.visible = not touch_layout
	for action: StringName in [&"run", &"crawl", &"rest"]:
		actions[action].visible = touch_layout
	var bottom := -154 if touch_layout else -81
	place(actions[&"attack"], Vector2.ONE, Rect2(-110, bottom, 88, 54))
	place(actions[&"bite"], Vector2.ONE, Rect2(-203, bottom, 88, 54))
	place(actions[&"eat"], Vector2.ONE, Rect2(-110, bottom, 88, 54))
	place(actions[&"talk"], Vector2.ONE, Rect2(-234, bottom - 62, 124, 54))
	actions[&"attack"].visible = combat_state == &"active"
	actions[&"bite"].visible = combat_state == &"dazed"
	actions[&"eat"].visible = combat_state == &"dazed"
	actions[&"talk"].visible = not interaction_action.is_empty()
	actions[&"attack"].text = "공격" if touch_layout else "공격 J"
	actions[&"bite"].text = "물기" if touch_layout else "물기 K"
	actions[&"eat"].text = "먹기" if touch_layout else "먹기 E"
	var talk: Button = actions[&"talk"]
	talk.icon = Ui.icon(interaction_action)
	talk.text = Ui.action_name(interaction_action) + ("" if touch_layout else " F")

func send_action(action: StringName) -> void:
	if is_instance_valid(player):
		player.request_action(action)

func update_stats() -> void:
	health_text.text = "체력  %d / %d" % [player.health, player.max_health]
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	power_text.text = "힘 %d" % player.power
	speed_text.text = "속도 %.0f" % player.movement_speed()
	allies_text.text = "동료 %d/%d" % [companion_count, player.companion_limit()]
	actions[&"rest"].text = ["휴식", "엎드리기", "눕기", "일어서기"][player.rest_pose]
	actions[&"rest"].icon = Ui.icon([&"rest", &"crawl", &"sleep", &"rest"][player.rest_pose])
	actions[&"crawl"].text = ["기어가기", "박쥐", "늑대"][player.member.race]
	actions[&"crawl"].icon = Ui.icon([&"crawl", &"bat", &"wolf"][player.member.race])
	for action: StringName in [&"run", &"crawl", &"rest"]:
		var active: bool = player.mode == action
		var button: Button = actions[action]
		button.add_theme_stylebox_override("normal", Roster.panel(Color("#4c6040") if active else PANEL, 12, Color("#a9bf79") if active else EDGE))

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		region.text = (player.room_name if player.inside else Regions.area_name(player.position)) + "  " + clock

func set_clock(value: String) -> void:
	clock = value

func build_journal() -> void:
	var journal_button := make_button("모험 일지", false, &"journal")
	safe.add_child(journal_button)
	place(journal_button, Vector2(0.5, 0), Rect2(-69, 70, 138, 40))
	journal_button.pressed.connect(toggle_journal)
	journal_shade = ColorRect.new()
	journal_shade.color = Color("#101918a5")
	journal_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(journal_shade)
	journal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journal_shade.hide()
	journal = make_panel(self, Vector2(0.5, 0.5), Rect2(-220, -173, 440, 346))
	journal.mouse_filter = Control.MOUSE_FILTER_STOP
	var title := make_label(journal, Vector2.ZERO, Rect2(20, 12, 344, 28), 22)
	title.text = "모험 일지"
	journal_text = RichTextLabel.new()
	journal_text.add_theme_color_override("default_color", INK)
	journal_text.add_theme_font_size_override("normal_font_size", 16)
	journal.add_child(journal_text)
	place(journal_text, Vector2.ZERO, Rect2(20, 52, 400, 226))
	journal_close = make_button("닫기", false, &"close")
	journal.add_child(journal_close)
	place(journal_close, Vector2.ZERO, Rect2(349, 11, 72, 35))
	journal_close.pressed.connect(set_journal_open.bind(false))
	var characters := make_button("캐릭터", false, &"characters")
	journal.add_child(characters)
	place(characters, Vector2.ZERO, Rect2(246, 11, 95, 35))
	characters.pressed.connect(leave_journal_for_select)
	for entry: Array in [[&"fetch", "먹잇감 찾기", 20], [&"release", "동료 놓아주기", 157], [&"save", "저장", 294]]:
		var button := make_button(entry[1], false, entry[0])
		journal.add_child(button)
		place(button, Vector2.ZERO, Rect2(entry[2], 290, 126, 38))
		if entry[0] == &"save":
			journal_save = button
			button.pressed.connect(func() -> void: save_requested.emit())
		else:
			button.pressed.connect(send_journal_action.bind(entry[0]))
	journal.hide()

func toggle_journal() -> void:
	set_journal_open(not journal.visible)

func set_journal_open(value: bool) -> void:
	if journal.visible == value:
		return
	journal.visible = value
	journal_shade.visible = value
	safe.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	stick.reset_touch()
	get_tree().paused = value
	if value:
		journal_save.text = "저장"
		journal_opened.emit()
		journal_close.grab_focus()

func show_save_result(success: bool) -> void:
	if journal.visible:
		journal_save.text = "저장 완료" if success else "저장 실패"

func send_journal_action(action: StringName) -> void:
	set_journal_open(false)
	send_action(action)

func leave_journal_for_select() -> void:
	set_journal_open(false)
	exit_requested.emit()

func _exit_tree() -> void:
	if is_instance_valid(journal) and journal.visible:
		get_tree().paused = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not journal.visible:
		return
	if event.is_action_pressed("journal") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		set_journal_open(false)
	elif event.is_action_pressed("save_game"):
		get_viewport().set_input_as_handled()
		save_requested.emit()

func update_journal(eaten: Dictionary, traits: Array, seen: Dictionary, allies: Array) -> void:
	var names := PackedStringArray()
	for ally in allies:
		names.append(ally.title)
	var features := PackedStringArray()
	for key: StringName in traits:
		features.append(Ui.trait_name(key))
	var rows := PackedStringArray()
	rows.append("동료  ·  " + (", ".join(names) if not names.is_empty() else "아직 없어요"))
	rows.append("외형 특성  ·  " + (", ".join(features) if not features.is_empty() else "아직 없어요"))
	rows.append("생명체 도감  ·  %d/%d 발견" % [seen.size(), Inhabitant.DATA.size()])
	for kind: StringName in Inhabitant.DATA:
		if seen.get(kind, false) or eaten.has(kind):
			rows.append("%s   ·   먹은 횟수 %d" % [Inhabitant.DATA[kind][0], eaten.get(kind, 0)])
	var content := "\n".join(rows)
	if journal_text.text != content:
		journal_text.text = content

func set_encounter_message(message: String) -> void:
	if encounter_message.text == message and not message.is_empty():
		return
	encounter_message.text = message
	encounter_message.get_parent().visible = not message.is_empty()

func set_companion_count(value: int) -> void:
	companion_count = value
	update_stats()

func place(control: Control, anchor: Vector2, area: Rect2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = area.position.x
	control.offset_top = area.position.y
	control.offset_right = area.end.x
	control.offset_bottom = area.end.y

func make_panel(parent: Control, anchor: Vector2, area: Rect2) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Roster.panel(PANEL, 12, EDGE))
	parent.add_child(panel)
	place(panel, anchor, area)
	return panel

func make_label(parent: Control, anchor: Vector2, area: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	parent.add_child(label)
	place(label, anchor, area)
	return label

func make_button(title: String, multitouch: bool, icon_key: StringName) -> Button:
	var button: Button = ActionButton.new() if multitouch else Button.new()
	button.text = title
	button.icon = Ui.icon(icon_key)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_constant_override("icon_max_width", 25)
	button.add_theme_constant_override("h_separation", 5)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_stylebox_override("normal", Roster.panel(PANEL, 12, EDGE))
	button.add_theme_stylebox_override("hover", Roster.panel(Color("#365047"), 12, EDGE))
	button.add_theme_stylebox_override("pressed", Roster.panel(Color("#4c6040"), 12, Color("#a9bf79")))
	button.add_theme_stylebox_override("focus", Roster.panel(Color.TRANSPARENT, 12, Color("#e2cf97")))
	return button
