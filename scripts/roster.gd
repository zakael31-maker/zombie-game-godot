extends RefCounted

const RACES := ["Zombie", "Vampire", "Werewolf"]
const MEMBERS := [
	["sprout", "Sprout", 46, 1, 12, "9ed682", 0],
	["zip", "Zip", 66, 1, 9, "b8dd72", 0],
	["mungchi", "Mungchi", 44, 5, 16, "80bb97", 0],
	["meow", "Meow", 54, 1, 10, "b5e0a5", 0],
	["bat", "Bat", 48, 1, 12, "bca5eb", 1],
	["moon", "Moon", 66, 1, 9, "e4b5df", 1],
	["count", "Little Count", 44, 5, 16, "a8adf3", 1],
	["rose", "Rose", 54, 1, 10, "e8a7c1", 1],
	["wolf", "Wolf", 48, 2, 12, "dfab76", 2],
	["dash", "Dash", 68, 1, 9, "e6c18e", 2],
	["bear", "Bear", 42, 6, 17, "bd907d", 2],
	["fluff", "Fluff", 54, 1, 10, "e1d7c9", 2],
	["rot", "Rot", 44, 3, 15, "b0b2a2", 0],
	["lilith", "Lilith", 62, 2, 10, "c49dbb", 1],
]

static func featured_members() -> Array[int]:
	var picks: Array[int] = []
	for index in MEMBERS.size():
		if MEMBERS[index][0] in ["rot", "lilith"]:
			picks.append(index)
	return picks

static func by_id(id: String) -> Dictionary:
	for index in MEMBERS.size():
		if MEMBERS[index][0] == id:
			return get_member(index)
	return get_member(0)

static func members_of(race: int) -> Array[int]:
	var indices: Array[int] = []
	for index in MEMBERS.size():
		if MEMBERS[index][6] == race:
			indices.append(index)
	return indices

static func get_member(index: int) -> Dictionary:
	var entry: Array = MEMBERS[index]
	var power: int = entry[3]
	return {
		"id": entry[0], "name": entry[1], "speed": entry[2], "power": power,
		"hp": entry[4] + floori(power / 3.0),
		"race": entry[6], "color": Color.html(entry[5]),
	}

static func panel(color: Color, radius: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(2 if border.a > 0.0 else 0)
	return box
