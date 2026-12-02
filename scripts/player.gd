extends CharacterBody2D

signal stats_changed
signal knocked_out
signal counter_hit(source_name: String)
signal action_requested(action: StringName)

const WALK_SCALE := 2.6
const ACCELERATION := 1800.0
const BRAKING := 2600.0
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
var hurt_cooldown := 0.0
var recovery_time := 0.0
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

func movement_speed() -> float:
	match mode:
		&"run": return base_speed * RUN_MULTIPLIER
		&"crawl": return base_speed * CRAWL_MULTIPLIER
		&"rest": return 0.0
	return base_speed

func request_action(action: StringName) -> void:
	match action:
		&"talk":
			action_requested.emit(action)
		&"run", &"crawl", &"rest":
			mode = &"walk" if mode == action else action
			stats_changed.emit()
		&"attack", &"bite", &"eat":
			if action_time > 0.0:
				return
			one_shot = &"attack" if action == &"attack" else &"eat"
			action_time = ACTION_DURATION[one_shot]
			avatar.restart_clip()
			action_requested.emit(action)

func face_target(point: Vector2) -> void:
	avatar.present(one_shot, position.direction_to(point), 0.0)

func has_clear_route(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(position, point, 1, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func try_receive_counter(source: CharacterBody2D) -> bool:
	if hurt_cooldown > 0.0 or not has_clear_route(source.position):
		return false
	hurt_cooldown = 0.9
	recovery_time = 0.0
	set_stats(health - 2, max_health, power, base_speed)
	if health == 0:
		action_time = 0.0
		knocked_out.emit()
	else:
		counter_hit.emit(source.title)
	return true

func _physics_process(delta: float) -> void:
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	if mode == &"rest" and health < max_health and hurt_cooldown == 0.0:
		recovery_time += delta
		if recovery_time >= 1.0:
			recovery_time = 0.0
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
		return
	if movement != Vector2.ZERO and mode == &"rest":
		mode = &"walk"
		stats_changed.emit()
	var top_speed := movement_speed() * WALK_SCALE
	var response := BRAKING if movement.is_zero_approx() else ACCELERATION
	velocity = velocity.move_toward(movement * top_speed, response * delta)
	move_and_slide()
	var actual_speed := get_real_velocity().length()
	var clip := mode if actual_speed > 1.0 else &"idle"
	if mode == &"rest":
		clip = &"rest"
	var facing_input := movement if not movement.is_zero_approx() else velocity
	var pace := actual_speed / maxf(top_speed, 1.0)
	avatar.present(clip, facing_input, delta, pace)
