extends CharacterBody2D

const CombatMotion = preload("res://scripts/combat_motion.gd")
const FormArt = preload("res://scripts/form_art.gd")
const ART := preload("res://art/characters/inhabitants.png")
const ART_ORDER := [&"hare", &"deer", &"fox", &"frog", &"boar", &"sheep", &"mira", &"oren", &"elara", &"rowan"]
const FAUNA_ART := preload("res://art/characters/fauna_steps.png")
const FAUNA_ORDER := [&"deer", &"fox", &"frog", &"boar", &"sheep"]
const FAUNA_CADENCE := {
	&"deer": 0.18, &"fox": 0.29, &"frog": 0.31, &"boar": 0.21, &"sheep": 0.24,
	&"duck": 0.26, &"otter": 0.30, &"pheasant": 0.33, &"goat": 0.19,
	&"fennec": 0.29, &"scorpion": 0.39, &"snow_hare": 0.26, &"snow_wolf": 0.18,
	&"tiger": 0.23, &"macaque": 0.28, &"parrot": 0.32, &"monitor": 0.31,
}
const REGIONAL_ART := preload("res://art/characters/regional_fauna.png")
const REGIONAL_ORDER := [&"duck", &"otter", &"pheasant", &"goat", &"fennec", &"scorpion", &"snow_hare", &"snow_wolf"]
const JUNGLE_ART := preload("res://art/characters/jungle_fauna.png")
const JUNGLE_ORDER := [&"tiger", &"macaque", &"parrot", &"monitor"]
const TIGER_TERRITORY := 310.0
const TIGER_WARNING := 0.46
const TIGER_STRIKE_RADIUS := 21.0
const TIGER_RECOVERY := 1.35
const TIGER_ANIMATION := 0.24
const TIGER_SIGHT_MEMORY := 0.6
const COUNTER_SPECIES := [&"boar", &"oren", &"scorpion", &"snow_wolf"]
const CELL := 96
const RESIDENT_ART := preload("res://art/characters/resident_steps.png")
const RESIDENT_ORDER := [&"mira", &"oren", &"elara", &"rowan"]
const HOP_ART := preload("res://art/characters/hare_hop.png")
static var hop_frames: Array[AtlasTexture] = []
static var resident_frames: Dictionary = {}
static var fauna_frames: Dictionary = {}
static var regional_frames: Dictionary = {}

static var textures: Dictionary = {}

const DATA := {
	&"horse": ["말", 10, 42.0, ""],
	&"hare": ["토끼", 4, 57.0, ""],
	&"deer": ["사슴", 7, 64.0, ""],
	&"fox": ["여우", 6, 65.0, ""],
	&"frog": ["개구리", 3, 36.0, ""],
	&"boar": ["멧돼지", 10, 52.0, ""],
	&"sheep": ["양", 6, 40.0, ""],
	&"duck": ["청둥오리", 4, 43.0, ""],
	&"otter": ["수달", 6, 65.0, ""],
	&"pheasant": ["꿩", 4, 62.0, ""],
	&"goat": ["산양", 8, 54.0, ""],
	&"fennec": ["사막여우", 5, 70.0, ""],
	&"scorpion": ["모래전갈", 7, 43.0, ""],
	&"snow_hare": ["눈토끼", 4, 66.0, ""],
	&"snow_wolf": ["설원늑대", 12, 72.0, ""],
	&"tiger": ["호랑이", 16, 78.0, ""],
	&"macaque": ["정글원숭이", 6, 65.0, ""],
	&"parrot": ["비취앵무", 4, 60.0, ""],
	&"monitor": ["왕도마뱀", 8, 52.0, ""],
	&"mira": ["미라", 7, 34.0, "등불이 밝힌 길을 따라 동쪽으로 가면 가시덤불 언덕이 나와요."],
	&"oren": ["오렌", 10, 44.0, "나는 등불 마을 경비원이에요. 초원의 양 떼를 놀라게 하지 말아 주세요."],
	&"elara": ["엘라라", 7, 33.0, "남쪽 길은 이끼물 습지로 이어져요. 갈대 옆에는 개구리가 모인답니다."],
	&"rowan": ["로완", 8, 35.0, "남동쪽으로 가면 달꽃 초원에서 양 떼를 만날 수 있어요."],
}
const INK := Color("#322d31")

var spawn_index := -1
var ridden := false
var task: CharacterBody2D
var carrier: CharacterBody2D
var fetching := false
var task_seconds := 0.0

var kind: StringName
var player: CharacterBody2D
var home: Vector2
var title: String
var dialogue: String
var health: float
var max_health: int
var speed: float
var regional := false
var counterattacks := false
var hunting := false
var strike_windup := 0.0
var strike_point := Vector2.ZERO
var strike_animation := 0.0
var sight_memory := 0.0
var texture: AtlasTexture
var ally_slot := -1
var subdued := false
var marked := false
var alert := false
var retaliation := 0.0
var decision_timer := 0.0
var conversation_time := 0.0
var goal := Vector2.ZERO
var stride := 0.0
var moving := false
var startled := false
var startle_time := 0.0
var hit_time := 0.0
var impact := Vector2.ZERO
var facing := 1.0
var avoidance := 0.0
var detour_side := 1.0
var stride_speed := 0.0
var rest_time := 0.0
var turn_time := 0.0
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
	var jungle := kind in JUNGLE_ORDER
	regional = jungle or kind in REGIONAL_ORDER
	counterattacks = kind == &"tiger" or kind in COUNTER_SPECIES
	if regional:
		cache_steps(regional_frames, JUNGLE_ORDER if jungle else REGIONAL_ORDER, JUNGLE_ART if jungle else REGIONAL_ART)
		texture = regional_frames[kind][0]
	elif kind != &"horse" and not textures.has(kind):
		var index := ART_ORDER.find(kind)
		var atlas := AtlasTexture.new()
		atlas.atlas = ART
		atlas.region = Rect2(Vector2(index % 5, floori(index / 5.0)) * CELL, Vector2.ONE * CELL)
		atlas.filter_clip = true
		textures[kind] = atlas
	if not regional:
		texture = textures.get(kind)
	if kind == &"hare" and hop_frames.is_empty():
		for frame in 4:
			var atlas := AtlasTexture.new()
			atlas.atlas = HOP_ART
			atlas.region = Rect2(frame * CELL, 0, CELL, CELL)
			atlas.filter_clip = true
			hop_frames.append(atlas)
	cache_steps(resident_frames, RESIDENT_ORDER, RESIDENT_ART)
	cache_steps(fauna_frames, FAUNA_ORDER, FAUNA_ART)
	collision_layer = 2
	collision_mask = 5
	motion_mode = MOTION_MODE_FLOATING
	var feet := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	feet.shape = circle
	add_child(feet)

func cache_steps(cache: Dictionary, order: Array, sheet: Texture2D) -> void:
	var column := order.find(kind)
	if column < 0 or cache.has(kind):
		return
	var frames: Array[AtlasTexture] = []
	for row in 2:
		var art := AtlasTexture.new()
		art.atlas = sheet
		art.region = Rect2(column * CELL, row * CELL, CELL, CELL)
		art.filter_clip = true
		frames.append(art)
	cache[kind] = frames

func is_resident() -> bool:
	return not dialogue.is_empty()

func begin_conversation() -> void:
	conversation_time = 4.0
	velocity = Vector2.ZERO
	moving = false
	stride = 0.0
	if absf(player.position.x - position.x) > 2.0:
		facing = signf(player.position.x - position.x)
	queue_redraw()

func receive_hit(amount: float, attacker: Node2D = null) -> void:
	conversation_time = 0.0
	hit_time = CombatMotion.RECOIL_TIME
	var source := attacker if is_instance_valid(attacker) else player
	impact = source.position.direction_to(position)
	health = maxf(0.0, health - amount)
	alert = true
	subdued = health == 0
	if subdued:
		stop_hunting()
		strike_animation = 0.0
		velocity = Vector2.ZERO
	queue_redraw()

func recruit(slot: int) -> void:
	ally_slot = slot
	stop_hunting()
	strike_animation = 0.0
	subdued = false
	alert = false
	health = max_health
	queue_redraw()

func assign_task(target: CharacterBody2D, fetch: bool) -> void:
	task = target
	fetching = fetch
	task_seconds = 12.0

func cancel_task() -> void:
	if is_instance_valid(task) and task.carrier == self:
		task.carrier = null
	task = null
	task_seconds = 0.0

func task_goal(delta: float) -> Vector2:
	task_seconds -= delta
	if not is_instance_valid(task) or task_seconds <= 0.0 or task.ally_slot >= 0:
		cancel_task()
		return position
	if task.carrier == self:
		if position.distance_to(player.position) < 42.0:
			cancel_task()
			return position
		return player.position
	if task.subdued:
		cancel_task()
		return position
	if position.distance_to(task.position) < 21.0 and has_route_to(task.position):
		if fetching and not is_instance_valid(task.carrier):
			task.receive_hit(task.health, self)
			task.carrier = self
		elif not fetching and retaliation <= 0.0:
			task.receive_hit(1, self)
			retaliation = 0.75
		return position
	return task.position

func has_route_to(point: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(position, point, 5, [player.get_rid()])).is_empty()

func stop_hunting() -> void:
	hunting = false
	strike_windup = 0.0
	sight_memory = 0.0

func hunt_player(distance: float, delta: float) -> bool:
	if ally_slot >= 0 or kind != &"tiger":
		return false
	if home.distance_to(player.position) > TIGER_TERRITORY or position.distance_to(home) > TIGER_TERRITORY or player.faint_time > 0.0 or player.form() == &"bat":
		stop_hunting()
	elif hunting:
		sight_memory = TIGER_SIGHT_MEMORY if has_route_to(player.position) else sight_memory - delta
		if distance >= 220.0 or sight_memory <= 0.0:
			stop_hunting()
	elif distance < (65.0 if player.mode == &"crawl" else 138.0) and has_route_to(player.position):
		hunting = true
		sight_memory = TIGER_SIGHT_MEMORY
		startle_time = 0.47
	return hunting

func aim_tiger_strike() -> void:
	strike_point = player.position
	var aim := strike_point - position
	if absf(aim.x) > 2.0:
		facing = signf(aim.x)
	strike_windup = TIGER_WARNING

func advance_tiger_strike(delta: float) -> void:
	strike_windup = maxf(0.0, strike_windup - delta)
	if strike_windup > 0.0:
		return
	strike_animation = TIGER_ANIMATION
	retaliation = TIGER_RECOVERY
	if player.position.distance_squared_to(strike_point) <= TIGER_STRIKE_RADIUS * TIGER_STRIKE_RADIUS and position.distance_to(player.position) <= 45.0:
		player.try_receive_counter(self)

func _physics_process(delta: float) -> void:
	if hit_time > 0.0 or startle_time > 0.0 or strike_animation > 0.0:
		hit_time = maxf(0.0, hit_time - delta)
		startle_time = maxf(0.0, startle_time - delta)
		strike_animation = maxf(0.0, strike_animation - delta)
		queue_redraw()
	if ridden:
		position = player.position
		return
	if is_instance_valid(carrier):
		position = carrier.position
		queue_redraw()
		return
	if not is_instance_valid(player) or player.inside or subdued:
		if hunting:
			stop_hunting()
			queue_redraw()
		return
	var distance := position.distance_to(player.position)
	if ally_slot == -1 and distance > 920.0:
		if hunting:
			stop_hunting()
			queue_redraw()
		return
	if conversation_time > 0.0:
		conversation_time = maxf(0.0, conversation_time - delta)
		if position.distance_to(player.position) < 135.0:
			return
		conversation_time = 0.0
	retaliation = maxf(0.0, retaliation - delta)
	decision_timer -= delta
	var direction := Vector2.ZERO
	var pace := speed
	var pursuing := hunt_player(distance, delta)
	var scare_range := 38.0 if player.mode == &"crawl" else 79.0
	if startled:
		scare_range += 22.0
	var scared := kind != &"tiger" and ally_slot < 0 and not is_resident() and distance < scare_range
	if kind in [&"hare", &"snow_hare"] and scared and not startled:
		startle_time = 0.37
	startled = scared
	if ally_slot >= 0 and is_instance_valid(task):
		direction = position.direction_to(task_goal(delta))
		pace = maxf(110.0, speed * 1.8)
	elif ally_slot >= 0:
		var heading: Vector2 = Vector2.DOWN.rotated(player.avatar.facing * PI / 4.0)
		var distance_back := 42.0 + 17.0 * floorf(ally_slot / 2.0)
		var side := -1.0 if ally_slot % 2 == 0 else 1.0
		var target := player.position - heading * distance_back + heading.orthogonal() * side * 19.0
		if distance > 300.0:
			position = player.position
			velocity = Vector2.ZERO
			reset_physics_interpolation()
		if position.distance_to(target) > 14.0:
			direction = position.direction_to(target)
			pace = maxf(76.0, player.velocity.length() * 1.08)
	elif pursuing:
		if strike_windup > 0.0:
			advance_tiger_strike(delta)
		elif retaliation <= 0.0 and startle_time <= 0.0 and distance <= 28.0 and has_route_to(player.position):
			aim_tiger_strike()
		elif distance > 28.0 and strike_animation <= 0.0:
			direction = position.direction_to(player.position)
			pace *= 1.35
	elif kind != &"tiger" and alert and counterattacks and distance < 205.0:
		if distance > 27.0:
			direction = position.direction_to(player.position)
			pace *= 1.45
		elif retaliation <= 0.0 and player.try_receive_counter(self):
			retaliation = 1.45
	elif scared:
		direction = player.position.direction_to(position)
		pace *= 1.38
	else:
		if decision_timer <= 0.0:
			goal = home + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(15.0, 63.0)
			decision_timer = rng.randf_range(2.0, 4.5)
		var remaining := position.distance_to(goal)
		if remaining > 5.0 and goal != Vector2.ZERO:
			direction = position.direction_to(goal)
			pace = minf(pace * 0.53, remaining * 4.0)
	var moving_toward := steer(direction, delta)
	var braking := moving_toward.is_zero_approx()
	velocity = velocity.move_toward(moving_toward * pace, (600.0 if braking else 460.0) * delta)
	if braking and kind == &"tiger" and (strike_windup > 0.0 or strike_animation > 0.0):
		velocity = Vector2.ZERO
	move_and_slide()
	update_stride(get_real_velocity(), direction, delta)
	queue_redraw()

func steer(direction: Vector2, delta: float) -> Vector2:
	avoidance = maxf(0.0, avoidance - delta)
	if direction.is_zero_approx():
		return direction
	var probe := 16.0
	if avoidance <= 0.0 and not test_move(transform, direction * probe):
		return direction
	# Hold a clear detour briefly so a slide along a wall cannot flip the sprite every tick.
	var side := detour_side if avoidance > 0.0 else (1.0 if direction.cross(velocity) >= 0.0 else -1.0)
	for turn: float in [side * 0.95, side * 1.45, -side * 0.95, -side * 1.45]:
		var candidate := direction.rotated(turn)
		if not test_move(transform, candidate * probe):
			detour_side = signf(turn)
			if avoidance <= 0.0:
				avoidance = 0.26
			return candidate
	return direction if not test_move(transform, direction * probe) else Vector2.ZERO

func update_stride(motion: Vector2, intended: Vector2, delta: float) -> void:
	var actual_speed := motion.length()
	stride_speed = move_toward(stride_speed, actual_speed, 460.0 * delta)
	var horizontal := motion.x
	var clear_turn := absf(horizontal) > maxf(8.0, actual_speed * 0.32) and intended.x * horizontal > 0.0
	if clear_turn and signf(horizontal) != facing:
		turn_time += delta
		if turn_time >= 0.075:
			facing = signf(horizontal)
			turn_time = 0.0
	else:
		turn_time = 0.0
	moving = stride_speed > (4.0 if moving else 8.0)
	if moving:
		rest_time = 0.0
		var cadence: float = FAUNA_CADENCE.get(kind, 0.29 if kind == &"hare" else 0.23)
		stride = fposmod(stride + minf(stride_speed * cadence, 28.0) * delta, TAU)
	else:
		rest_time += delta
		if rest_time >= 0.16:
			stride = 0.0

func _draw() -> void:
	if ridden:
		return
	var hop_frame := mini(3, int(stride / TAU * 4.0))
	var hopping := kind == &"hare" and moving and not subdued and not hop_frames.is_empty()
	var walking_resident := is_resident() and moving and not subdued
	var moving_fauna := moving and not subdued and fauna_frames.has(kind)
	var current_art := texture
	if hopping:
		current_art = hop_frames[hop_frame]
	elif walking_resident:
		current_art = resident_frames[kind][hop_frame % 2]
	elif moving_fauna:
		current_art = fauna_frames[kind][0 if hop_frame in [0, 3] else 1]
	var hop_lift := (1.0 - cos(stride)) * 0.5
	var bob := -hop_lift * 5.5 if hopping else (-absf(sin(stride)) * 0.9 if moving else 0.0)
	if regional and moving and not subdued:
		current_art = regional_frames[kind][1 if hop_frame in [1, 2] else 0]
		if kind in [&"snow_hare", &"macaque"]:
			bob = -hop_lift * 5.0
		elif kind == &"scorpion":
			bob = 0.0
	if moving_fauna:
		bob = -hop_lift * 4.0 if kind == &"frog" else -absf(sin(stride)) * 0.9
	draw_set_transform(Vector2(0, 2), 0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 12.0, Color("#18282791"))
	if marked:
		draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, Color("#efce8a"), 1.4, true)
	if strike_windup > 0.0:
		var elapsed := 1.0 - strike_windup / TIGER_WARNING
		var ring := strike_point - position
		draw_set_transform(ring, 0, Vector2(1.0, 0.64))
		draw_circle(Vector2.ZERO, TIGER_STRIKE_RADIUS, Color("#e66b4540"))
		draw_arc(Vector2.ZERO, TIGER_STRIKE_RADIUS, 0, TAU, 32, Color("#ffd091"), 1.25, true)
		if elapsed > 0.03:
			draw_arc(Vector2.ZERO, TIGER_STRIKE_RADIUS, -PI * 0.5, -PI * 0.5 + TAU * elapsed, 24, Color("#f27455"), 3.0, true)
	var hit := CombatMotion.recoil_weight(hit_time)
	var recoil := impact * (hit * 5.5)
	var posture := 0.71 if subdued else 1.0
	if strike_windup > 0.0:
		posture = 0.84
	elif strike_animation > 0.0:
		current_art = regional_frames[kind][1]
		recoil += position.direction_to(strike_point) * sin(strike_animation / TIGER_ANIMATION * PI) * 14.0
	draw_set_transform(Vector2(0, bob + (6.0 if subdued else 0.0)) + recoil, impact.x * hit * 0.075, Vector2(facing, posture * (1.0 - 0.12 * hit)))
	var tint: Color = [Color("#bad4a9"), Color("#c8aedf"), Color("#c2d4e0")][player.member.race] if ally_slot >= 0 else Color.WHITE
	if hit_time > 0.0:
		tint = tint.lerp(CombatMotion.HIT_TINT, hit * 0.67)
	if kind == &"horse":
		FormArt.draw_on(self, &"horse", stride, moving, startled, tint)
	else:
		var size := 60.0 if kind == &"tiger" else 48.0
		draw_texture_rect(current_art, Rect2(-size * 0.5, -size * 88.0 / CELL, size, size), false, tint)
	draw_set_transform(Vector2.ZERO)
	if (startle_time > 0.0 or hunting) and not subdued and hit_time <= 0.0:
		var height := -56.0 if kind == &"tiger" else -37.0
		var warning := Color("#f39472") if hunting and startle_time <= 0.0 else Color("#ffe2a2")
		draw_circle(Vector2(0, height + 5), 8.0, INK, true, -1, true)
		draw_rect(Rect2(-1, height, 2, 6), warning)
		draw_circle(Vector2(0, height + 9), 1.4, warning)
	if subdued:
		draw_arc(Vector2(0, -25), 7.0, 0.0, PI, 12, Color("#f6d597"), 1.4, true)
	if ally_slot >= 0 or subdued:
		draw_circle(Vector2(0, -45 if is_resident() else -30), 3.0, Color("#b3dd96") if ally_slot >= 0 else Color("#f6d597"))
	elif health < max_health:
		var y := -45.0 if is_resident() else -30.0
		draw_rect(Rect2(-12, y, 24, 3), INK)
		draw_rect(Rect2(-12, y, 24.0 * health / max_health, 3), Color("#cf8274"))
