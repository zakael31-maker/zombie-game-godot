extends Control

signal exit_requested
signal journal_opened
signal save_requested

const Inhabitant = preload("res://scripts/inhabitant.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Roster = preload("res://scripts/roster.gd")
const Joystick = preload("res://scripts/joystick.gd")
const ActionButton = preload("res://scripts/action_button.gd")
const Minimap = preload("res://scripts/trail_minimap.gd")
const Avatar = preload("res://scenes/avatar.tscn")
const INK := Color("#ebedd4")
const PANEL := Color("#1b302ceb")
const EDGE := Color("#536951")

var stick := Joystick.new()
var player: CharacterBody2D
var safe: Control
var portrait: TextureRect
var identity: Label
var attributes: Label
var health_text: Label
var health_bar: ProgressBar
var region: Label
var minimap: Control
var actions: Dictionary = {}
var touch_layout := OS.has_feature("mobile")
var combat_state: StringName = &""
var interaction_text := ""
var desktop_hints: Panel
var encounter_message: Label
var companion_count := 0
var clock := ""
var journal: Panel
var journal_text: RichTextLabel

func _ready() -> void:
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
	hint.text = "WASD Move   L Run   C Form   R Rest"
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
	health_text = make_label(panel, Vector2.ZERO, Rect2(72, 33, 185, 19), 14)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.add_theme_stylebox_override("background", Roster.panel(Color("#3b4a42"), 3))
	health_bar.add_theme_stylebox_override("fill", Roster.panel(Color("#a7bf83"), 3))
	panel.add_child(health_bar)
	place(health_bar, Vector2.ZERO, Rect2(72, 56, 176, 7))
	attributes = make_label(panel, Vector2.ZERO, Rect2(72, 70, 185, 18), 14)

func build_navigation() -> void:
	var map_frame := make_panel(safe, Vector2(1, 0), Rect2(-196, 20, 176, 114))
	minimap = Minimap.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(minimap)
	place(minimap, Vector2.ZERO, Rect2(3, 3, 170, 98))
	region = make_label(map_frame, Vector2.ZERO, Rect2(0, 92, 176, 19), 13)
	region.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := make_button("Characters", false)
	safe.add_child(back)
	place(back, Vector2(0.5, 0), Rect2(-69, 20, 138, 44))
	back.pressed.connect(func() -> void: exit_requested.emit())

func build_actions() -> void:
	var controls := [
		[&"attack", "Attack", "J", Rect2(-279, -154, 79, 62)],
		[&"bite", "Bite", "K", Rect2(-190, -154, 79, 62)],
		[&"eat", "Eat", "E", Rect2(-101, -154, 79, 62)],
		[&"talk", "Talk", "F", Rect2(-279, -84, 79, 62)],
		[&"run", "Run", "L", Rect2(-190, -84, 79, 62)],
		[&"crawl", "Crawl", "C", Rect2(-101, -84, 79, 62)],
		[&"rest", "Rest", "R", Rect2(181, -75, 74, 50)],
	]
	for entry: Array in controls:
		var button := make_button(entry[1], true)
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

func set_action_context(combat: StringName, interaction: String) -> void:
	if combat_state == combat and interaction_text == interaction:
		return
	combat_state = combat
	interaction_text = interaction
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
	place(actions[&"talk"], Vector2.ONE, Rect2(-205, bottom - 62, 110, 54))
	actions[&"attack"].visible = combat_state == &"active"
	actions[&"bite"].visible = combat_state == &"dazed"
	actions[&"eat"].visible = combat_state == &"dazed"
	actions[&"talk"].visible = not interaction_text.is_empty()
	actions[&"attack"].text = "Attack" if touch_layout else "Attack · J"
	actions[&"bite"].text = "Bite" if touch_layout else "Bite · K"
	actions[&"eat"].text = "Eat" if touch_layout else "Eat · E"
	actions[&"talk"].text = interaction_text if touch_layout else interaction_text + " · F"

func send_action(action: StringName) -> void:
	if is_instance_valid(player):
		player.request_action(action)

func update_stats() -> void:
	health_text.text = "HP  %d / %d" % [player.health, player.max_health]
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	attributes.text = "PWR %d   SPD %.0f   Allies %d/%d" % [player.power, player.movement_speed(), companion_count, player.companion_limit()]
	actions[&"rest"].text = ["Rest", "Sit", "Prone", "Lie"][player.rest_pose]
	actions[&"crawl"].text = ["Crawl", "Bat", "Wolf"][player.member.race]
	for action: StringName in [&"run", &"crawl", &"rest"]:
		var active: bool = player.mode == action
		var button: Button = actions[action]
		button.add_theme_stylebox_override("normal", Roster.panel(Color("#4c6040") if active else PANEL, 12, Color("#a9bf79") if active else EDGE))

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		region.text = ("Cottage" if player.inside else Regions.area_name(player.position)) + "  " + clock

func set_clock(value: String) -> void:
	clock = value

func build_journal() -> void:
	var journal_button := make_button("Journal", false)
	safe.add_child(journal_button)
	place(journal_button, Vector2(0.5, 0), Rect2(-69, 70, 138, 40))
	journal_button.pressed.connect(toggle_journal)
	journal = make_panel(self, Vector2(0.5, 0.5), Rect2(-220, -173, 440, 346))
	journal.mouse_filter = Control.MOUSE_FILTER_STOP
	var title := make_label(journal, Vector2.ZERO, Rect2(20, 12, 344, 28), 22)
	title.text = "Wanderer's Journal"
	journal_text = RichTextLabel.new()
	journal_text.add_theme_color_override("default_color", INK)
	journal_text.add_theme_font_size_override("normal_font_size", 16)
	journal.add_child(journal_text)
	place(journal_text, Vector2.ZERO, Rect2(20, 52, 400, 226))
	var close := make_button("Close", false)
	journal.add_child(close)
	place(close, Vector2.ZERO, Rect2(349, 11, 72, 35))
	close.pressed.connect(journal.hide)
	for entry: Array in [[&"fetch", "Fetch prey", 20], [&"release", "Release last", 157], [&"save", "Save", 294]]:
		var button := make_button(entry[1], false)
		journal.add_child(button)
		place(button, Vector2.ZERO, Rect2(entry[2], 290, 126, 38))
		if entry[0] == &"save":
			button.pressed.connect(func() -> void: save_requested.emit())
		else:
			button.pressed.connect(send_action.bind(entry[0]))
	journal.hide()

func toggle_journal() -> void:
	journal.visible = not journal.visible
	if journal.visible:
		journal_opened.emit()

func update_journal(eaten: Dictionary, traits: Array, seen: Dictionary, allies: Array) -> void:
	var names := PackedStringArray()
	for ally in allies:
		names.append(ally.title)
	var traits_text := ", ".join(PackedStringArray(traits)) if not traits.is_empty() else "None yet"
	var rows := PackedStringArray()
	rows.append("Companions: " + (", ".join(names) if not names.is_empty() else "None yet"))
	rows.append("Traits: " + traits_text.capitalize())
	rows.append("Field guide · %d / %d discovered" % [seen.size(), Inhabitant.DATA.size()])
	for kind: StringName in Inhabitant.DATA:
		if seen.get(kind, false) or eaten.has(kind):
			rows.append("%s   ·   %d eaten" % [Inhabitant.DATA[kind][0], eaten.get(kind, 0)])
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

func make_button(title: String, multitouch: bool) -> Button:
	var button: Button = ActionButton.new() if multitouch else Button.new()
	button.text = title
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_stylebox_override("normal", Roster.panel(PANEL, 12, EDGE))
	button.add_theme_stylebox_override("hover", Roster.panel(Color("#365047"), 12, EDGE))
	button.add_theme_stylebox_override("pressed", Roster.panel(Color("#4c6040"), 12, Color("#a9bf79")))
	button.add_theme_stylebox_override("focus", Roster.panel(Color.TRANSPARENT, 12, Color("#e2cf97")))
	return button
