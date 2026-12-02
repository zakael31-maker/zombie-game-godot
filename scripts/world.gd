extends Node2D

const TrailMap = preload("res://scripts/trail_map.gd")
const Encounters = preload("res://scripts/encounters.gd")
const Player = preload("res://scenes/player.tscn")
const Roster = preload("res://scripts/roster.gd")
const KEY_ACTIONS := {
	&"preview_attack": &"attack", &"preview_bite": &"bite", &"preview_run": &"run",
	&"preview_crawl": &"crawl", &"preview_rest": &"rest",
	&"eat": &"eat", &"talk": &"talk",
}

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
	camera.reset_smoothing()
	hud.bind_player(player)
	hud.exit_requested.connect(return_to_select)
	encounters = Encounters.new()
	encounters.name = "Encounters"
	add_child(encounters)
	encounters.populate(player, hud)

func return_to_select() -> void:
	get_tree().change_scene_to_file("res://scenes/select.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		return_to_select()
		return
	for key: StringName in KEY_ACTIONS:
		if event.is_action_pressed(key):
			player.request_action(KEY_ACTIONS[key])
			return
