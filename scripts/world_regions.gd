extends RefCounted

const BOUNDS := Rect2(0, 0, 3520, 1920)
const SPAWN := Vector2(470, 555)
const VILLAGE := Rect2(1190, 270, 730, 630)
const MARSH := Rect2(0, 1060, 1840, 860)
const MEADOW := Rect2(1840, 1060, 1680, 860)
const HILLS := Rect2(1920, 0, 1600, 1060)
const AREAS := [
	["Lantern Village", VILLAGE, Color("#687454"), Color("#c4bd91")],
	["Mosswater Marsh", MARSH, Color("#385e58"), Color("#84a4a2")],
	["Moonflower Meadow", MEADOW, Color("#67794f"), Color("#d0d3a2")],
	["Briar Hills", HILLS, Color("#665d56"), Color("#b7ada4")],
]
const ROADS := [
	[Vector2(0, 565), SPAWN, Vector2(720, 494), Vector2(980, 542), Vector2(1260, 615), Vector2(1490, 537), Vector2(1920, 563), Vector2(2280, 448), Vector2(2660, 420), Vector2(2980, 530), Vector2(3370, 500)],
	[Vector2(980, 542), Vector2(1010, 851), Vector2(925, 1140), Vector2(1130, 1350), Vector2(1440, 1540), Vector2(1760, 1470), Vector2(2120, 1460), Vector2(2440, 1540), Vector2(2830, 1610), Vector2(3340, 1440)],
	[Vector2(1490, 537), Vector2(1690, 820), Vector2(1780, 1120), Vector2(1760, 1470)],
	[Vector2(2660, 420), Vector2(2600, 790), Vector2(2740, 1160), Vector2(2830, 1610)],
]
const POND := Vector2(786, 785)
const POND_RADIUS := 106.0
const PONDS := [
	[POND, Vector2.ONE * POND_RADIUS],
	[Vector2(570, 1370), Vector2(300, 188)],
	[Vector2(970, 1680), Vector2(144, 170)],
	[Vector2(3050, 1170), Vector2(148, 102)],
]
const HOUSES := [
	Vector2(1380, 436), Vector2(1591, 449), Vector2(1478, 795),
	Vector2(1745, 476), Vector2(1705, 693), Vector2(1305, 825),
]
const SIGNPOSTS := [
	[Vector2(939, 589), "East: Lantern Village · South: Mosswater Marsh"],
	[Vector2(1882, 606), "West: Lantern Village · East: Briar Hills"],
	[Vector2(1767, 1431), "West: Mosswater Marsh · East: Moonflower Meadow"],
]
const LANTERNS := [
	Vector2(1168, 637), Vector2(1324, 575), Vector2(1451, 592),
	Vector2(1533, 511), Vector2(1628, 619), Vector2(1815, 514),
]
const HABITATS := [
	[&"hare", Vector2(555, 608)], [&"hare", Vector2(690, 567)], [&"deer", Vector2(860, 418)],
	[&"fox", Vector2(1060, 690)], [&"deer", Vector2(525, 344)], [&"hare", Vector2(350, 443)],
	[&"mira", Vector2(1520, 625)], [&"oren", Vector2(1670, 591)],
	[&"elara", Vector2(1400, 680)], [&"rowan", Vector2(1820, 560)], [&"mira", Vector2(1350, 540)],
	[&"frog", Vector2(924, 1378)], [&"frog", Vector2(680, 1565)], [&"frog", Vector2(1140, 1630)],
	[&"fox", Vector2(1490, 1620)], [&"boar", Vector2(1410, 1455)], [&"hare", Vector2(1600, 1520)],
	[&"deer", Vector2(2090, 1380)], [&"hare", Vector2(2290, 1490)], [&"sheep", Vector2(2490, 1470)],
	[&"sheep", Vector2(2550, 1560)], [&"sheep", Vector2(2690, 1600)], [&"hare", Vector2(3070, 1490)],
	[&"deer", Vector2(3170, 1550)], [&"fox", Vector2(3150, 1390)], [&"rowan", Vector2(2810, 1510)],
	[&"boar", Vector2(2200, 550)], [&"boar", Vector2(2455, 475)], [&"fox", Vector2(2620, 565)],
	[&"deer", Vector2(2805, 500)], [&"hare", Vector2(3030, 590)], [&"boar", Vector2(3280, 580)],
	[&"horse", Vector2(2140, 1560)], [&"horse", Vector2(2580, 1480)],
]

static func area_index(point: Vector2) -> int:
	for index in AREAS.size():
		if AREAS[index][1].has_point(point):
			return index
	return -1

static func area_name(point: Vector2) -> String:
	var index := area_index(point)
	return "Fernwood" if index == -1 else AREAS[index][0]

static func is_water(point: Vector2) -> bool:
	for pond: Array in PONDS:
		if ((point - Vector2(pond[0])) / Vector2(pond[1])).length_squared() < 1.0:
			return true
	return false
