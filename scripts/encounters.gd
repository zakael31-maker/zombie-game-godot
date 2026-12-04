extends Node2D

const Ui = preload("res://scripts/interface_art.gd")
const Cue = preload("res://scripts/interaction_cue.gd")
const Effect = preload("res://scripts/encounter_effect.gd")
const Inhabitant = preload("res://scripts/inhabitant.gd")
const Regions = preload("res://scripts/world_regions.gd")
const REACH := 76.0
const TALK_REACH := 100.0

var player: CharacterBody2D
var hud: Control
var population: Array[CharacterBody2D] = []
var allies: Array[CharacterBody2D] = []
var nearby: CharacterBody2D
var aimed_target: CharacterBody2D
var feedback_time := 0.0
var pending_actions: Array[StringName] = []
var respawns: Dictionary = {}
var seen: Dictionary = {}
var landmark_query: Callable
var landmark_action: Callable
var interaction_cue := Cue.new()
var mount: CharacterBody2D

func populate(actor: CharacterBody2D, overlay: Control, state: Dictionary = {}) -> void:
	add_child(interaction_cue)
	player = actor
	hud = overlay
	y_sort_enabled = true
	var stored_respawns: Variant = state.get("respawns")
	var companions: Variant = state.get("allies", [])
	var discovery: Variant = state.get("seen")
	if discovery is Dictionary:
		for kind in Inhabitant.DATA:
			if discovery.get(kind) == true:
				seen[kind] = true
	for index in Regions.HABITATS.size():
		var remaining: Variant = stored_respawns.get(index) if stored_respawns is Dictionary else null
		if (remaining is float or remaining is int) and is_finite(float(remaining)) and remaining > 0:
			respawns[index] = minf(45.0, float(remaining))
		else:
			spawn_at(index)
	if companions is Array:
		for index in companions:
			for inhabitant in population:
				if inhabitant.spawn_index == index and inhabitant.ally_slot < 0 and inhabitant.kind != &"horse":
					inhabitant.position = player.position
					inhabitant.reset_physics_interpolation()
					inhabitant.recruit(allies.size())
					allies.append(inhabitant)
					break
	var mount_id: Variant = state.get("mount", -1)
	for inhabitant in population:
		if inhabitant.kind == &"horse" and inhabitant.spawn_index == mount_id:
			mount_horse(inhabitant)
			break
	hud.set_companion_count(allies.size())
	player.action_requested.connect(pending_actions.append)
	player.combat_aim_requested.connect(aim_combat)
	player.combat_contact.connect(resolve_action.bind(true))
	player.knocked_out.connect(recover_player)
	player.fainted.connect(func() -> void: notify("기절했어요. 잠시 후 깨어납니다.", 4.0))
	player.counter_hit.connect(assist_player)
	player.landing_blocked.connect(func() -> void: notify("빈 땅으로 이동한 뒤 착지하세요."))
	if state.is_empty() and player.position.distance_squared_to(Regions.SPAWN) < 200.0 * 200.0:
		notify("앞에 토끼가 있어요. 다가가거나 동쪽 길을 따라가 보세요.", 4.5)

func spawn_at(index: int) -> void:
	var spawn: Array = Regions.HABITATS[index]
	var inhabitant := Inhabitant.new()
	inhabitant.spawn_index = index
	inhabitant.configure(spawn[0], spawn[1], player, 500 + index * 53)
	add_child(inhabitant)
	population.append(inhabitant)

func snapshot() -> Dictionary:
	return {"allies": allies.map(func(actor): return actor.spawn_index), "respawns": respawns, "seen": seen, "mount": mount.spawn_index if is_instance_valid(mount) else -1}

func assist_player(source: CharacterBody2D) -> void:
	play_effect(player.position, &"hit", source.position.direction_to(player.position))
	notify("%s의 %s! 체력 −2" % [source.title, "습격" if source.kind == &"tiger" else "반격"])
	for ally in allies:
		if not is_instance_valid(ally.task):
			ally.assign_task(source, false)

func fetch_prey() -> void:
	var assigned := 0
	for ally in allies:
		if is_instance_valid(ally.task):
			continue
		var target: CharacterBody2D
		var range_squared := 330.0 * 330.0
		for candidate in population:
			if candidate.is_resident() or (candidate.counterattacks or candidate.kind == &"horse") or candidate.ally_slot >= 0 or candidate.subdued:
				continue
			if allies.any(func(friend): return friend.task == candidate):
				continue
			var distance := player.position.distance_squared_to(candidate.position)
			if distance < range_squared:
				target = candidate
				range_squared = distance
		if target:
			ally.assign_task(target, true)
			assigned += 1
	notify("동료 %d마리를 먹잇감 찾으러 보냈어요." % assigned if assigned > 0 else "보낼 동료가 없거나 근처에 먹잇감이 없어요.")

func release_ally() -> void:
	if allies.is_empty():
		notify("놓아줄 동료가 없어요.")
		return
	var ally: CharacterBody2D = allies.pop_back()
	ally.cancel_task()
	ally.ally_slot = -1
	ally.queue_redraw()
	hud.set_companion_count(allies.size())
	notify("동료를 놓아줬어요. · %s" % ally.title)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	for index: int in respawns.keys():
		var remaining := float(respawns[index]) - delta
		if remaining <= 0.0 and player.position.distance_to(Regions.HABITATS[index][1]) > 200.0:
			respawns.erase(index)
			spawn_at(index)
		else:
			respawns[index] = maxf(0.01, remaining)
	for inhabitant in population:
		if player.position.distance_squared_to(inhabitant.position) < 160.0 * 160.0:
			seen[inhabitant.kind] = true
	for action in pending_actions:
		resolve_action(action)
	pending_actions.clear()
	var context := available_interaction()
	var interaction: StringName = context.get("action", &"")
	var speaking: bool = context.get("speaking", false)
	var label: String = context.get("caption", Ui.action_name(interaction))
	if speaking:
		label = "…"
	elif not label.is_empty() and not hud.touch_layout:
		label += " · F"
	interaction_cue.show_at(context.get("anchor", player.position), label, interaction)
	var combat := closest(REACH, false) if not player.inside and player.faint_time == 0.0 else null
	hud.set_action_context((&"dazed" if combat.subdued else &"active") if combat else &"", interaction)
	var target := combat if combat else closest(TALK_REACH, false, true)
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
		if nearby and hint.is_empty():
			if nearby.subdued:
				hint = "%s · 무력화 상태. 물어서 동료로 만들거나 먹어서 성장하세요." % nearby.title
			elif nearby.kind == &"horse":
				hint = "말 · 가까이 가서 탈 수 있어요."
			elif nearby.is_resident():
				hint = "%s · 말을 걸 수 있어요." % nearby.title
			elif player.position.distance_squared_to(nearby.position) > REACH * REACH:
				hint = "%s · 더 가까이 다가가세요." % nearby.title
			else:
				hint = "%s · 체력 %.1f" % [nearby.title, nearby.health]
		hud.set_encounter_message(hint)

func available_interaction() -> Dictionary:
	if player.faint_time > 0.0:
		return {}
	if player.riding:
		return {"action": &"dismount", "anchor": player.position - Vector2(0, 68)}
	var landmark: Dictionary = landmark_query.call() if landmark_query.is_valid() else {}
	if player.inside or not landmark.is_empty():
		return landmark
	var candidate := closest(54.0, false, true)
	if candidate and candidate.kind == &"horse":
		return {"action": &"mount", "anchor": candidate.position - Vector2(0, 42), "actor": candidate}
	var resident := closest(TALK_REACH, true)
	if resident:
		return {"action": &"talk", "speaking": resident.conversation_time > 0.0,
			"anchor": resident.position - Vector2(0, 47), "actor": resident}
	return {}

func play_effect(at: Vector2, cue: StringName, direction := Vector2.ZERO) -> void:
	var effect := Effect.new()
	effect.position = at
	effect.cue = cue
	effect.direction = direction
	add_child(effect)

func closest(distance: float, residents_only: bool, include_horse := false) -> CharacterBody2D:
	var best: CharacterBody2D
	var best_range := distance * distance
	for inhabitant in population:
		if inhabitant.kind == &"horse" and (not include_horse or inhabitant.ridden):
			continue
		if inhabitant.ally_slot >= 0 or is_instance_valid(inhabitant.carrier) or (residents_only and (not inhabitant.is_resident() or inhabitant.subdued or inhabitant.alert)):
			continue
		var near_distance := player.position.distance_squared_to(inhabitant.position)
		if near_distance < best_range and player.has_clear_route(inhabitant.position):
			best = inhabitant
			best_range = near_distance
	return best

func mount_horse(horse: CharacterBody2D) -> void:
	mount = horse
	mount.ridden = true
	mount.position = player.position
	mount.reset_physics_interpolation()
	mount.queue_redraw()
	player.set_riding(true)

func dismount_horse() -> void:
	if not is_instance_valid(mount):
		return
	mount.ridden = false
	mount.home = mount.position
	mount.goal = mount.position
	mount.queue_redraw()
	mount = null
	player.set_riding(false)

func aim_combat() -> void:
	aimed_target = closest(REACH, false) if not player.inside else null
	if is_instance_valid(aimed_target):
		player.face_target(aimed_target.position)

func resolve_action(action: StringName, committed := false) -> void:
	if action == &"talk":
		talk_or_interact()
		return
	if player.inside:
		notify("오두막 안에서는 편히 쉴 수 있어요.")
		return
	if action == &"fetch":
		fetch_prey()
		return
	if action == &"release":
		release_ally()
		return
	var target := aimed_target if committed else closest(REACH, false)
	if committed:
		aimed_target = null
	if not is_instance_valid(target) or target.ally_slot >= 0 or is_instance_valid(target.carrier) or player.position.distance_squared_to(target.position) >= REACH * REACH or not player.has_clear_route(target.position):
		notify("대상에게 더 가까이 다가가세요.")
		return
	if not committed:
		player.face_target(target.position)
	if not target.subdued:
		play_effect(target.position, &"hit", player.position.direction_to(target.position))
		target.receive_hit(1.0 + player.power * 0.15)
		notify("%s · 무력화! 물거나 먹을 수 있어요." % target.title if target.subdued else "%s · 남은 체력 %.1f" % [target.title, target.health])
		return
	match action:
		&"attack":
			notify("%s · 이미 무력화됐어요." % target.title)
		&"bite":
			var limit: int = player.companion_limit()
			if allies.size() >= limit:
				notify("동료가 가득 찼어요. %d/%d" % [allies.size(), limit])
				return
			target.recruit(allies.size())
			play_effect(target.position, &"join")
			allies.append(target)
			hud.set_companion_count(allies.size())
			notify("새 동료가 합류했어요! %s · %d/%d" % [target.title, allies.size(), limit])
		&"eat":
			play_effect(target.position, &"meal")
			population.erase(target)
			if nearby == target:
				nearby = null
			target.queue_free()
			respawns[target.spawn_index] = 45.0
			notify(player.eat_creature(target.kind), 4.0)

func talk_or_interact() -> void:
	var context := available_interaction()
	match context.get("action", &""):
		&"dismount":
			dismount_horse()
			notify("말에서 내렸어요.")
		&"mount":
			if player.form() != &"":
				notify("말을 타려면 원래 모습으로 돌아오세요.")
			else:
				mount_horse(context.actor)
				notify("말에 탔어요. 달리면 질주하고, 말 내리기로 내려요.")
		&"talk":
			var resident: CharacterBody2D = context.actor
			resident.begin_conversation()
			notify("%s: %s" % [resident.title, resident.dialogue], 5.0)
		&"":
			notify("문이나 침대에 가까이 다가가세요." if player.inside else "주민에게 더 가까이 다가가세요.")
		_:
			if landmark_action.is_valid():
				landmark_action.call(context)

func recover_player() -> void:
	dismount_horse()
	player.land_at(Regions.SPAWN)
	player.velocity = Vector2.ZERO
	player.get_node("Camera2D").reset_smoothing()
	player.set_stats(player.max_health, player.max_health, player.power, player.base_speed)
	for inhabitant in population:
		inhabitant.alert = false
		inhabitant.cancel_task()
	notify("고사리 숲에서 무사히 깨어났어요.", 4.5)

func notify(message: String, seconds := 2.8) -> void:
	feedback_time = seconds
	hud.set_encounter_message(message)
