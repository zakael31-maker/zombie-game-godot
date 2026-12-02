extends Node2D

const Ui = preload("res://scripts/interface_art.gd")
var caption := ""
var action: StringName

func show_at(point: Vector2, message: String, key: StringName) -> void:
	position = point.round()
	visible = not message.is_empty()
	if caption != message or action != key:
		caption = message
		action = key
		queue_redraw()

func _ready() -> void:
	z_index = 3
	hide()

func _draw() -> void:
	if caption.is_empty():
		return
	var icon := Ui.icon(action)
	var icon_space := 17.0 if icon else 0.0
	var width := ceilf(Ui.FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 16.0 + icon_space
	draw_rect(Rect2(-width * 0.5, -24, width, 21), Color("#243632ed"))
	draw_rect(Rect2(-width * 0.5, -24, width, 21), Color("#a38861"), false, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -3), Vector2(4, -3), Vector2(0, 2)]), Color("#a38861"))
	if icon:
		draw_texture_rect(icon, Rect2(-width * 0.5 + 5.0, -21, 15, 15), false)
	draw_string(Ui.FONT, Vector2(-width * 0.5 + 8.0 + icon_space, -9), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffe7be"))
