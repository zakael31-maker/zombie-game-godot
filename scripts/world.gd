extends Node2D

const TrailMap = preload("res://scripts/trail_map.gd")
const Encounters = preload("res://scripts/encounters.gd")
const SaveData = preload("res://scripts/run_save.gd")
const Buildings = preload("res://scripts/buildings.gd")
const Cottage = preload("res://scripts/cottage.gd")
const Log = preload("res://scripts/travel_log.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Player = preload("res://scenes/player.tscn")
const Roster = preload("res://scripts/roster.gd")
const DESKTOP_ZOOM := 4.0 / 3.0
const MOBILE_OUTDOOR_ZOOM := 1.55
const MOBILE_ROOM_ZOOM := 1.22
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
var site_id: StringName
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
	update_camera_zoom(camera, false)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(TrailMap.BOUNDS.end.x)
	camera.limit_bottom = int(TrailMap.BOUNDS.end.y)
	add_child(player)
	if not restore.is_empty():
		player.restore_progress(restore.player)
		var location: Variant = restore.player.get("position")
		if location is Vector2 and location.is_finite() and Regions.sector_at(location).has_area():
			player.position = location
			validate_position = true
	player.last_grounded = player.position
	player.reset_physics_interpolation()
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
	get_viewport().size_changed.connect(update_room_camera)
	var saved_room: Variant = restore.get("room")
	if saved_room is Dictionary and not player.riding:
		var site := Buildings.by_id(StringName(str(saved_room.get("site", ""))))
		if not site.is_empty():
			enter_building(site, saved_room.get("position"))
	update_clock()

func _physics_process(delta: float) -> void:
	if validate_position:
		validate_position = false
		if player.test_move(player.transform, Vector2.ZERO, null, 0.08, true):
			player.land_at(interior.position + interior.entry() if player.inside else Regions.SPAWN)
			player.get_node("Camera2D").reset_smoothing()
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
		var door: Vector2 = interior.position + interior.exit_point()
		var bed: Vector2 = interior.position + interior.bed_point()
		if player.position.distance_to(door) < 37.0:
			return {"action": &"leave", "anchor": door - Vector2(0, 15)}
		if player.position.distance_to(bed) < 49.0 and player.has_clear_route(bed):
			return {"action": &"sleep", "anchor": bed - Vector2(0, 18)}
		return {}
	var best_site: Dictionary
	var limit := 43.0
	for site: Dictionary in Buildings.SITES:
		var step := Buildings.door_step(site)
		var distance := player.position.distance_to(step)
		if distance <= limit and player.has_clear_route(step):
			best_site = site
			limit = distance
	if not best_site.is_empty():
		var profile: Dictionary = Buildings.TYPES[best_site.type]
		return {
			"action": &"enter", "anchor": Buildings.door_step(best_site) - Vector2(0, 48),
			"site": best_site, "caption": "%s · 들어가기" % profile.name,
		}
	for sign_data: Array in Regions.SIGNPOSTS:
		if player.position.distance_to(sign_data[0]) < 45.0 and player.has_clear_route(sign_data[0]):
			return {"action": &"read", "anchor": sign_data[0] - Vector2(0, 38), "message": sign_data[1]}
	return {}

func use_landmark(context: Dictionary) -> void:
	match context.action:
		&"leave":
			player.inside = false
			player.room_name = ""
			site_id = &""
			player.land_at(door_return)
			update_camera_zoom(player.get_node("Camera2D"), false)
			set_camera_limits(Regions.BOUNDS)
			interior.queue_free()
			interior = null
			encounters.notify("건물 밖으로 나왔어요.")
		&"sleep":
			var bed: Rect2 = interior.profile.bed
			player.start_bed_rest(interior.position + bed.get_center() + Vector2(0, 8))
			encounters.notify("침대에 누우면 체력이 더 빨리 회복돼요.")
		&"read":
			encounters.notify(context.message, 5.0)
		&"enter":
			if player.form() != &"":
				encounters.notify("들어가려면 원래 모습으로 돌아오세요.")
				return
			enter_building(context.site)
			encounters.notify("%s에 들어왔어요. 침대에서 쉬거나 문으로 나갈 수 있어요." % player.room_name, 5.0)

func enter_building(site: Dictionary, stored_position: Variant = null) -> void:
	door_return = Buildings.door_step(site)
	site_id = site.id
	var profile: Dictionary = Buildings.TYPES[site.type]
	interior = Cottage.new()
	interior.configure(profile)
	interior.z_index = -1
	add_child(interior)
	player.inside = true
	player.room_name = profile.name
	player.outdoor_position = door_return
	var local: Vector2 = interior.entry()
	if stored_position is Vector2 and stored_position.is_finite() and interior.inner_bounds().grow(-13).has_point(stored_position):
		local = stored_position
	player.land_at(interior.position + local)
	validate_position = true
	update_room_camera()

func update_room_camera() -> void:
	if not is_instance_valid(interior):
		return
	var camera: Camera2D = player.get_node("Camera2D")
	update_camera_zoom(camera, true)
	var center: Vector2 = interior.position + interior.room_size * 0.5
	var viewport_size := get_viewport().get_visible_rect().size / camera.zoom
	var bounds: Vector2 = (interior.room_size + Vector2(64, 64)).max(viewport_size)
	set_camera_limits(Rect2(center - bounds * 0.5, bounds))

func update_camera_zoom(camera: Camera2D, indoors: bool) -> void:
	var zoom := DESKTOP_ZOOM if OS.has_feature("pc") else (MOBILE_ROOM_ZOOM if indoors else MOBILE_OUTDOOR_ZOOM)
	camera.zoom = Vector2.ONE * zoom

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
	var state := {
		"player": player.snapshot(), "encounters": encounters.snapshot(),
		"clock": logbook.time, "explored": logbook.explored, "explored_grid": Log.GRID,
	}
	if player.inside and player.faint_time == 0.0 and is_instance_valid(interior):
		state["room"] = {"site": site_id, "position": player.position - interior.position}
	var result := SaveData.store_run(state)
	if show_status:
		hud.show_save_result(result == OK)
	if result != OK:
		push_warning("Save failed: %s" % error_string(result))
		encounters.notify("진행 상황을 저장하지 못했어요.")
	elif show_status:
		encounters.notify("진행 상황을 저장했어요.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_progress()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		hud.toggle_journal()

func return_to_select() -> void:
	hud.set_journal_open(false)
	save_progress()
	get_tree().change_scene_to_file("res://scenes/select.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		hud.toggle_journal()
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
