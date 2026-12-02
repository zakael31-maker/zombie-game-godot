extends CharacterBody2D

const SPEED_SCALE := 2.6
var member: Dictionary
var stick: Control
@onready var avatar = $Avatar

func _ready() -> void:
	avatar.configure(member)

func _physics_process(delta: float) -> void:
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var movement: Vector2 = stick.direction if stick.direction != Vector2.ZERO else keys
	velocity = movement * float(member.speed) * SPEED_SCALE
	move_and_slide()
	avatar.update_motion(get_real_velocity(), delta)
