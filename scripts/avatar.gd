extends Node2D

const Sheets = preload("res://scripts/sprite_library.gd")

var member: Dictionary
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

func present(action: StringName, direction: Vector2, delta: float) -> void:
	if direction.length_squared() > 0.001:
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
	sprite.visible = using_sheet
	if using_sheet:
		if sprite.animation != clip or (not sprite.is_playing() and sprite.frame == 0):
			sprite.play(clip)
	else:
		walking = action in [&"walk", &"crawl", &"run"]
		stride = stride + delta * 15.0 if walking else 0.0
	queue_redraw()

func restart_clip() -> void:
	sprite.stop()

func _draw() -> void:
	if member.is_empty() or using_sheet:
		return
	draw_set_transform(Vector2(0, 4), 0, Vector2(1.0, 0.43))
	draw_circle(Vector2.ZERO, 16, Color("#263b36a0"), true, -1, true)
	var color: Color = member.color
	var ink := Color("#27343b")
	var bob := -absf(sin(stride)) * 4.0
	draw_set_transform(Vector2(0, bob - 10), 0, Vector2(heading, 1))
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
