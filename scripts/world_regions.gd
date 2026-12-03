extends RefCounted

const ORIGINAL_BOUNDS := Rect2(0, 0, 3520, 1920)
const BOUNDS := Rect2(0, 0, 4864, 2688)
const SPAWN := Vector2(470, 555)
const VILLAGE := Rect2(1190, 270, 730, 630)
const MARSH := Rect2(0, 1060, 1840, 860)
const MEADOW := Rect2(1840, 1060, 1680, 860)
const HILLS := Rect2(1920, 0, 1600, 1060)
const PLATEAU := Rect2(3520, 0, 1344, 1400)
const LAKESHORE := Rect2(3520, 1400, 1344, 1288)
const FIELDS := Rect2(0, 1920, 3520, 768)
const AREAS := [
	["등불 마을", VILLAGE, Color("#687454"), Color("#c4bd91")],
	["이끼물 습지", MARSH, Color("#385e58"), Color("#84a4a2")],
	["달꽃 초원", MEADOW, Color("#67794f"), Color("#d0d3a2")],
	["가시덤불 언덕", HILLS, Color("#665d56"), Color("#b7ada4")],
	["바람바위 고원", PLATEAU, Color("#6d6b58"), Color("#b8b3a2")],
	["은빛 호숫가", LAKESHORE, Color("#426a65"), Color("#9ebcbd")],
	["노을 들판", FIELDS, Color("#80734e"), Color("#e2c993")],
]
const ORIGINAL_ROADS := [
	[Vector2(0, 565), SPAWN, Vector2(720, 494), Vector2(980, 542), Vector2(1260, 615), Vector2(1490, 537), Vector2(1920, 563), Vector2(2280, 448), Vector2(2660, 420), Vector2(2980, 530), Vector2(3370, 500)],
	[Vector2(980, 542), Vector2(1010, 851), Vector2(925, 1140), Vector2(1130, 1350), Vector2(1440, 1540), Vector2(1760, 1470), Vector2(2120, 1460), Vector2(2440, 1540), Vector2(2830, 1610), Vector2(3340, 1440)],
	[Vector2(1490, 537), Vector2(1690, 820), Vector2(1780, 1120), Vector2(1760, 1470)],
	[Vector2(2660, 420), Vector2(2600, 790), Vector2(2740, 1160), Vector2(2830, 1610)],
]
const NEW_ROADS := [
	[Vector2(3370, 500), Vector2(3660, 505), Vector2(3990, 456), Vector2(4340, 570), Vector2(4650, 510)],
	[Vector2(3990, 456), Vector2(3990, 850), Vector2(3920, 1210), Vector2(3840, 1480)],
	[Vector2(3340, 1440), Vector2(3590, 1480), Vector2(3840, 1480), Vector2(3900, 1750), Vector2(3930, 2070), Vector2(4120, 2240), Vector2(4590, 2240), Vector2(4740, 2070)],
	[Vector2(1760, 1470), Vector2(1750, 1830), Vector2(1860, 2110), Vector2(1570, 2240), Vector2(1110, 2160), Vector2(670, 2240), Vector2(310, 2140)],
	[Vector2(1860, 2110), Vector2(2360, 2110), Vector2(2800, 2280), Vector2(3310, 2210), Vector2(3720, 2280), Vector2(4120, 2240)],
]
const ROADS := ORIGINAL_ROADS + NEW_ROADS
const POND := Vector2(786, 785)
const POND_RADIUS := 106.0
const PONDS := [
	[POND, Vector2.ONE * POND_RADIUS],
	[Vector2(570, 1370), Vector2(300, 188)],
	[Vector2(970, 1680), Vector2(144, 170)],
	[Vector2(3050, 1170), Vector2(148, 102)],
	[Vector2(4380, 1920), Vector2(285, 226)],
	[Vector2(1300, 2450), Vector2(176, 101)],
]
const SIGNPOSTS := [
	[Vector2(939, 589), "동쪽은 등불 마을, 남쪽은 이끼물 습지"],
	[Vector2(1882, 606), "서쪽은 등불 마을, 동쪽은 가시덤불 언덕"],
	[Vector2(1767, 1431), "서쪽은 이끼물 습지, 동쪽은 달꽃 초원"],
	[Vector2(3940, 475), "동쪽은 바람바위 고원, 남쪽은 은빛 호숫가"],
	[Vector2(1797, 2105), "북쪽은 달꽃 초원, 이 길은 노을 들판"],
	[Vector2(4070, 2255), "북쪽은 은빛 호수, 서쪽은 노을 들판"],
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
	[&"horse", Vector2(4100, 540)], [&"deer", Vector2(3760, 460)], [&"boar", Vector2(4395, 645)],
	[&"fox", Vector2(4590, 560)], [&"hare", Vector2(4050, 855)], [&"deer", Vector2(3990, 1250)],
	[&"frog", Vector2(4125, 1680)], [&"frog", Vector2(4240, 2160)], [&"frog", Vector2(4670, 2080)],
	[&"deer", Vector2(3850, 1880)], [&"fox", Vector2(4500, 2330)], [&"hare", Vector2(4740, 2260)],
	[&"horse", Vector2(2440, 2180)], [&"sheep", Vector2(1830, 2200)], [&"sheep", Vector2(1110, 2080)],
	[&"hare", Vector2(630, 2310)], [&"deer", Vector2(3110, 2340)], [&"fox", Vector2(2700, 2170)],
]

static func area_index(point: Vector2) -> int:
	for index in AREAS.size():
		if AREAS[index][1].has_point(point):
			return index
	return -1

static func area_name(point: Vector2) -> String:
	var index := area_index(point)
	return "고사리 숲" if index == -1 else AREAS[index][0]

static func is_water(point: Vector2) -> bool:
	for pond: Array in PONDS:
		if ((point - Vector2(pond[0])) / Vector2(pond[1])).length_squared() < 1.0:
			return true
	return false
