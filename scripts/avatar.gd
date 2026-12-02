extends Node2D

const HorseArt = preload("res://scripts/horse_art.gd")
const Sheets = preload("res://scripts/sprite_library.gd")
const TURN_MARGIN := PI / 8.0 + PI / 36.0
const GAITS := [&"walk", &"run", &"crawl"]

var member: Dictionary
var traits: Array[StringName] = []
var form: StringName = &""
var rest_pose := 0
var mounted := false
var gesture_time := 0.0
var previous_gesture: StringName = &""
var wing_time := 0.0
var heading := 1.0
var stride := 0.0
var facing := 0
var walking := false
var using_sheet := false
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	load_member_art()

func configure(profile: Dictionary) -> void:
	member = profile
	if is_node_ready():
		load_member_art()

func load_member_art() -> void:
	if not member.is_empty():
		sprite.sprite_frames = Sheets.get_frames(member.id)
	present(&"idle", Vector2.ZERO, 0.0)

func present(action: StringName, direction: Vector2, delta: float, pace := 1.0) -> void:
	if direction.length_squared() > 0.001:
		var previous_direction := Vector2.DOWN.rotated(facing * PI / 4.0)
		if absf(previous_direction.angle_to(direction)) > TURN_MARGIN:
			facing = Sheets.facing_from_vector(direction)
		if absf(direction.x) > 0.001:
			heading = signf(direction.x)
	var clip := Sheets.key(action, facing)
	if sprite.sprite_frames and not sprite.sprite_frames.has_animation(clip):
		if action == &"run":
			clip = Sheets.key(&"walk", facing)
		if not sprite.sprite_frames.has_animation(clip):
			clip = Sheets.key(&"idle", facing)
	using_sheet = sprite.sprite_frames != null and sprite.sprite_frames.has_animation(clip)
	sprite.visible = using_sheet and form == &""
	if action != previous_gesture:
		gesture_time = 0.0
		previous_gesture = action
	gesture_time += delta
	var lunge := Vector2.ZERO
	if (action == &"attack" or action == &"eat") and gesture_time < 0.25:
		lunge = Vector2.DOWN.rotated(facing * PI / 4.0) * sin(gesture_time / 0.25 * PI) * 5.0
	sprite.position = Vector2(0, -73.0 if mounted else -56.0) + lunge
	wing_time = fposmod(wing_time + delta * 15.0, TAU)
	if using_sheet:
		var resolution := sprite.sprite_frames.get_frame_texture(clip, 0).get_width() / float(Sheets.CELL.x)
		var display_scale := Vector2.ONE / resolution
		if sprite.scale != display_scale:
			sprite.scale = display_scale
			sprite.offset = Vector2(-32, 0) * resolution
		var moving_clip := clip.get_slice("_", 0) in GAITS
		var rate := clampf(pace, 0.1, 1.45) if moving_clip else 1.0
		if sprite.animation != clip:
			var previous_clip := sprite.animation
			var phase := 0.0
			if moving_clip and previous_clip.get_slice("_", 0) in GAITS and sprite.sprite_frames.has_animation(previous_clip):
				phase = (sprite.frame + sprite.frame_progress) / sprite.sprite_frames.get_frame_count(previous_clip)
			sprite.play(clip)
			var frame_position := phase * sprite.sprite_frames.get_frame_count(clip)
			sprite.set_frame_and_progress(floori(frame_position), fposmod(frame_position, 1.0))
		elif not sprite.is_playing() and sprite.frame == 0:
			sprite.play(clip)
		sprite.speed_scale = rate
	else:
		walking = action in GAITS
		stride = stride + delta * 15.0 if walking else 0.0
	queue_redraw()

func restart_clip() -> void:
	gesture_time = 0.0
	sprite.stop()

func _draw() -> void:
	if member.is_empty():
		return
	if form != &"":
		draw_form()
		return
	if mounted:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(heading, 1.0))
		HorseArt.draw_on(self, wing_time if action_moving() else 0.0)
		draw_set_transform(Vector2(0, -17))
	draw_traits()
	if using_sheet:
		if sprite.scale.x < 1.0:
			draw_set_transform(Vector2(0, 1), 0, Vector2(1.0, 0.33))
			draw_circle(Vector2.ZERO, 11, Color("#18242180"), true, -1, true)
		return
	draw_set_transform(Vector2(0, 4), 0, Vector2(1.0, 0.43))
	draw_circle(Vector2.ZERO, 16, Color("#263b36a0"), true, -1, true)
	var color: Color = member.color
	var ink := Color("#27343b")
	var bob := -absf(sin(stride)) * 4.0
	var posture := 1.0 - rest_pose * 0.14
	draw_set_transform(Vector2(0, bob - 10 * posture - (17 if mounted else 0)), 0, Vector2(heading, posture))
	for side in [-1, 1]:
		draw_circle(Vector2(side * 7, 12 + side * sin(stride) * 2), 4.5, ink, true, -1, true)
	draw_circle(Vector2(0, 3), 12, color.darkened(0.28), true, -1, true)
	match member.race:
		1:
			draw_colored_polygon(PackedVector2Array([Vector2(-19, 10), Vector2(0, -9), Vector2(18, 10), Vector2(0, 14)]), Color("#714768"))
		2:
			for side in [-1, 1]:
				draw_colored_polygon(PackedVector2Array([Vector2(side * 4, -12), Vector2(side * 14, -23), Vector2(side * 15, -7)]), color.darkened(0.15))
	draw_circle(Vector2(0, -5), 14, color, true, -1, true)
	if member.race == 0:
		draw_line(Vector2(0, -17), Vector2(2, -25), Color("#446847"), 2, true)
		draw_circle(Vector2(5, -24), 4, Color("#e6e68c"), true, -1, true)
	elif member.race == 1:
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -13), Vector2(1, -19), Vector2(12, -13), Vector2(4, -9), Vector2(-2, -15)]), ink)
	draw_circle(Vector2(-3, -6), 1.8, ink, true, -1, true)
	draw_circle(Vector2(7, -6), 1.8, ink, true, -1, true)
	draw_arc(Vector2(2, -2), 3, 0, PI, 12, ink, 1.2, true)

func action_moving() -> bool:
	return sprite.animation.begins_with("walk") or sprite.animation.begins_with("run") if using_sheet else walking

func draw_traits() -> void:
	if &"ears" in traits or &"antlers" in traits:
		for side in [-1, 1]:
			draw_line(Vector2(side * 6, -43), Vector2(side * 11, -53), Color("#bfab83"), 2.0, true)
	if &"hat" in traits:
		draw_rect(Rect2(-8, -45, 16, 2), Color("#9e7f58"))
	if &"frog" in traits:
		draw_circle(Vector2(10, -27), 2.0, Color("#9dcc72"))
	if &"tail" in traits or &"wool" in traits or &"tusks" in traits:
		draw_circle(Vector2(-11 * heading, -14), 3.0, Color("#d9bd94"))

func draw_form() -> void:
	var coat := Color("#58536b") if form == &"bat" else Color("#a9a3ae")
	if form == &"bat":
		var flap := 6.0 * sin(wing_time)
		for side in [-1, 1]:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -22), Vector2(side * 20, -24 + flap), Vector2(side * 13, -12 + flap), Vector2(side * 7, -17)]), coat)
		draw_circle(Vector2(0, -21), 6.0, Color("#353241"))
		draw_circle(Vector2(3, -23), 1.5, Color("#f4bb87"))
	else:
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(heading, 1.0))
		draw_circle(Vector2(-2, -8), 12.0, coat.darkened(0.23))
		draw_circle(Vector2(10, -13), 8.0, coat)
		draw_colored_polygon(PackedVector2Array([Vector2(4, -17), Vector2(7, -27), Vector2(12, -18)]), coat)
		draw_line(Vector2(-9, -8), Vector2(-22, -15), coat, 5.0, true)
		for side in [-1, 1]:
			var step: float = sin(wing_time) * side * 3.0
			draw_line(Vector2(side * 7, -7), Vector2(side * 8 + step, 2), coat.darkened(0.3), 4.0, true)
