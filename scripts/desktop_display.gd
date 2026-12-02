extends Node

var windowed_mode := Window.MODE_WINDOWED

func _ready() -> void:
	get_window().title = "밤의 작은 친구들"
	if not OS.has_feature("pc") or DisplayServer.get_name() == "headless":
		set_process_shortcut_input(false)
		return
	var window := get_window()
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	if window.mode == Window.MODE_WINDOWED and usable.has_area():
		var available := Vector2(usable.size - Vector2i(32, 64))
		var fit := minf(1.0, minf(available.x / window.size.x, available.y / window.size.y))
		if fit < 1.0:
			window.size = Vector2i(Vector2(window.size) * fit)
			window.position = usable.get_center() - window.size / 2

func _shortcut_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var window := get_window()
		if window.mode == Window.MODE_FULLSCREEN:
			window.mode = windowed_mode
		else:
			windowed_mode = window.mode
			window.mode = Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()
