extends Control

const Ui = preload("res://scripts/interface_art.gd")
const Roster = preload("res://scripts/roster.gd")
const SaveData = preload("res://scripts/run_save.gd")
const Avatar = preload("res://scenes/avatar.tscn")
const WORLD_PATH := "res://scenes/world.tscn"
const TITLE_ART := preload("res://art/ui/title_forest.webp")
const INK := Color("#e8f1dc")
const MINT := Color("#bde397")

var race_buttons: Array[Button] = []
var cards: Array[Button] = []
var member_indices: Array[int] = []
var deck: HBoxContainer
var launch: Button
var race := -1
var featured_tab: Button
var selected := 0
var saved: Dictionary
var resume: Button
var loading_layer: ColorRect
var loading_bar: ProgressBar
var loading_label: Label
var opening_profile: Dictionary

func _ready() -> void:
	theme = Ui.THEME
	var backdrop := TextureRect.new()
	backdrop.texture = TITLE_ART
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#10191755")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := CenterContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.custom_minimum_size.x = 820
	layout.add_theme_constant_override("separation", 14)
	frame.add_child(layout)
	layout.add_child(make_label("밤의 작은 친구들", 43, INK))
	layout.add_child(make_label("캐릭터 선택", 17, MINT))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	layout.add_child(tabs)
	featured_tab = make_button("추천", Vector2(150, 49), &"heart")
	tabs.add_child(featured_tab)
	featured_tab.pressed.connect(show_race.bind(-1))
	for index in Roster.RACES.size():
		var tab := make_button(Roster.RACES[index], Vector2(150, 49), [&"characters", &"bat", &"wolf"][index])
		tabs.add_child(tab)
		race_buttons.append(tab)
		tab.pressed.connect(show_race.bind(index))
	deck = HBoxContainer.new()
	deck.alignment = BoxContainer.ALIGNMENT_CENTER
	deck.add_theme_constant_override("separation", 12)
	layout.add_child(deck)
	launch = make_button("", Vector2(350, 54), &"enter")
	launch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	launch.pressed.connect(enter_world)
	layout.add_child(launch)
	saved = SaveData.load_run()
	if not saved.is_empty():
		var previous := Roster.by_id(str(saved.player.get("id", "")))
		resume = make_button("%s 이어하기" % previous.name, Vector2(350, 48), &"save")
		resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		layout.add_child(resume)
		resume.pressed.connect(func() -> void: _open_world.call_deferred(previous))
	show_race(-1)
	build_loading_layer()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and opening_profile.is_empty():
		get_tree().quit()

func make_label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func make_button(value: String, minimum: Vector2, icon_key: StringName = &"") -> Button:
	var button := Button.new()
	button.text = value
	button.icon = Ui.icon(icon_key)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_constant_override("icon_max_width", 25)
	button.add_theme_constant_override("h_separation", 8)
	button.custom_minimum_size = minimum
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_focus_color", INK)
	button.add_theme_stylebox_override("hover", Roster.panel(Color("#344c46"), 15, MINT))
	button.add_theme_stylebox_override("pressed", Roster.panel(Color("#455e4d"), 15, MINT))
	button.add_theme_stylebox_override("focus", Roster.panel(Color.TRANSPARENT, 15, Color("#fff0a8")))
	mark(button, false)
	return button

func mark(button: Button, active: bool) -> void:
	var border := MINT if active else Color("#435c52")
	var fill := Color("#344c46") if active else Color("#233732")
	button.add_theme_stylebox_override("normal", Roster.panel(fill, 15, border))

func show_race(index: int) -> void:
	race = index
	mark(featured_tab, race == -1)
	for i in race_buttons.size():
		mark(race_buttons[i], i == race)
	for child in deck.get_children():
		deck.remove_child(child)
		child.queue_free()
	cards.clear()
	member_indices = Roster.members_of(race) if race >= 0 else Roster.featured_members()
	for member_index in member_indices:
		var member := Roster.get_member(member_index)
		var featured := race == -1
		var card := make_button("", Vector2(244, 208) if featured else Vector2(0, 188))
		if not featured:
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.tooltip_text = member.name
		card.pressed.connect(select_member.bind(member_index))
		deck.add_child(card)
		cards.append(card)
		var portrait_center := Node2D.new()
		card.add_child(portrait_center)
		var portrait := Avatar.instantiate()
		portrait.scale = Vector2(1.6, 1.6)
		portrait.configure(member)
		portrait_center.add_child(portrait)
		card.resized.connect(place_portrait.bind(card, portrait_center))
		place_portrait(card, portrait_center)
		var name_label := make_label(member.name, 23, INK)
		add_card_label(card, name_label, 105)
		var attributes := make_label("이동속도 %d   힘 %d\n체력 %d" % [member.speed, member.power, member.hp], 16, Color("#c1d2be"))
		add_card_label(card, attributes, 153 if featured else 138)
		if featured:
			var role := "좀비 · 튼튼한 방랑자" if member.id == "rot" else "뱀파이어 · 날쌘 박쥐 변신"
			add_card_label(card, make_label(role, 15, Color("#c5a987")), 131)
	select_member(selected if selected in member_indices else member_indices[0])

func place_portrait(card: Button, portrait: Node2D) -> void:
	portrait.position = Vector2(card.size.x * 0.5, 92)

func add_card_label(card: Button, label: Label, top: float) -> void:
	card.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

func select_member(index: int) -> void:
	selected = index
	for slot in cards.size():
		mark(cards[slot], member_indices[slot] == selected)
	launch.text = ("%s · 시작하기" if saved.is_empty() else "%s · 이어가기") % Roster.get_member(selected).name
	mark(launch, true)

func enter_world() -> void:
	# Defer swapping scenes because a button is still dispatching its signal.
	_open_world.call_deferred(Roster.get_member(selected))

func build_loading_layer() -> void:
	loading_layer = ColorRect.new()
	loading_layer.color = Color("#111f1de8")
	add_child(loading_layer)
	loading_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	loading_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 320
	stack.add_theme_constant_override("separation", 18)
	center.add_child(stack)
	loading_label = make_label("모험을 준비하는 중", 24, INK)
	stack.add_child(loading_label)
	loading_bar = ProgressBar.new()
	loading_bar.show_percentage = false
	loading_bar.custom_minimum_size.y = 12
	loading_bar.max_value = 1.0
	loading_bar.add_theme_stylebox_override("background", Roster.panel(Color("#253934"), 5, Color("#485d51")))
	loading_bar.add_theme_stylebox_override("fill", Roster.panel(MINT, 5, MINT))
	stack.add_child(loading_bar)
	loading_layer.hide()

func _open_world(profile: Dictionary) -> void:
	if not is_inside_tree() or not opening_profile.is_empty():
		return
	opening_profile = profile
	launch.disabled = true
	if is_instance_valid(resume):
		resume.disabled = true
	loading_label.text = "%s와 모험을 준비하는 중" % profile.name
	loading_bar.value = 0.0
	loading_layer.show()
	# Draw the loading screen before reading resources and building the outdoor map.
	await get_tree().process_frame
	await get_tree().process_frame
	var scene := load(WORLD_PATH) as PackedScene
	if not scene:
		show_load_error()
		return
	loading_bar.value = 0.5
	await get_tree().process_frame
	var world := scene.instantiate()
	world.member = opening_profile
	world.restore = saved
	world.persist = true
	loading_bar.value = 0.75
	await get_tree().process_frame
	swap_world(world)

func show_load_error() -> void:
	opening_profile.clear()
	loading_layer.hide()
	launch.disabled = false
	launch.text = "불러오지 못했어요 · 다시 시도"
	if is_instance_valid(resume):
		resume.disabled = false

func swap_world(world: Node) -> void:
	var tree := get_tree()
	tree.root.add_child(world)
	tree.current_scene = world
	tree.root.remove_child(self)
	queue_free()
