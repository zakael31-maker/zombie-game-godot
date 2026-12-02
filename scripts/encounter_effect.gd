extends Node2D

const AUDIO := {
	&"hit": preload("res://art/audio/tap.wav"),
	&"join": preload("res://art/audio/join.wav"),
	&"meal": preload("res://art/audio/meal.wav"),
}
const COLORS := {&"hit": Color("#ffe0a2"), &"join": Color("#d8ffc2"), &"meal": Color("#f7c28d")}

var cue: StringName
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
		for index in 5:
			var ray := Vector2.from_angle(index * TAU / 5.0 + 0.35)
			draw_line(Vector2(0, -18) + ray * (5.0 + phase * 12.0), Vector2(0, -18) + ray * (11.0 + phase * 17.0), color, 2)
	else:
		draw_set_transform(Vector2(0, 3), 0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 11.0 + phase * 26.0, 0.0, TAU, 32, color, 2, true)
		draw_set_transform(Vector2.ZERO)
		for index in 5:
			var pos := Vector2((index - 2) * (5.0 + 4.0 * phase), -11.0 - (16.0 + index * 4.0) * phase)
			draw_line(pos - Vector2(2, 0), pos + Vector2(2, 0), color, 1.2)
			draw_line(pos - Vector2(0, 3), pos + Vector2(0, 3), color, 1.2)
