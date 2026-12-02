extends Node2D

const TrailMap = preload("res://scripts/trail_map.gd")
const Encounters = preload("res://scripts/encounters.gd")
const SaveData = preload("res://scripts/run_save.gd")
const Cottage = preload("res://scripts/cottage.gd")
const Log = preload("res://scripts/travel_log.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Player = preload("res://scenes/player.tscn")
const Roster = preload("res://scripts/roster.gd")
const KEY_ACTIONS := {
	&"preview_attack": &"attack", &"preview_bite": &"bite", &"preview_run": &"run",
	&"preview_crawl": &"crawl", &"preview_rest": &"rest",
	&"eat": &"eat", &"talk": &"talk", &"fetch": &"fetch", &"release": &"release",
}

var persist := false
var restore: Dictionary
var logbook := Log.new()
var lighting := CanvasModulate.new()
var save_timer := 5.0
var validate_position := false
var interior: Node2D
var door_return := Vector2.ZERO
var member := Roster.get_member(0)
var player: CharacterBody2D
var encounters: Node2D
@onready var hud = $Hud/Overlay

func _ready() -> void:
	player = Player.instantiate()
	player.position = TrailMap.SPAWN
	player.member = member
	player.stick = hud.stick
	var camera := player.get_node("Camera2D") as Camera2D
	if OS.has_feature("pc"):
		camera.zoom = Vector2.ONE * (4.0 / 3.0)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(TrailMap.BOUNDS.end.x)
	camera.limit_bottom = int(TrailMap.BOUNDS.end.y)
	add_child(player)
	if not restore.is_empty():
		player.restore_progress(restore.player)
		var location: Variant = restore.player.get("position")
		if location is Vector2 and location.is_finite() and Regions.BOUNDS.grow(-12.0).has_point(location):
			player.position = location
			validate_position = true
	player.last_grounded = player.position
	camera.reset_smoothing()
	hud.bind_player(player)
	hud.exit_requested.connect(return_to_select)
	encounters = Encounters.new()
	encounters.name = "Encounters"
	add_child(encounters)
	var residents: Variant = restore.get("encounters", {})
	encounters.populate(player, hud, residents if residents is Dictionary else {})
	encounters.landmark_query = nearby_landmark
	encounters.landmark_action = use_landmark
	logbook.restore(restore)
	logbook.reveal(player.position)
	hud.minimap.explored = logbook.explored
	add_child(lighting)
	hud.journal_opened.connect(update_journal)
	hud.save_requested.connect(save_progress.bind(true))
	update_clock()

func _physics_process(delta: float) -> void:
	if validate_position:
		validate_position = false
		if player.test_move(player.transform, Vector2.ZERO, null, 0.08, true):
			player.position = Regions.SPAWN
			player.last_grounded = player.position
			player.get_node("Camera2D").reset_smoothing()
	if hud.journal.visible:
		update_journal()
	logbook.time = fposmod(logbook.time + delta, Log.DAY)
	if not player.inside and logbook.reveal(player.position):
		hud.minimap.explored = logbook.explored
	update_clock()
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 5.0
		save_progress()

func update_clock() -> void:
	lighting.color = Color.WHITE if player.inside else Color.WHITE.lerp(Color("#9295c6"), logbook.night())
	hud.set_clock(logbook.stamp())

func nearby_landmark() -> Dictionary:
	if player.inside:
		var door := Cottage.ORIGIN + Cottage.DOOR
		var bed := Cottage.ORIGIN + Cottage.BED
		if player.position.distance_to(door) < 54.0:
			return {"label": "Leave", "anchor": door - Vector2(0, 17)}
		if player.position.distance_to(bed) < 66.0:
			return {"label": "Sleep", "anchor": bed - Vector2(0, 18)}
		return {}
	for house: Vector2 in Regions.HOUSES:
		if player.position.distance_to(house + Vector2(0, 26)) <= 47.0:
			return {"label": "Enter", "anchor": house - Vector2(0, 28), "house": house}
	for sign_data: Array in Regions.SIGNPOSTS:
		if player.position.distance_to(sign_data[0]) < 45.0 and player.has_clear_route(sign_data[0]):
			return {"label": "Read", "anchor": sign_data[0] - Vector2(0, 38), "message": sign_data[1]}
	return {}

func use_landmark(context: Dictionary) -> void:
	match context.label:
		"Leave":
			player.inside = false
			player.land_at(door_return)
			set_camera_limits(Regions.BOUNDS)
			interior.queue_free()
			encounters.notify("Back outdoors.")
		"Sleep":
			player.start_bed_rest()
			encounters.notify("Resting in a bed speeds up recovery.")
		"Read":
			encounters.notify(context.message, 5.0)
		"Enter":
			if player.form() != &"":
				encounters.notify("Return to your usual form to enter.")
				return
			door_return = context.house + Vector2(0, 29)
			interior = Cottage.new()
			interior.z_index = -1
			add_child(interior)
			player.inside = true
			player.outdoor_position = door_return
			player.land_at(Cottage.ORIGIN + Cottage.DOOR - Vector2(0, 44))
			set_camera_limits(Rect2(Cottage.ORIGIN, Cottage.ROOM.size))
			encounters.notify("Safe indoors. Rest in the bed or leave through the door.", 5.0)

func set_camera_limits(bounds: Rect2) -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = roundi(bounds.position.x)
	camera.limit_top = roundi(bounds.position.y)
	camera.limit_right = roundi(bounds.end.x)
	camera.limit_bottom = roundi(bounds.end.y)
	camera.reset_smoothing()

func update_journal() -> void:
	hud.update_journal(player.eaten, player.traits, encounters.seen, encounters.allies)

func save_progress(show_status := false) -> void:
	if not persist or not is_instance_valid(encounters):
		return
	var result := SaveData.store_run({
		"player": player.snapshot(), "encounters": encounters.snapshot(),
		"clock": logbook.time, "explored": logbook.explored,
	})
	if result != OK:
		push_warning("Save failed: %s" % error_string(result))
		encounters.notify("Could not save progress.")
	elif show_status:
		encounters.notify("Progress saved.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_progress()

func return_to_select() -> void:
	save_progress()
	get_tree().change_scene_to_file("res://scenes/select.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if hud.journal.visible:
			hud.toggle_journal()
		else:
			return_to_select()
		return
	if event.is_action_pressed("journal"):
		hud.toggle_journal()
		return
	if event.is_action_pressed("save_game"):
		save_progress(true)
		return
	for key: StringName in KEY_ACTIONS:
		if event.is_action_pressed(key):
			player.request_action(KEY_ACTIONS[key])
			return
