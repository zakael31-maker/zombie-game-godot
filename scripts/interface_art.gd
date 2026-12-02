extends RefCounted

const THEME := preload("res://art/ui/korean_theme.tres")
const FONT := preload("res://art/ui/NightkinHangul-Regular.otf")
const SHEET := preload("res://art/ui/actions.png")
const CELL := 24
const ICONS := [
	&"attack", &"bite", &"eat", &"talk", &"run", &"crawl", &"rest", &"bat",
	&"wolf", &"enter", &"sleep", &"read", &"mount", &"journal", &"close", &"fetch",
	&"release", &"save", &"characters", &"heart", &"power", &"speed", &"allies", &"leave",
]
const LABELS := {
	&"attack": "공격", &"bite": "물기", &"eat": "먹기", &"talk": "대화",
	&"run": "달리기", &"crawl": "기어가기", &"rest": "휴식",
	&"enter": "들어가기", &"leave": "나가기", &"sleep": "침대 휴식",
	&"read": "읽기", &"mount": "말 타기", &"dismount": "말 내리기",
}
const TRAITS := {
	&"ears": "토끼 귀", &"antlers": "사슴뿔", &"tail": "여우 꼬리",
	&"frog": "개구리 무늬", &"tusks": "멧돼지 엄니", &"wool": "양털", &"hat": "모자",
}
static var atlas_icons: Dictionary = {}

static func icon(key: StringName) -> AtlasTexture:
	if key == &"dismount":
		key = &"leave"
	if not atlas_icons.has(key):
		var index := ICONS.find(key)
		if index < 0:
			return null
		var entry := AtlasTexture.new()
		entry.atlas = SHEET
		entry.region = Rect2(Vector2(index % 8, floori(index / 8.0)) * CELL, Vector2.ONE * CELL)
		entry.filter_clip = true
		atlas_icons[key] = entry
	return atlas_icons[key]

static func action_name(key: StringName) -> String:
	return LABELS.get(key, "")

static func trait_name(key: StringName) -> String:
	return TRAITS.get(key, "외형 특성")
