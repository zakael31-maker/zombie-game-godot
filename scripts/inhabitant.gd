extends CharacterBody2D

const ART := preload("res://art/characters/inhabitants.png")
const ART_ORDER := [&"hare", &"deer", &"fox", &"frog", &"boar", &"sheep", &"mira", &"oren", &"elara", &"rowan"]
const CELL := 96

static var textures: Dictionary = {}

const DATA := {
	&"hare": ["Hare", 4, 57.0, ""],
	&"deer": ["Deer", 7, 64.0, ""],
	&"fox": ["Fox", 6, 65.0, ""],
	&"frog": ["Frog", 3, 36.0, ""],
	&"boar": ["Boar", 10, 52.0, ""],
	&"sheep": ["Sheep", 6, 40.0, ""],
	&"mira": ["Mira", 7, 34.0, "Follow the lantern road east for Briar Hills."],
	&"oren": ["Oren", 10, 44.0, "I guard Lantern Village. Please mind the flock."],
	&"elara": ["Elara", 7, 33.0, "The south trail leads to Mosswater. Frogs gather near the reeds."],
	&"rowan": ["Rowan", 8, 35.0, "If you head southeast, you can find the Moonflower flock."],
}
const INK := Color("#322d31")

var kind: StringName
var player: CharacterBody2D
var home: Vector2
var title: String
var dialogue: String
var health: int
var max_health: int
var speed: float
var texture: AtlasTexture
var ally_slot := -1
var subdued := false
var marked := false
var alert := false
var retaliation := 0.0
var decision_timer := 0.0
var goal := Vector2.ZERO
var stride := 0.0
var facing := 1.0
var avoidance := 0.0
var rng := RandomNumberGenerator.new()

func configure(species: StringName, at: Vector2, actor: CharacterBody2D, seed_value: int) -> void:
	kind = species
	home = at
	position = at
	player = actor
	rng.seed = seed_value
	var profile: Array = DATA[kind]
	title = profile[0]
	max_health = profile[1]
	health = max_health
	speed = profile[2]
	dialogue = profile[3]
	if not textures.has(kind):
		var index := ART_ORDER.find(kind)
		var atlas := AtlasTexture.new()
		atlas.atlas = ART
		atlas.region = Rect2(Vector2(index % 5, floori(index / 5.0)) * CELL, Vector2.ONE * CELL)
		atlas.filter_clip = true
		textures[kind] = atlas
	texture = textures[kind]
	collision_layer = 2
	collision_mask = 1
	motion_mode = MOTION_MODE_FLOATING
	var feet := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	feet.shape = circle
	add_child(feet)

func is_resident() -> bool:
	return not dialogue.is_empty()

func receive_hit(amount: int) -> void:
	health = maxi(0, health - amount)
	alert = true
	subdued = health == 0
	if subdued:
		velocity = Vector2.ZERO
	queue_redraw()

func recruit(slot: int) -> void:
	ally_slot = slot
	subdued = false
	alert = false
	health = max_health
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or subdued:
		return
	var distance := position.distance_to(player.position)
	if ally_slot == -1 and distance > 920.0:
		return
	retaliation = maxf(0.0, retaliation - delta)
	decision_timer -= delta
	var direction := Vector2.ZERO
	var pace := speed
	if ally_slot >= 0:
		var heading: Vector2 = Vector2.DOWN.rotated(player.avatar.facing * PI / 4.0)
		var distance_back := 42.0 + 17.0 * floorf(ally_slot / 2.0)
		var side := -1.0 if ally_slot % 2 == 0 else 1.0
		var target := player.position - heading * distance_back + heading.orthogonal() * side * 19.0
		if distance > 300.0:
			position = player.position
		if position.distance_to(target) > 14.0:
			direction = position.direction_to(target)
			pace = maxf(76.0, player.velocity.length() * 1.08)
	elif alert and (kind == &"boar" or kind == &"oren") and distance < 205.0:
		if distance > 27.0:
			direction = position.direction_to(player.position)
			pace *= 1.45
		elif retaliation <= 0.0 and player.try_receive_counter(self):
			retaliation = 1.45
	elif not is_resident() and distance < (38.0 if player.mode == &"crawl" else 79.0):
		direction = player.position.direction_to(position)
		pace *= 1.38
	else:
		if decision_timer <= 0.0:
			goal = home + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(15.0, 63.0)
			decision_timer = rng.randf_range(2.0, 4.5)
		if position.distance_to(goal) > 5.0 and goal != Vector2.ZERO:
			direction = position.direction_to(goal)
			pace *= 0.53
	if not direction.is_zero_approx():
		if test_move(transform, direction * 17.0):
			avoidance = 0.85 if avoidance <= 0.0 else avoidance
		if avoidance > 0.0:
			var turn := 0.85 if (get_instance_id() % 2) == 0 else -0.85
			direction = direction.rotated(turn)
			avoidance = maxf(0.0, avoidance - delta)
	velocity = direction * pace
	move_and_slide()
	var motion := get_real_velocity()
	if absf(motion.x) > 4.0:
		facing = signf(motion.x)
	stride = fposmod(stride + motion.length() * delta * 0.23, TAU) if motion.length_squared() > 4.0 else 0.0
	queue_redraw()

func _draw() -> void:
	var bob := -roundf(absf(sin(stride)) * 2.0)
	draw_set_transform(Vector2(0, 2), 0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 12.0, Color("#18282791"))
	if marked:
		draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, Color("#efce8a"), 1.4, true)
	draw_set_transform(Vector2(0, bob + (6.0 if subdued else 0.0)), 0, Vector2(facing, 0.71 if subdued else 1.0))
	var tint := Color("#bad4a9") if ally_slot >= 0 else Color.WHITE
	draw_texture_rect(texture, Rect2(-24, -44, 48, 48), false, tint)
	draw_set_transform(Vector2.ZERO)
	if ally_slot >= 0 or subdued:
		draw_circle(Vector2(0, -45 if is_resident() else -30), 3.0, Color("#b3dd96") if ally_slot >= 0 else Color("#f6d597"))
	elif health < max_health:
		var y := -45.0 if is_resident() else -30.0
		draw_rect(Rect2(-12, y, 24, 3), INK)
		draw_rect(Rect2(-12, y, 24.0 * health / max_health, 3), Color("#cf8274"))
