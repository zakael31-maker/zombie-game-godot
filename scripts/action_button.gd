extends Button
## Reads real touch events independently of mouse emulation so movement can remain held.

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and hit(event.position):
			get_viewport().set_input_as_handled()
			if not disabled:
				pressed.emit()
	elif event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION and hit(event.position):
			get_viewport().set_input_as_handled()

func hit(point: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * point
	return Rect2(Vector2.ZERO, size).has_point(local)
