extends RefCounted

# Speed bonus, power bonus, appearance feature. Every meal also grants one speed.
const MEALS := {
	&"hare": [3, 0, &"ears"],
	&"deer": [2, 1, &"antlers"],
	&"fox": [2, 1, &"tail"],
	&"frog": [2, 0, &"frog"],
	&"boar": [0, 3, &"tusks"],
	&"sheep": [1, 1, &"wool"],
	&"duck": [2, 0, &"frog"],
	&"otter": [2, 1, &"tail"],
	&"pheasant": [3, 0, &"tail"],
	&"goat": [1, 2, &"antlers"],
	&"fennec": [3, 1, &"ears"],
	&"scorpion": [0, 2, &"tusks"],
	&"snow_hare": [3, 0, &"ears"],
	&"snow_wolf": [1, 3, &"tail"],
	&"tiger": [1, 4, &"tail"],
	&"macaque": [3, 0, &"tail"],
	&"parrot": [3, 0, &"tail"],
	&"monitor": [1, 2, &"tusks"],
	&"mira": [0, 3, &"hat"],
	&"oren": [0, 4, &"hat"],
	&"elara": [0, 3, &"hat"],
	&"rowan": [0, 3, &"hat"],
}
const THRESHOLDS := {&"ears": 3, &"antlers": 2, &"tail": 2, &"frog": 2, &"tusks": 2, &"wool": 3, &"hat": 2}

static func cap(power: int) -> int:
	return 2 + floori(power / 4.0)

static func count_for_trait(eaten: Dictionary, feature: StringName) -> int:
	var count := 0
	for kind in MEALS:
		if MEALS[kind][2] == feature:
			count += int(eaten.get(kind, 0))
	return count

static func unlocked_traits(eaten: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = []
	for feature: StringName in THRESHOLDS:
		if count_for_trait(eaten, feature) >= THRESHOLDS[feature]:
			result.append(feature)
	return result
