extends RefCounted

const SITES := [
	{"id": &"moss_cottage", "at": Vector2(1380, 436), "type": &"cottage"},
	{"id": &"lantern_inn", "at": Vector2(1591, 449), "type": &"inn"},
	{"id": &"garden_apothecary", "at": Vector2(1478, 795), "type": &"apothecary"},
	{"id": &"east_watchhouse", "at": Vector2(1745, 476), "type": &"watchhouse"},
	{"id": &"south_cottage", "at": Vector2(1705, 693), "type": &"cottage"},
	{"id": &"south_apothecary", "at": Vector2(1305, 825), "type": &"apothecary"},
]
# Exterior size and footprint are independent. The entrance is measured from the ground anchor.
const TYPES := {
	&"cottage": {
		"name": "이끼 지붕집", "column": 0, "width": 122.0, "footprint": Vector2(102, 54), "entrance": -4.0,
		"room": Vector2(568, 410), "door": 240.0, "planks": true,
		"floor": Color("#876b55"), "wall": Color("#54443a"), "cloth": Color("#7b8a60"),
		"bed": Rect2(412, 66, 82, 93), "rug": Rect2(209, 171, 152, 132),
		"decor": [[&"basket", Rect2(78, 351, 54, 32)], [&"planter", Rect2(502, 81, 39, 38)]],
		"furniture": [[&"hearth", Rect2(184, 50, 105, 64)], [&"table", Rect2(100, 162, 87, 55)], [&"shelf", Rect2(37, 60, 83, 66)]],
	},
	&"inn": {
		"name": "등불 여관", "column": 1, "width": 176.0, "footprint": Vector2(145, 69), "entrance": 0.0,
		"room": Vector2(920, 548), "door": 464.0, "planks": true,
		"floor": Color("#927158"), "wall": Color("#654441"), "cloth": Color("#a47277"),
		"bed": Rect2(758, 69, 89, 108), "rug": Rect2(350, 160, 226, 304),
		"decor": [[&"barrels", Rect2(313, 58, 62, 48)], [&"chest", Rect2(830, 183, 48, 31)], [&"basket", Rect2(70, 473, 58, 36)]],
		"furniture": [[&"counter", Rect2(72, 75, 222, 58)], [&"hearth", Rect2(414, 51, 114, 71)],
			[&"table", Rect2(139, 226, 110, 67)], [&"table", Rect2(147, 365, 110, 67)],
			[&"table", Rect2(651, 336, 110, 67)], [&"screen", Rect2(682, 234, 133, 21)]],
	},
	&"apothecary": {
		"name": "약초 가게", "column": 2, "width": 145.0, "footprint": Vector2(123, 58), "entrance": 0.0,
		"room": Vector2(700, 460), "door": 341.0, "planks": true,
		"floor": Color("#7c7764"), "wall": Color("#405950"), "cloth": Color("#659282"),
		"bed": Rect2(528, 62, 83, 94), "rug": Rect2(271, 164, 164, 217),
		"decor": [[&"planter", Rect2(42, 141, 45, 44)], [&"planter", Rect2(622, 74, 46, 49)], [&"chest", Rect2(39, 354, 52, 36)]],
		"furniture": [[&"herbs", Rect2(51, 51, 149, 74)], [&"herbs", Rect2(221, 51, 140, 74)],
			[&"counter", Rect2(70, 221, 150, 62)], [&"table", Rect2(492, 263, 106, 60)]],
	},
	&"watchhouse": {
		"name": "돌 경비소", "column": 3, "width": 132.0, "footprint": Vector2(108, 62), "entrance": 1.0,
		"room": Vector2(608, 495), "door": 298.0, "planks": false,
		"floor": Color("#706f73"), "wall": Color("#505260"), "cloth": Color("#6d819b"),
		"bed": Rect2(77, 64, 83, 99), "rug": Rect2(241, 161, 122, 256),
		"decor": [[&"chest", Rect2(526, 383, 54, 37)], [&"barrels", Rect2(38, 419, 57, 44)]],
		"furniture": [[&"rack", Rect2(429, 64, 122, 82)], [&"table", Rect2(399, 236, 116, 62)],
			[&"screen", Rect2(34, 221, 133, 18)], [&"hearth", Rect2(241, 51, 112, 63)]],
	},
}

static func by_id(id: StringName) -> Dictionary:
	for site: Dictionary in SITES:
		if site.id == id:
			return site
	return {}

static func door_step(site: Dictionary) -> Vector2:
	return Vector2(site.at) + Vector2(TYPES[site.type].entrance, 29.0)
