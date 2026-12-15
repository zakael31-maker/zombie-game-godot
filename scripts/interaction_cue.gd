extends Node2D

const Ui = preload("res://scripts/interface_art.gd")
var caption := ""
var action: StringName
var panel := StyleBoxFlat.new()

func show_at(point: Vector2, message: String, key: StringName) -> void:
	position = point.round()
	visible = not message.is_empty()
	if caption != message or action != key:
		caption = message
		action = key
		queue_redraw()

func _ready() -> void:
	z_index = 3
	panel.bg_color = Color("#243632f2")
	panel.border_color = Color("#a38861")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(5)
	hide()

func _draw() -> void:
	if caption.is_empty():
		return
	var icon := Ui.icon(action)
	var icon_space := 20.0 if icon else 0.0
	var width := ceilf(Ui.FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 16.0 + icon_space
	draw_style_box(panel, Rect2(-width * 0.5, -25, width, 22))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -3), Vector2(4, -3), Vector2(0, 2)]), Color("#a38861"))
	if icon:
		draw_texture_rect(icon, Rect2(-width * 0.5 + 5.0, -23, 18, 18), false)
	draw_string(Ui.FONT, Vector2(-width * 0.5 + 8.0 + icon_space, -9), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffe7be"))
