extends Control

const Roster = preload("res://scripts/roster.gd")
const Avatar = preload("res://scenes/avatar.tscn")
const World = preload("res://scenes/world.tscn")
const INK := Color("#e8f1dc")
const MINT := Color("#bde397")

var race_buttons: Array[Button] = []
var cards: Array[Button] = []
var member_indices: Array[int] = []
var deck: HBoxContainer
var launch: Button
var race := 0
var selected := 0

func _ready() -> void:
	var frame := CenterContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.custom_minimum_size.x = 820
	layout.add_theme_constant_override("separation", 14)
	frame.add_child(layout)
	layout.add_child(make_label("LITTLE NIGHTKIN", 17, MINT))
	layout.add_child(make_label("Choose your wanderer", 42, INK))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	layout.add_child(tabs)
	for index in Roster.RACES.size():
		var tab := make_button(Roster.RACES[index], Vector2(150, 49))
		tabs.add_child(tab)
		race_buttons.append(tab)
		tab.pressed.connect(show_race.bind(index))
	deck = HBoxContainer.new()
	deck.add_theme_constant_override("separation", 12)
	layout.add_child(deck)
	launch = make_button("", Vector2(350, 54))
	launch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	launch.pressed.connect(enter_world)
	layout.add_child(launch)
	show_race(0)

func make_label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func make_button(value: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = value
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
	for i in race_buttons.size():
		mark(race_buttons[i], i == race)
	for child in deck.get_children():
		deck.remove_child(child)
		child.queue_free()
	cards.clear()
	member_indices = Roster.members_of(race)
	for member_index in member_indices:
		var member := Roster.get_member(member_index)
		var card := make_button("", Vector2(0, 188))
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
		var attributes := make_label("Speed %d   Power %d\nHealth %d" % [member.speed, member.power, member.hp], 16, Color("#c1d2be"))
		add_card_label(card, attributes, 138)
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
	launch.text = "Explore as %s  ›" % Roster.get_member(selected).name
	mark(launch, true)

func enter_world() -> void:
	# Defer swapping scenes because a button is still dispatching its signal.
	call_deferred("_open_world")

func _open_world() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	var world := World.instantiate()
	world.member = Roster.get_member(selected)
	tree.root.add_child(world)
	tree.current_scene = world
	tree.root.remove_child(self)
	queue_free()
