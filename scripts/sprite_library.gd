extends RefCounted
## Loads shared directional animations from the art contract in ART_SPEC.md.

const RosterArt = preload("res://scripts/roster_art.gd")
const CELL := Vector2i(64, 64)
const DIRECTIONS := [&"s", &"sw", &"w", &"nw", &"n", &"ne", &"e", &"se"]
const CLIPS := {
	&"idle": [4, 5.0, true],
	&"walk": [6, 10.0, true],
	&"run": [8, 14.0, true],
	&"crawl": [6, 8.0, true],
	&"attack": [6, 12.0, false],
	&"eat": [6, 10.0, false],
	&"rest": [4, 4.0, true],
}

static var cache: Dictionary = {}

static func get_frames(character_id: String) -> SpriteFrames:
	if cache.has(character_id):
		return cache[character_id]
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for action: StringName in CLIPS:
		var clip: Array = CLIPS[action]
		var path := "res://art/characters/%s/%s.png" % [character_id, action]
		if not ResourceLoader.exists(path, "Texture2D"):
			if RosterArt.supports(character_id):
				add_roster_clip(frames, character_id, action, clip)
			continue
		var sheet := load(path) as Texture2D
		var count: int = clip[0]
		var expected := Vector2i(CELL.x * count, CELL.y * DIRECTIONS.size())
		var size := Vector2i(sheet.get_size()) if sheet else Vector2i.ZERO
		if size != expected and size != expected * 2:
			push_warning("%s must be %s or %s pixels" % [path, expected, expected * 2])
			continue
		var cell := CELL * (2 if size == expected * 2 else 1)
		for row in DIRECTIONS.size():
			var animation := key(action, row)
			frames.add_animation(animation)
			frames.set_animation_speed(animation, clip[1])
			frames.set_animation_loop(animation, clip[2])
			for column in count:
				var frame := AtlasTexture.new()
				frame.atlas = sheet
				frame.region = Rect2(Vector2i(column, row) * cell, cell)
				frame.filter_clip = true
				frames.add_frame(animation, frame)
	cache[character_id] = frames
	return frames

static func add_roster_clip(frames: SpriteFrames, character_id: String, action: StringName, clip: Array) -> void:
	for direction in DIRECTIONS.size():
		var animation := key(action, direction)
		frames.add_animation(animation)
		frames.set_meta(animation, true)
		frames.set_animation_speed(animation, clip[1])
		frames.set_animation_loop(animation, clip[2])
		for pose: int in RosterArt.POSES[action]:
			if action == &"walk" or action == &"run":
				frames.add_frame(animation, RosterArt.gait_frame(character_id, direction, action, pose))
			else:
				frames.add_frame(animation, RosterArt.frame(character_id, direction, pose))

static func key(action: StringName, direction: int) -> StringName:
	return StringName("%s_%s" % [action, DIRECTIONS[direction]])

static func facing_from_vector(vector: Vector2) -> int:
	return posmod(roundi(Vector2.DOWN.angle_to(vector) / (PI / 4.0)), DIRECTIONS.size())
