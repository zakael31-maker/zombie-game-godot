extends RefCounted

const ORIGINAL_BOUNDS := Rect2(0, 0, 3520, 1920)
const REGION_SIZE := Vector2(4864, 2688)
const HEARTLAND := Rect2(Vector2.ZERO, REGION_SIZE)
const LAKE_REGION := Rect2(Vector2(4864, 0), REGION_SIZE)
const FIELD_REGION := Rect2(Vector2(0, 2688), REGION_SIZE)
const DESERT_REGION := Rect2(REGION_SIZE, REGION_SIZE)
const SNOW_REGION := Rect2(Vector2(9728, 0), REGION_SIZE)
const JUNGLE_REGION := Rect2(Vector2(9728, 2688), REGION_SIZE)
const SECTORS := [HEARTLAND, LAKE_REGION, FIELD_REGION, DESERT_REGION, SNOW_REGION, JUNGLE_REGION]
const BOUNDS := Rect2(0, 0, 14592, 5376)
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
	["은빛 호숫가", LAKE_REGION, Color("#426f69"), Color("#a8c6bf")],
	["노을 들판", FIELD_REGION, Color("#9d8251"), Color("#e6cd83")],
	["붉은모래 사막", DESERT_REGION, Color("#b47a50"), Color.WHITE],
	["서리솔 설원", SNOW_REGION, Color("#90aaa9"), Color.WHITE],
	["비취 정글", JUNGLE_REGION, Color("#32684b"), Color("#8acbb0")],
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
const REGIONAL_ROADS := [
	[Vector2(4650, 510), Vector2(5030, 520), Vector2(5680, 660), Vector2(6490, 470), Vector2(7380, 500), Vector2(8320, 710), Vector2(9230, 620), Vector2(10080, 650), Vector2(11060, 770), Vector2(12000, 600), Vector2(13150, 670), Vector2(14100, 860)],
	[Vector2(4740, 2070), Vector2(5240, 1980), Vector2(5860, 2220), Vector2(7030, 2260), Vector2(8210, 2290), Vector2(8990, 1900), Vector2(9230, 620)],
	[Vector2(5680, 660), Vector2(5670, 1250), Vector2(5540, 1760), Vector2(5240, 1980)],
	[Vector2(1860, 2110), Vector2(1870, 2600), Vector2(1710, 3190), Vector2(2070, 3730), Vector2(2780, 3890), Vector2(3770, 3760), Vector2(4480, 3970), Vector2(5120, 3890), Vector2(5950, 3630), Vector2(6800, 3820), Vector2(7520, 4190), Vector2(8550, 3950), Vector2(9340, 3690)],
	[Vector2(1710, 3190), Vector2(1020, 3310), Vector2(590, 3850), Vector2(780, 4580), Vector2(1610, 4790), Vector2(2600, 4690), Vector2(3330, 4450), Vector2(3770, 3760)],
	[Vector2(8210, 2290), Vector2(8160, 2850), Vector2(7850, 3310), Vector2(7520, 4190), Vector2(7780, 4710), Vector2(8680, 4820), Vector2(9340, 4520), Vector2(9340, 3690)],
	[Vector2(11060, 770), Vector2(10800, 1430), Vector2(11330, 2090), Vector2(12410, 2210), Vector2(13400, 1830), Vector2(14100, 860)],
]
const JUNGLE_ROADS := [
	[Vector2(9340, 3690), Vector2(9700, 3560), Vector2(10350, 3500), Vector2(11000, 3690), Vector2(11760, 3530), Vector2(12580, 3330), Vector2(13560, 3500), Vector2(14130, 3910)],
	[Vector2(12410, 2210), Vector2(12120, 2620), Vector2(11930, 2950), Vector2(11760, 3530), Vector2(11440, 4100), Vector2(11960, 4630), Vector2(12680, 4840), Vector2(13770, 4820), Vector2(14130, 3910)],
	[Vector2(11000, 3690), Vector2(10530, 4170), Vector2(10270, 4730), Vector2(11020, 4750), Vector2(11960, 4630)],
]
const ROADS := ORIGINAL_ROADS + NEW_ROADS + REGIONAL_ROADS + JUNGLE_ROADS
const POND := Vector2(786, 785)
const POND_RADIUS := 106.0
const PONDS := [
	[POND, Vector2.ONE * POND_RADIUS],
	[Vector2(570, 1370), Vector2(300, 188)],
	[Vector2(970, 1680), Vector2(144, 170)],
	[Vector2(3050, 1170), Vector2(148, 102)],
	[Vector2(4380, 1920), Vector2(285, 226)],
	[Vector2(1300, 2450), Vector2(176, 101)],
	[Vector2(7260, 1330), Vector2(1350, 630)],
	[Vector2(8520, 1200), Vector2(310, 225)],
	[Vector2(2640, 4240), Vector2(412, 218)],
	[Vector2(6570, 4560), Vector2(358, 261)],
	[Vector2(12440, 1420), Vector2(615, 344)],
	[Vector2(13040, 4180), Vector2(540, 340)],
	[Vector2(10740, 4440), Vector2(192, 140)],
]
const SIGNPOSTS := [
	[Vector2(939, 589), "동쪽은 등불 마을, 남쪽은 이끼물 습지"],
	[Vector2(1882, 606), "서쪽은 등불 마을, 동쪽은 가시덤불 언덕"],
	[Vector2(1767, 1431), "서쪽은 이끼물 습지, 동쪽은 달꽃 초원"],
	[Vector2(3940, 475), "동쪽은 바람바위 고원, 남쪽은 은빛 호숫가"],
	[Vector2(1797, 2105), "북쪽은 달꽃 초원, 이 길은 노을 들판"],
	[Vector2(4070, 2255), "북쪽은 은빛 호수, 서쪽은 노을 들판"],
	[Vector2(4800, 485), "동쪽은 은빛 호숫가. 북쪽 길을 따라 더 가면 서리솔 설원"],
	[Vector2(1820, 2550), "남쪽은 노을 들판. 동쪽 길 끝은 붉은모래 사막"],
	[Vector2(8160, 2370), "남쪽은 붉은모래 사막, 북쪽은 은빛 호숫가"],
	[Vector2(9860, 588), "동쪽은 서리솔 설원, 서쪽은 은빛 호숫가"],
	[Vector2(5100, 3835), "동쪽은 붉은모래 사막, 서쪽은 노을 들판"],
	[Vector2(9630, 3515), "동쪽은 비취 정글. 숲길에 호랑이가 나타나요."],
	[Vector2(12165, 2580), "남쪽 고갯길은 비취 정글로 이어져요."],
	[Vector2(11715, 3496), "서쪽은 붉은모래 사막, 북쪽은 서리솔 설원"],
]
# Road crossings on the two borders shared with the jungle.
const JUNGLE_GATES := [Vector2(9728, 3557), Vector2(12081, 2688)]
const LANTERNS := [
	Vector2(1168, 637), Vector2(1324, 575), Vector2(1451, 592),
	Vector2(1533, 511), Vector2(1628, 619), Vector2(1815, 514),
	Vector2(9690, 3520), Vector2(9770, 3591),
	Vector2(12046, 2664), Vector2(12116, 2713),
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
	[&"frog", Vector2(5840, 1120)], [&"frog", Vector2(7190, 2010)], [&"frog", Vector2(8640, 1530)],
	[&"deer", Vector2(5590, 700)], [&"fox", Vector2(7910, 510)], [&"horse", Vector2(8670, 2150)],
	[&"hare", Vector2(9120, 1790)], [&"deer", Vector2(6660, 2110)], [&"boar", Vector2(8900, 630)],
	[&"sheep", Vector2(1010, 3410)], [&"sheep", Vector2(1810, 3320)], [&"sheep", Vector2(3670, 4100)],
	[&"horse", Vector2(2340, 3820)], [&"hare", Vector2(1380, 4570)], [&"deer", Vector2(3080, 4510)],
	[&"fox", Vector2(4210, 3920)], [&"hare", Vector2(790, 3930)], [&"sheep", Vector2(2660, 3560)],
	[&"fox", Vector2(6020, 3710)], [&"hare", Vector2(7000, 3960)], [&"frog", Vector2(6470, 4860)],
	[&"horse", Vector2(7940, 4670)], [&"boar", Vector2(8850, 3880)], [&"fox", Vector2(9430, 4460)],
	[&"deer", Vector2(10600, 790)], [&"fox", Vector2(10900, 1520)], [&"hare", Vector2(11470, 2040)],
	[&"deer", Vector2(12800, 2140)], [&"fox", Vector2(13800, 1480)], [&"hare", Vector2(14160, 950)],
	[&"deer", Vector2(13200, 760)], [&"boar", Vector2(11700, 760)],
	# Append new habitat entries so saved mounts and companions keep their existing IDs.
	[&"duck", Vector2(5990, 1015)], [&"duck", Vector2(6250, 780)],
	[&"duck", Vector2(6770, 710)], [&"duck", Vector2(7690, 670)],
	[&"duck", Vector2(8290, 770)], [&"duck", Vector2(7860, 1965)],
	[&"duck", Vector2(7300, 2025)], [&"duck", Vector2(8760, 1500)],
	[&"otter", Vector2(5895, 1460)], [&"otter", Vector2(6125, 1715)],
	[&"otter", Vector2(6715, 1925)], [&"otter", Vector2(7530, 2000)],
	[&"otter", Vector2(8340, 1830)], [&"otter", Vector2(8890, 1270)],
	[&"otter", Vector2(8670, 915)],
	[&"pheasant", Vector2(420, 3090)], [&"pheasant", Vector2(840, 3670)],
	[&"pheasant", Vector2(1300, 4000)], [&"pheasant", Vector2(1840, 4130)],
	[&"pheasant", Vector2(2050, 4860)], [&"pheasant", Vector2(3000, 4730)],
	[&"pheasant", Vector2(3310, 4070)], [&"pheasant", Vector2(4200, 3590)],
	[&"pheasant", Vector2(4520, 4670)],
	[&"goat", Vector2(750, 3400)], [&"goat", Vector2(1420, 3050)],
	[&"goat", Vector2(1810, 3490)], [&"goat", Vector2(2650, 3670)],
	[&"goat", Vector2(3740, 3440)], [&"goat", Vector2(4055, 4210)],
	[&"goat", Vector2(4550, 4760)],
	[&"fennec", Vector2(5210, 3880)], [&"fennec", Vector2(5680, 3480)],
	[&"fennec", Vector2(6410, 3790)], [&"fennec", Vector2(7440, 4000)],
	[&"fennec", Vector2(8390, 3430)], [&"fennec", Vector2(8960, 4140)],
	[&"fennec", Vector2(9430, 4770)], [&"fennec", Vector2(5620, 4820)],
	[&"scorpion", Vector2(5225, 4625)], [&"scorpion", Vector2(5920, 3650)],
	[&"scorpion", Vector2(6200, 4300)], [&"scorpion", Vector2(6710, 4200)],
	[&"scorpion", Vector2(7220, 4700)], [&"scorpion", Vector2(8250, 4560)],
	[&"scorpion", Vector2(9000, 3350)], [&"scorpion", Vector2(9490, 3670)],
	[&"snow_hare", Vector2(10230, 790)], [&"snow_hare", Vector2(10615, 1550)],
	[&"snow_hare", Vector2(10950, 2050)], [&"snow_hare", Vector2(11630, 926)],
	[&"snow_hare", Vector2(12250, 2330)], [&"snow_hare", Vector2(13090, 1720)],
	[&"snow_hare", Vector2(13680, 831)], [&"snow_hare", Vector2(14000, 1370)],
	[&"snow_hare", Vector2(11450, 2380)],
	[&"snow_wolf", Vector2(10150, 1430)], [&"snow_wolf", Vector2(10890, 610)],
	[&"snow_wolf", Vector2(11550, 1760)], [&"snow_wolf", Vector2(12630, 775)],
	[&"snow_wolf", Vector2(13080, 2070)], [&"snow_wolf", Vector2(14180, 1720)],
	[&"snow_wolf", Vector2(14320, 960)],
	[&"tiger", Vector2(10960, 3760)], [&"tiger", Vector2(11980, 3610)],
	[&"tiger", Vector2(12650, 4690)], [&"tiger", Vector2(13830, 4390)],
	[&"tiger", Vector2(13940, 3460)],
	[&"macaque", Vector2(10260, 3570)], [&"macaque", Vector2(10435, 3620)],
	[&"macaque", Vector2(10800, 4155)], [&"macaque", Vector2(11240, 4490)],
	[&"macaque", Vector2(11510, 3700)], [&"macaque", Vector2(11900, 3130)],
	[&"macaque", Vector2(12920, 3290)], [&"macaque", Vector2(13200, 4850)],
	[&"parrot", Vector2(10150, 3910)], [&"parrot", Vector2(11080, 3400)],
	[&"parrot", Vector2(11750, 4200)], [&"parrot", Vector2(12340, 3360)],
	[&"parrot", Vector2(13170, 3590)], [&"parrot", Vector2(14070, 4180)],
	[&"parrot", Vector2(13810, 4930)], [&"parrot", Vector2(12420, 4920)],
	[&"monitor", Vector2(10440, 4460)], [&"monitor", Vector2(10990, 4550)],
	[&"monitor", Vector2(12360, 4140)], [&"monitor", Vector2(12950, 4580)],
	[&"monitor", Vector2(13645, 4220)], [&"monitor", Vector2(13400, 3740)],
]

static func sector_at(point: Vector2) -> Rect2:
	for sector: Rect2 in SECTORS:
		if sector.has_point(point):
			return sector
	return Rect2()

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
