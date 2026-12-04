extends Node2D

const FormArt = preload("res://scripts/form_art.gd")
const RosterArt = preload("res://scripts/roster_art.gd")
const Sheets = preload("res://scripts/sprite_library.gd")
const TURN_MARGIN := PI / 8.0 + PI / 36.0
const REST_ART := preload("res://art/characters/rest_poses.png")
const SLEEP_CONTACT := preload("res://art/characters/sleep_contact.png")
const REST_CELL := 128
const REST_IDS := RosterArt.IDS + ["rot", "lilith"]
const CombatMotion = preload("res://scripts/combat_motion.gd")
const GAITS := [&"walk", &"run", &"crawl"]

var member: Dictionary
var traits: Array[StringName] = []
var form: StringName = &""
var rest_pose := 0
var rest_offset := Vector2.ZERO
var fainted := false
var displayed_rest := 0
var rest_time := 0.0
var rest_column := -1
var mounted := false
var gesture_time := 0.0
var hit_time := 0.0
var hit_direction := Vector2.ZERO
var body_motion := Vector2.ZERO
var body_lean := 0.0
var previous_gesture: StringName = &""
var animal_phase := 0.0
var saddle := Vector2.ZERO
var gait_phase := 0.0
var gait_pause := 1.0
var body_posture := 1.0
var motion_action: StringName = &"idle"
var heading := 1.0
var stride := 0.0
var facing := 0
var walking := false
var using_sheet := false
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	load_member_art()

func configure(profile: Dictionary) -> void:
	member = profile
	if is_node_ready():
		load_member_art()

func load_member_art() -> void:
	if not member.is_empty():
		sprite.sprite_frames = Sheets.get_frames(member.id)
		rest_column = REST_IDS.find(member.id)
		body_posture = 1.0
		gait_phase = 0.0
		gait_pause = 1.0
	present(&"idle", Vector2.ZERO, 0.0)

func present(action: StringName, direction: Vector2, delta: float, pace := 1.0) -> void:
	if direction.length_squared() > 0.001:
		var previous_direction := Vector2.DOWN.rotated(facing * PI / 4.0)
		if absf(previous_direction.angle_to(direction)) > TURN_MARGIN:
			facing = Sheets.facing_from_vector(direction)
		if facing not in [0, 4]:
			heading = -1.0 if facing in [1, 2, 3] else 1.0
	motion_action = action
	var next_rest := rest_pose if action == &"rest" and form == &"" and rest_column >= 0 else 0
	if displayed_rest != next_rest:
		displayed_rest = next_rest
		rest_time = 0.0
	rest_time = fposmod(rest_time + delta, 60.0)
	var seated := mounted and action in GAITS
	var chosen := &"idle" if seated else action
	var clip := Sheets.key(chosen, facing)
	var has_action_clip := sprite.sprite_frames != null and sprite.sprite_frames.has_animation(clip)
	if sprite.sprite_frames and not sprite.sprite_frames.has_animation(clip):
		if action in [&"run", &"crawl"]:
			clip = Sheets.key(&"walk", facing)
		if not sprite.sprite_frames.has_animation(clip):
			clip = Sheets.key(&"idle", facing)
	using_sheet = sprite.sprite_frames != null and sprite.sprite_frames.has_animation(clip)
	sprite.visible = using_sheet and form == &"" and displayed_rest == 0
	var dressed := using_sheet and sprite.sprite_frames.has_meta(clip)
	sprite.flip_h = dressed and RosterArt.mirrored(facing)
	if action != previous_gesture:
		gesture_time = 0.0
		previous_gesture = action
	gesture_time += delta
	hit_time = maxf(0.0, hit_time - delta)
	var hit := CombatMotion.recoil_weight(hit_time)
	var aim := Vector2.DOWN.rotated(facing * PI / 4.0)
	var thrust := combat_weight(action)
	body_motion = aim * thrust + hit_direction * (hit * 6.0)
	body_lean = aim.x * thrust * 0.014 + hit_direction.x * hit * 0.075
	sprite.self_modulate = Color.WHITE.lerp(CombatMotion.HIT_TINT, hit * 0.62)
	var posture := 0.81 if mounted else 1.0
	if displayed_rest == 0 and rest_pose > 0 and action == &"rest" and (dressed or not has_action_clip):
		posture = [1.0, 0.86, 0.72, 0.62][rest_pose]
	elif action == &"crawl" and (dressed or not has_action_clip):
		posture = 0.72
	var posture_step := 4.5 * delta
	body_posture = move_toward(body_posture, posture, posture_step)
	var cycle_rate := 17.0 if form == &"bat" else clampf(pace * 14.0, 4.0, 26.0)
	animal_phase = fposmod(animal_phase + delta * cycle_rate, TAU)
	saddle = FormArt.mount_seat(facing, animal_phase, seated, action == &"run") if mounted else Vector2.ZERO
	sprite.rotation = body_lean
	sprite.position = Vector2(0, -56.0 * body_posture).rotated(body_lean) + saddle + body_motion
	if using_sheet:
		var resolution := sprite.sprite_frames.get_frame_texture(clip, 0).get_width() / float(Sheets.CELL.x)
		var reach := maxf(0.0, thrust) / 8.0
		sprite.scale = Vector2(1.0 + reach * 0.045, body_posture * (1.0 - reach * 0.065)) / resolution
		sprite.position += Vector2(0, 56.0 * body_posture * reach * 0.065).rotated(body_lean)
		sprite.offset = Vector2(-32, 0) * resolution
		var moving_clip := action in GAITS and chosen == action and clip.get_slice("_", 0) in GAITS
		if moving_clip:
			present_gait(clip, delta, pace)
		else:
			gait_pause += delta
			if sprite.animation != clip or (not sprite.is_playing() and sprite.frame == 0):
				sprite.play(clip)
	else:
		walking = action in GAITS
		stride = stride + delta * 15.0 if walking else 0.0
	queue_redraw()

func present_gait(clip: StringName, delta: float, pace: float) -> void:
	var frames := sprite.sprite_frames.get_frame_count(clip)
	if gait_pause >= 0.18:
		gait_phase = 0.0
	gait_pause = 0.0
	# Measure the phase from actual travel so turning and changing gait keep the planted step.
	var cycles_per_second := sprite.sprite_frames.get_animation_speed(clip) / float(frames)
	gait_phase = fposmod(gait_phase + delta * cycles_per_second * clampf(pace, 0.0, 1.65), 1.0)
	if sprite.animation != clip:
		sprite.animation = clip
	sprite.pause()
	var frame := gait_phase * frames
	sprite.set_frame_and_progress(floori(frame), fposmod(frame, 1.0))

func combat_weight(action: StringName) -> float:
	if not CombatMotion.CONTACT.has(action):
		return 0.0
	var contact: float = CombatMotion.CONTACT[action]
	var reach := 8.0 if action == &"attack" else 5.0
	# Pull back, reach the contact pose, then return to the original footing.
	if gesture_time < contact:
		var windup := contact * 0.60
		return lerpf(0.0, -3.0, smoothstep(0.0, windup, gesture_time)) + (reach + 3.0) * smoothstep(windup, contact, gesture_time)
	return reach * (1.0 - smoothstep(contact, contact + 0.22, gesture_time))

func react_to_hit(away: Vector2) -> void:
	hit_direction = away
	hit_time = CombatMotion.RECOIL_TIME

func restart_clip() -> void:
	gesture_time = 0.0
	sprite.stop()

func _draw() -> void:
	if member.is_empty():
		return
	if form != &"":
		draw_form()
		return
	if displayed_rest > 0:
		draw_rest()
		return
	if mounted:
		FormArt.draw_mount(self, facing, animal_phase, motion_action in GAITS, motion_action == &"run")
	draw_attack_trace()
	draw_set_transform(saddle + body_motion)
	draw_traits()
	if using_sheet:
		if not mounted and sprite.scale.x < 1.0:
			draw_set_transform(Vector2(0, 1), 0, Vector2(1.0, 0.33))
			draw_circle(Vector2.ZERO, 11, Color("#18242180"), true, -1, true)
		return
	draw_set_transform(Vector2(0, 4), 0, Vector2(1.0, 0.43))
	draw_circle(Vector2.ZERO, 16, Color("#263b36a0"), true, -1, true)
	var color: Color = member.color
	var ink := Color("#27343b")
	var bob := -absf(sin(stride)) * 4.0
	var posture := 1.0 - rest_pose * 0.14
	draw_set_transform(Vector2(0, bob - 10 * posture) + saddle + body_motion, body_lean, Vector2(heading, posture))
	for side in [-1, 1]:
		draw_circle(Vector2(side * 7, 12 + side * sin(stride) * 2), 4.5, ink, true, -1, true)
	draw_circle(Vector2(0, 3), 12, color.darkened(0.28), true, -1, true)
	match member.race:
		1:
			draw_colored_polygon(PackedVector2Array([Vector2(-19, 10), Vector2(0, -9), Vector2(18, 10), Vector2(0, 14)]), Color("#714768"))
		2:
			for side in [-1, 1]:
				draw_colored_polygon(PackedVector2Array([Vector2(side * 4, -12), Vector2(side * 14, -23), Vector2(side * 15, -7)]), color.darkened(0.15))
	draw_circle(Vector2(0, -5), 14, color, true, -1, true)
	if member.race == 0:
		draw_line(Vector2(0, -17), Vector2(2, -25), Color("#446847"), 2, true)
		draw_circle(Vector2(5, -24), 4, Color("#e6e68c"), true, -1, true)
	elif member.race == 1:
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -13), Vector2(1, -19), Vector2(12, -13), Vector2(4, -9), Vector2(-2, -15)]), ink)
	draw_circle(Vector2(-3, -6), 1.8, ink, true, -1, true)
	draw_circle(Vector2(7, -6), 1.8, ink, true, -1, true)
	draw_arc(Vector2(2, -2), 3, 0, PI, 12, ink, 1.2, true)

func draw_attack_trace() -> void:
	if motion_action != &"attack":
		return
	var phase: float = (gesture_time - CombatMotion.CONTACT[&"attack"] + 0.025) / 0.13
	if phase <= 0.0 or phase >= 1.0:
		return
	var angle := Vector2.DOWN.rotated(facing * PI / 4.0).angle()
	var sweep := lerpf(-0.52, 0.52, phase) * heading
	var alpha := sin(PI * phase) * 0.78
	draw_set_transform(Vector2(0, -16) + saddle + body_motion * 0.5, 0.0, Vector2(1.0, 0.67))
	draw_arc(Vector2.ZERO, 28.0, angle + sweep - 0.57, angle + sweep + 0.42, 14, Color("#d99364", alpha), 2.2, true)
	draw_arc(Vector2.ZERO, 28.0, angle + sweep - 0.21, angle + sweep + 0.40, 10, Color("#ffdfac", alpha), 1.1, true)

func draw_rest() -> void:
	var horizontal := displayed_rest >= 2
	var settling := 1.0 - smoothstep(0.0, 0.20, rest_time)
	var breath := (1.0 - cos(rest_time * TAU / 2.5)) * 0.5
	var anchor := rest_offset
	var sleeping_pose := displayed_rest == 3
	var raised := settling * (1.5 if horizontal else 4.0) if not sleeping_pose else 0.0
	var angle := settling * (0.035 if horizontal else 0.09) * heading if not sleeping_pose else 0.0
	var target := Rect2(-32, -56, 64, 64)
	var source := Rect2(rest_column * REST_CELL, (displayed_rest - 1) * REST_CELL, REST_CELL, REST_CELL)
	if not sleeping_pose:
		var shadow_center := anchor + Vector2(0, -3.0 if horizontal else 0.0)
		draw_set_transform(shadow_center, 0.0, Vector2(1.0, 0.30 if horizontal else 0.36))
		draw_circle(Vector2.ZERO, 20.0 if horizontal else 13.0, Color("#18242158"))
	else:
		draw_set_transform(anchor, 0.0, Vector2(heading, 1.0))
		var shadow_source := Rect2(source.position.x, 0, REST_CELL, REST_CELL)
		draw_texture_rect_region(SLEEP_CONTACT, target, shadow_source)
	# The sleeping sprite's baseline is local y=0. Scaling above it keeps the body planted.
	var breath_amount := 0.012 if displayed_rest == 3 else (0.022 if horizontal else 0.035)
	draw_set_transform(anchor + Vector2(0, -raised), angle, Vector2(heading, 1.0 + breath * breath_amount))
	draw_texture_rect_region(REST_ART, target, source)
	var trait_offset := Vector2(8.0 * heading, 23.0) if horizontal else Vector2(0, 9.0)
	draw_set_transform(anchor + trait_offset - Vector2(0, raised))
	draw_traits()
	draw_set_transform(anchor)
	if displayed_rest == 3 and not fainted and rest_time >= 0.32:
		var rise := fposmod(rest_time - 0.32, 1.8) / 1.8
		var point := Vector2(13.0 * heading, -22.0) + Vector2(7.0 * heading, -12.0) * rise
		var color := Color("#d5ddb6", (1.0 - rise) * 0.86)
		draw_polyline(PackedVector2Array([point, point + Vector2(4, 0), point + Vector2(0, 4),
			point + Vector2(4, 4)]), color, 1.1, true)

func draw_traits() -> void:
	if &"ears" in traits or &"antlers" in traits:
		for side in [-1, 1]:
			draw_line(Vector2(side * 6, -43), Vector2(side * 11, -53), Color("#bfab83"), 2.0, true)
	if &"hat" in traits:
		draw_rect(Rect2(-8, -45, 16, 2), Color("#9e7f58"))
	if &"frog" in traits:
		draw_circle(Vector2(10, -27), 2.0, Color("#9dcc72"))
	if &"tail" in traits or &"wool" in traits or &"tusks" in traits:
		draw_circle(Vector2(-11 * heading, -14), 3.0, Color("#d9bd94"))

func draw_form() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 13 if form == &"bat" else 21, Color("#18242166"), true, -1, true)
	draw_set_transform(body_motion, body_lean, Vector2(heading, 1.0))
	var tint := Color.WHITE.lerp(CombatMotion.HIT_TINT, CombatMotion.recoil_weight(hit_time) * 0.62)
	FormArt.draw_on(self, form, animal_phase, motion_action in GAITS or motion_action == &"attack", false, tint)
