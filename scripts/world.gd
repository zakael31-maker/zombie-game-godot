extends Node2D

const TrailMap = preload("res://scripts/trail_map.gd")
const Player = preload("res://scenes/player.tscn")
const Joystick = preload("res://scripts/joystick.gd")
const Roster = preload("res://scripts/roster.gd")

var member := Roster.get_member(0)
var player: CharacterBody2D
var region: Label
@onready var hud: Control = $Hud/Overlay

func _ready() -> void:
	var stick := Joystick.new()
	hud.add_child(stick)
	stick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	stick.offset_left = 24
	stick.offset_right = 172
	stick.offset_top = -174
	stick.offset_bottom = -26
	var identity := Label.new()
	style_label(identity)
	identity.position = Vector2(24, 20)
	identity.text = "%s  /  %s" % [member.name, Roster.RACES[member.race]]
	hud.add_child(identity)
	region = Label.new()
	style_label(region)
	hud.add_child(region)
	region.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	region.offset_left = -108
	region.offset_right = 108
	region.offset_top = 20
	region.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := Button.new()
	back.text = "Characters"
	back.add_theme_font_size_override("font_size", 18)
	hud.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -159
	back.offset_right = -24
	back.offset_top = 20
	back.offset_bottom = 65
	back.pressed.connect(return_to_select)
	if not OS.has_feature("mobile"):
		var hint := Label.new()
		style_label(hint)
		hint.text = "Move with WASD or arrow keys"
		hud.add_child(hint)
		hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		hint.offset_left = -332
		hint.offset_right = -24
		hint.offset_top = -66
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player = Player.instantiate()
	player.position = TrailMap.SPAWN
	player.member = member
	player.stick = stick
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(TrailMap.BOUNDS.end.x)
	camera.limit_bottom = int(TrailMap.BOUNDS.end.y)
	add_child(player)
	camera.reset_smoothing()
	update_region()

func _process(_delta: float) -> void:
	update_region()

func update_region() -> void:
	region.text = "Lantern Village" if player.position.x >= 1190 else "Fernwood"

func style_label(label: Label) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("#f1f4db"))
	var box := Roster.panel(Color("#19352ee8"), 12)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	label.add_theme_stylebox_override("normal", box)

func return_to_select() -> void:
	get_tree().change_scene_to_file("res://scenes/select.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		return_to_select()
