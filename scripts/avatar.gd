extends Node2D
## Placeholder art. Assign SpriteFrames to the child to replace it.
## Supported animations are idle and walk, authored facing right.

var member: Dictionary
var heading := 1.0
var stride := 0.0
var walking := false
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	update_motion(Vector2.ZERO, 0.0)

func configure(profile: Dictionary) -> void:
	member = profile
	queue_redraw()

func update_motion(motion: Vector2, delta: float) -> void:
	walking = motion.length_squared() > 1.0
	if absf(motion.x) > 1.0:
		heading = signf(motion.x)
	if sprite.sprite_frames:
		sprite.flip_h = heading < 0.0
		var animation := &"walk" if walking else &"idle"
		if sprite.sprite_frames.has_animation(animation) and sprite.animation != animation:
			sprite.play(animation)
		elif sprite.sprite_frames.has_animation(animation) and not sprite.is_playing():
			sprite.play(animation)
	stride = stride + delta * 15.0 if walking else 0.0
	queue_redraw()

func _draw() -> void:
	if member.is_empty():
		return
	draw_set_transform(Vector2(0, 4), 0, Vector2(1.0, 0.43))
	draw_circle(Vector2.ZERO, 16, Color("#263b36a0"), true, -1, true)
	if sprite.sprite_frames:
		return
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
