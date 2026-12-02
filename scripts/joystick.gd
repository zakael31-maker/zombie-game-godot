extends Control

signal touch_started

const RADIUS := 55.0
const DEAD_ZONE := 0.13

var direction := Vector2.ZERO
var finger := -1
var offset := Vector2.ZERO

func _ready() -> void:
	# Buttons elsewhere still receive Godot's mouse emulation from touch.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.index == finger and (not event.pressed or event.canceled):
			reset_touch()
			get_viewport().set_input_as_handled()
		elif event.pressed and not event.canceled and finger == -1:
			var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			if Rect2(Vector2.ZERO, size).has_point(point):
				finger = event.index
				touch_started.emit()
				update_direction(point)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		update_direction(get_global_transform_with_canvas().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		reset_touch()

func update_direction(point: Vector2) -> void:
	offset = (point - size * 0.5).limit_length(RADIUS)
	var amount := inverse_lerp(DEAD_ZONE, 1.0, offset.length() / RADIUS)
	direction = offset.normalized() * maxf(0.0, amount)
	queue_redraw()

func reset_touch() -> void:
	finger = -1
	direction = Vector2.ZERO
	offset = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 9, Color("#172b27bc"), true, -1, true)
	draw_arc(center, RADIUS + 5, 0, TAU, 64, Color("#e0edd090"), 2, true)
	draw_circle(center + offset, 23, Color("#d9e9c7"), true, -1, true)
	draw_arc(center + offset, 16, 0, TAU, 32, Color("#819e86"), 2, true)
