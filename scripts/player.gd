extends CharacterBody2D

signal stats_changed
signal fainted
signal knocked_out
signal landing_blocked
signal counter_hit(source: CharacterBody2D)
signal action_requested(action: StringName)
signal combat_aim_requested
signal combat_contact(action: StringName)

const CombatMotion = preload("res://scripts/combat_motion.gd")
const Ui = preload("res://scripts/interface_art.gd")
const Growth = preload("res://scripts/growth.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Roster = preload("res://scripts/roster.gd")
const WALK_SCALE := 2.6
const ACCELERATION := 1800.0
const BRAKING := 2600.0
const GAIT_REFERENCE_SPEED := {&"walk": 140.0, &"run": 245.0, &"crawl": 65.0}
const RUN_ENTER_PACE := 1.14
const RUN_LEAVE_PACE := 1.02
const RUN_MULTIPLIER := 1.7
const CRAWL_MULTIPLIER := 0.45
const ACTION_DURATION := {&"attack": 0.5, &"eat": 0.6}

var member: Dictionary
var stick: Control
var max_health: int
var health: int
var power: int
var base_speed: float
var mode: StringName = &"walk"
var one_shot: StringName = &""
var action_time := 0.0
var pending_strike: StringName = &""
var hurt_cooldown := 0.0
var recovery_time := 0.0
var since_hit := 4.0
var faint_time := 0.0
var last_grounded := Vector2.ZERO
var pending_mode: StringName = &""
var rest_pose := 0
var bed_anchor := Vector2.ZERO
var inside := false
var room_name := ""
var riding := false
var bed_rest := false
var outdoor_position := Vector2.ZERO
var eaten: Dictionary = {}
var traits: Array[StringName] = []
@onready var avatar = $Avatar

func _ready() -> void:
	max_health = member.hp
	health = max_health
	power = member.power
	base_speed = member.speed
	avatar.configure(member)

func set_stats(new_health: int, new_max_health: int, new_power: int, new_base_speed: float) -> void:
	max_health = maxi(1, new_max_health)
	health = clampi(new_health, 0, max_health)
	power = new_power
	base_speed = new_base_speed
	stats_changed.emit()

func snapshot() -> Dictionary:
	return {
		"id": member.id, "speed": base_speed, "power": power,
		"health": max_health if faint_time > 0.0 else health,
		"position": save_position(), "eaten": eaten,
	}

func save_position() -> Vector2:
	if faint_time > 0.0:
		return Regions.SPAWN
	if inside:
		return outdoor_position
	return last_grounded if form() == &"bat" else position

func set_riding(mounted: bool) -> void:
	riding = mounted
	mode = &"walk"
	rest_pose = 0
	stats_changed.emit()

func start_bed_rest(anchor: Vector2) -> void:
	bed_anchor = anchor
	mode = &"rest"
	rest_pose = 3
	bed_rest = true
	stats_changed.emit()

func restore_progress(state: Dictionary) -> void:
	var previous := Roster.by_id(str(state.get("id", member.id)))
	var old_speed: Variant = state.get("speed", previous.speed)
	var old_power: Variant = state.get("power", previous.power)
	var old_health: Variant = state.get("health", previous.hp)
	if old_speed is float or old_speed is int:
		if is_finite(float(old_speed)):
			base_speed = clampf(float(old_speed) + member.speed - previous.speed, 20.0, 140.0)
	if old_power is int:
		power = clampi(old_power, 1, 10000) + int(member.power) - int(previous.power)
		power = maxi(1, power)
	var old_max := int(previous.hp) - floori(previous.power / 3.0)
	old_max += floori(clampi(int(old_power) if old_power is int else int(previous.power), 1, 10000) / 3.0)
	var ratio := float(old_health) / old_max if old_health is int else 1.0
	max_health = health_limit()
	health = clampi(roundi(clampf(ratio, 0.0, 1.0) * max_health), 1, max_health)
	var progress: Variant = state.get("eaten")
	if progress is Dictionary:
		for kind in Growth.MEALS:
			var amount: Variant = progress.get(kind, 0)
			if amount is int and amount > 0:
				eaten[kind] = mini(amount, 100000)
	traits = Growth.unlocked_traits(eaten)
	avatar.traits = traits
	stats_changed.emit()

func health_limit() -> int:
	return int(member.hp) - floori(member.power / 3.0) + floori(power / 3.0)

func eat_creature(kind: StringName) -> String:
	var meal: Array = Growth.MEALS[kind]
	var previous_speed := base_speed
	var previous_max := max_health
	eaten[kind] = int(eaten.get(kind, 0)) + 1
	power += int(meal[1])
	var limit := health_limit()
	set_stats(health + (2 if member.race == 1 else 0), limit, power, minf(140.0, base_speed + 1.0 + meal[0]))
	var updated := Growth.unlocked_traits(eaten)
	var result := "이동속도 +%.0f · 힘 +%d · 최대 체력 +%d" % [base_speed - previous_speed, meal[1], limit - previous_max]
	for feature: StringName in updated:
		if feature not in traits:
			result += " · 새 특성: %s" % Ui.trait_name(feature)
	traits = updated
	avatar.traits = traits
	return result

func companion_limit() -> int:
	return Growth.cap(power)

func form() -> StringName:
	if mode == &"crawl":
		if member.race == 1:
			return &"bat"
		if member.race == 2:
			return &"wolf"
	return &""

func land_at(point: Vector2) -> void:
	position = point
	reset_physics_interpolation()
	last_grounded = point
	mode = &"walk"
	rest_pose = 0
	bed_rest = false
	pending_mode = &""
	pending_strike = &""
	action_time = 0.0
	avatar.hit_time = 0.0
	collision_mask = 5
	stats_changed.emit()

func movement_speed() -> float:
	if riding:
		return (base_speed + 55.0) * (1.6 if mode == &"run" else 1.0)
	match form():
		&"bat": return base_speed * 1.2
		&"wolf": return (base_speed + 55.0) * 1.6 * 1.15
	match mode:
		&"run": return base_speed * RUN_MULTIPLIER
		&"crawl": return base_speed * CRAWL_MULTIPLIER
		&"rest": return 0.0
	return base_speed

func request_action(action: StringName) -> void:
	if faint_time > 0.0:
		return
	if form() == &"bat" and action in [&"rest", &"run", &"crawl"]:
		pending_mode = action
		return
	perform_action(action)

func perform_action(action: StringName) -> void:
	if riding and action in [&"crawl", &"rest"]:
		return
	match action:
		&"talk", &"fetch", &"release":
			action_requested.emit(action)
		&"rest":
			bed_rest = false
			rest_pose = (rest_pose + 1) % 4 if mode == &"rest" else 1
			mode = &"walk" if rest_pose == 0 else &"rest"
			stats_changed.emit()
		&"run", &"crawl":
			if inside and action == &"crawl" and member.race != 0:
				return
			bed_rest = false
			mode = &"walk" if mode == action else action
			rest_pose = 0
			stats_changed.emit()
		&"attack", &"bite", &"eat":
			if action_time > 0.0:
				return
			one_shot = &"eat" if action == &"eat" else &"attack"
			action_time = ACTION_DURATION[one_shot]
			pending_strike = action
			avatar.restart_clip()
			avatar.present(one_shot, Vector2.ZERO, 0.0)
			combat_aim_requested.emit()

func face_target(point: Vector2) -> void:
	avatar.present(one_shot, position.direction_to(point), 0.0)

func has_clear_route(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(position, point, 5, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func try_receive_counter(source: CharacterBody2D) -> bool:
	if faint_time > 0.0 or hurt_cooldown > 0.0 or not has_clear_route(source.position):
		return false
	hurt_cooldown = 0.9
	since_hit = 0.0
	recovery_time = 0.0
	avatar.react_to_hit(source.position.direction_to(position))
	set_stats(health - 2, max_health, power, base_speed)
	if health == 0:
		action_time = 0.0
		pending_strike = &""
		faint_time = 4.0
		velocity = Vector2.ZERO
		fainted.emit()
	else:
		counter_hit.emit(source)
	return true

func _physics_process(delta: float) -> void:
	avatar.fainted = faint_time > 0.0
	if faint_time > 0.0:
		faint_time = maxf(0.0, faint_time - delta)
		avatar.form = &""
		avatar.rest_pose = 3
		avatar.rest_offset = Vector2.ZERO
		avatar.present(&"rest", Vector2.ZERO, delta)
		if faint_time == 0.0:
			knocked_out.emit()
		return
	if pending_mode != &"":
		var next := pending_mode
		pending_mode = &""
		collision_mask = 5
		if not test_move(transform, Vector2.ZERO, null, 0.08, true):
			perform_action(next)
		else:
			landing_blocked.emit()
	avatar.form = form()
	avatar.mounted = riding
	avatar.rest_pose = rest_pose
	avatar.rest_offset = bed_anchor - position if bed_rest else Vector2.ZERO
	collision_mask = 1 if form() == &"bat" else 5
	if form() != &"bat":
		last_grounded = position
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	since_hit += delta
	if health < max_health and since_hit >= 4.0:
		var bonus := 5.0 if rest_pose == 3 else (3.0 if rest_pose > 0 else 1.0)
		if inside:
			bonus *= 3.0 if bed_rest else 2.0
		recovery_time += delta * 0.4 * bonus
		if recovery_time >= 1.0:
			recovery_time -= 1.0
			set_stats(health + 1, max_health, power, base_speed)
	else:
		recovery_time = 0.0
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var movement: Vector2 = stick.direction if stick.direction != Vector2.ZERO else keys
	if action_time > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		avatar.present(one_shot, Vector2.ZERO, delta)
		action_time = maxf(0.0, action_time - delta)
		if pending_strike != &"" and ACTION_DURATION[one_shot] - action_time >= CombatMotion.CONTACT[one_shot]:
			var strike := pending_strike
			pending_strike = &""
			combat_contact.emit(strike)
		return
	if movement != Vector2.ZERO and mode == &"rest":
		mode = &"walk"
		rest_pose = 0
		bed_rest = false
		stats_changed.emit()
	var top_speed := movement_speed() * WALK_SCALE
	var response := BRAKING if movement.is_zero_approx() else ACCELERATION
	velocity = velocity.move_toward(movement * top_speed, response * delta)
	move_and_slide()
	var world_motion := get_real_velocity()
	var actual_speed := world_motion.length()
	var clip := mode if actual_speed > 5.0 else &"idle"
	if mode == &"rest":
		clip = &"rest"
	if clip == &"run" and not riding and form() == &"":
		var walk_speed := base_speed * WALK_SCALE
		var threshold := RUN_LEAVE_PACE if avatar.motion_action == &"run" else RUN_ENTER_PACE
		if actual_speed < walk_speed * threshold:
			clip = &"walk"
	var facing_input := world_motion if actual_speed > 12.0 else movement
	var cadence := actual_speed / float(GAIT_REFERENCE_SPEED.get(clip, 140.0))
	avatar.present(clip, facing_input, delta, cadence)
