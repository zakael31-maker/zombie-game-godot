extends CharacterBody2D

signal stats_changed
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

func _physics_process(delta: float) -> void:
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
