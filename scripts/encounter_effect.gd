extends Node2D

const AUDIO := {
	&"hit": preload("res://art/audio/tap.wav"),
	&"join": preload("res://art/audio/join.wav"),
	&"meal": preload("res://art/audio/meal.wav"),
}
const COLORS := {&"hit": Color("#ffe0a2"), &"join": Color("#d8ffc2"), &"meal": Color("#f7c28d")}

var cue: StringName
var direction := Vector2.ZERO
var elapsed := 0.0
var duration := 0.42

func _ready() -> void:
	z_index = 2
	if cue == &"hit":
		duration = 0.21
	if DisplayServer.get_name() == "headless":
		return
	var audio := AudioStreamPlayer2D.new()
	audio.stream = AUDIO[cue]
	audio.max_distance = 950.0
	add_child(audio)
	audio.play()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var phase := elapsed / duration
	var color: Color = COLORS[cue]
	color.a = 1.0 - phase
	if cue == &"hit":
		var center := Vector2(0, -18)
		var aim := direction.angle() if not direction.is_zero_approx() else -PI * 0.5
		var length := lerpf(0.0, 12.0, ease(phase, 0.45))
		for index in 5:
			var ray := Vector2.from_angle(aim + (index - 2) * 0.46)
			var start := center + ray * (3.0 + length)
			draw_line(start, start + ray * lerpf(8.0, 1.0, phase), color, 2.0 if index == 2 else 1.3, true)
		if phase < 0.27:
			draw_circle(center, lerpf(3.6, 1.0, phase / 0.27), color)

	else:
		draw_set_transform(Vector2(0, 3), 0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 11.0 + phase * 26.0, 0.0, TAU, 32, color, 2, true)
		draw_set_transform(Vector2.ZERO)
		for index in 5:
			var pos := Vector2((index - 2) * (5.0 + 4.0 * phase), -11.0 - (16.0 + index * 4.0) * phase)
			draw_line(pos - Vector2(2, 0), pos + Vector2(2, 0), color, 1.2)
			draw_line(pos - Vector2(0, 3), pos + Vector2(0, 3), color, 1.2)
