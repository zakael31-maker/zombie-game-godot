extends RefCounted

const RACES := ["Zombie", "Vampire", "Werewolf"]
const MEMBERS := [
	["sprout", "Sprout", 46, 1, 12, "9ed682"],
	["zip", "Zip", 66, 1, 9, "b8dd72"],
	["mungchi", "Mungchi", 44, 5, 16, "80bb97"],
	["meow", "Meow", 54, 1, 10, "b5e0a5"],
	["bat", "Bat", 48, 1, 12, "bca5eb"],
	["moon", "Moon", 66, 1, 9, "e4b5df"],
	["count", "Little Count", 44, 5, 16, "a8adf3"],
	["rose", "Rose", 54, 1, 10, "e8a7c1"],
	["wolf", "Wolf", 48, 2, 12, "dfab76"],
	["dash", "Dash", 68, 1, 9, "e6c18e"],
	["bear", "Bear", 42, 6, 17, "bd907d"],
	["fluff", "Fluff", 54, 1, 10, "e1d7c9"],
]

static func get_member(index: int) -> Dictionary:
	var entry: Array = MEMBERS[index]
	var race := index >> 2
	var power: int = entry[3]
	return {
		"id": entry[0], "name": entry[1], "speed": entry[2], "power": power,
		"hp": entry[4] + floori(power / 3.0),
		"race": race, "color": Color.html(entry[5]),
	}

static func panel(color: Color, radius: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(2 if border.a > 0.0 else 0)
	return box
