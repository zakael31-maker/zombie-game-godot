extends Node2D

const Inhabitant = preload("res://scripts/inhabitant.gd")
const Regions = preload("res://scripts/world_regions.gd")
const REACH := 76.0
const TALK_REACH := 100.0

var player: CharacterBody2D
var hud: Control
var population: Array[CharacterBody2D] = []
var allies: Array[CharacterBody2D] = []
var nearby: CharacterBody2D
var feedback_time := 0.0
var pending_actions: Array[StringName] = []

func populate(actor: CharacterBody2D, overlay: Control) -> void:
	player = actor
	hud = overlay
	y_sort_enabled = true
	for index in Regions.HABITATS.size():
		var spawn: Array = Regions.HABITATS[index]
		var inhabitant := Inhabitant.new()
		inhabitant.configure(spawn[0], spawn[1], player, 500 + index * 53)
		add_child(inhabitant)
		population.append(inhabitant)
	player.action_requested.connect(pending_actions.append)
	player.knocked_out.connect(recover_player)
	player.counter_hit.connect(func(source_name: String) -> void: notify("%s struck back · −2 HP" % source_name))
	notify("Follow the lantern road east to find the village.", 4.5)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	for action in pending_actions:
		resolve_action(action)
	pending_actions.clear()
	var target := closest(TALK_REACH, false)
	if target != nearby:
		if is_instance_valid(nearby):
			nearby.marked = false
			nearby.queue_redraw()
		nearby = target
		if nearby:
			nearby.marked = true
			nearby.queue_redraw()
	feedback_time = maxf(0.0, feedback_time - delta)
	if feedback_time <= 0.0:
		var hint := ""
		if nearby:
			if nearby.subdued:
				hint = "%s is dazed · Bite to recruit or Eat to grow" % nearby.title
			elif nearby.is_resident():
				hint = "%s · Talk" % nearby.title
			elif player.position.distance_squared_to(nearby.position) > REACH * REACH:
				hint = "%s · Move closer" % nearby.title
			else:
				hint = "%s · %d HP" % [nearby.title, nearby.health]
		hud.set_encounter_message(hint)

func closest(distance: float, residents_only: bool) -> CharacterBody2D:
	var best: CharacterBody2D
	var best_range := distance * distance
	for inhabitant in population:
		if inhabitant.ally_slot >= 0 or (residents_only and (not inhabitant.is_resident() or inhabitant.subdued)):
			continue
		var near_distance := player.position.distance_squared_to(inhabitant.position)
		if near_distance < best_range and player.has_clear_route(inhabitant.position):
			best = inhabitant
			best_range = near_distance
	return best

func resolve_action(action: StringName) -> void:
	if action == &"talk":
		var resident := closest(TALK_REACH, true)
		if resident:
			notify("%s: %s" % [resident.title, resident.dialogue], 5.0)
		else:
			notify("Move closer to a villager to talk.")
		return
	var target := closest(REACH, false)
	if not target:
		notify("Move closer to a target.")
		return
	player.face_target(target.position)
	match action:
		&"attack":
			if target.subdued:
				notify("%s is already dazed." % target.title)
				return
			target.receive_hit(2 + player.power)
			if target.subdued:
				notify("%s is dazed · Bite or Eat" % target.title)
			else:
				notify("%s · %d HP left" % [target.title, target.health])
		&"bite":
			if not target.subdued:
				notify("Attack first to daze %s." % target.title)
				return
			var limit := 2 + floori(player.power / 4.0)
			if allies.size() >= limit:
				notify("Companions full · %d / %d" % [allies.size(), limit])
				return
			target.recruit(allies.size())
			allies.append(target)
			hud.set_companion_count(allies.size())
			notify("%s joined you · %d / %d" % [target.title, allies.size(), limit])
		&"eat":
			if not target.subdued:
				notify("Attack first to daze %s." % target.title)
				return
			population.erase(target)
			if nearby == target:
				nearby = null
			target.queue_free()
			var gained_health: int = player.max_health + 1
			player.set_stats(player.health + 3, gained_health, player.power + 1, minf(140.0, player.base_speed + 1.0))
			notify("Grew stronger · +1 Power, +1 Speed, +1 max HP")

func recover_player() -> void:
	player.position = Regions.SPAWN
	player.velocity = Vector2.ZERO
	player.get_node("Camera2D").reset_smoothing()
	player.set_stats(player.max_health, player.max_health, player.power, player.base_speed)
	for inhabitant in population:
		inhabitant.alert = false
	notify("You woke up safely in Fernwood.", 4.5)

func notify(message: String, seconds := 2.8) -> void:
	feedback_time = seconds
	hud.set_encounter_message(message)
