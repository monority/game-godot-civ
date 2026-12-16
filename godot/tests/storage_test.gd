extends "res://tests/test_case.gd"
## Comparaison de `domain/storage` (`Storage`) et `Building` a l'oracle
## TypeScript (`tests/fixtures/storage_oracle.json`, ecrit par
## tools/godot/gen-storage-oracle.mjs).

var _oracle_cache: Dictionary = {}


func _oracle() -> Dictionary:
	if _oracle_cache.is_empty():
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://tests/fixtures/storage_oracle.json")
		)
		check(parsed is Dictionary, "oracle storage illisible")
		if parsed is Dictionary:
			_oracle_cache = parsed
	return _oracle_cache


func _same(actual: Variant, expected: Variant) -> bool:
	if actual is Dictionary and expected is Dictionary:
		if actual.size() != expected.size():
			return false
		for key in expected:
			if not actual.has(key) or not _same(actual[key], expected[key]):
				return false
		return true
	if actual is Array and expected is Array:
		if actual.size() != expected.size():
			return false
		for index in actual.size():
			if not _same(actual[index], expected[index]):
				return false
		return true
	return actual == expected


func _state_for(case: Dictionary) -> Dictionary:
	var buildings := {}
	var index := 0
	for building in case["buildings"]:
		buildings["b-%d" % index] = {
			"type": building["type"],
			"status": building["status"],
			"active": building["active"],
		}
		index += 1
	var resources := {}
	for key in ["food", "water", "wood", "stone", "planks"]:
		resources[key] = int(case["resources"][key])
	return {"rules": Rules.resolve(), "buildings": buildings, "resources": resources}


func test_capacities_and_waste_match_oracle() -> void:
	for case in _oracle()["cases"]:
		var state := _state_for(case)
		var expected: Dictionary = case["expected"]
		var caps: Dictionary = expected["capacities"]
		equal(Storage.food_capacity(state), caps["food"], "%s : plafond nourriture" % case["name"])
		equal(Storage.water_capacity(state), caps["water"], "%s : plafond eau" % case["name"])
		equal(
			Storage.material_capacity(state),
			caps["material"],
			"%s : plafond materiaux" % case["name"],
		)
		check(
			_same(Storage.clamp_storage(state), expected["waste"]),
			"%s : pertes (oracle %s)" % [case["name"], str(expected["waste"])],
		)


func test_clamped_resources_match_oracle() -> void:
	for case in _oracle()["cases"]:
		var state := _state_for(case)
		Storage.clamp_storage(state)
		check(
			_same(state["resources"], case["expected"]["resources_after"]),
			"%s : stocks ecretes" % case["name"],
		)


func test_capacity_follows_its_rules() -> void:
	var state := _state_for(_oracle()["cases"][0])
	state["buildings"] = {}
	state["rules"]["storage"]["food_base_capacity"] = 100
	state["resources"] = {"food": 500, "water": 0, "wood": 0, "stone": 0, "planks": 0}
	var waste: Dictionary = Storage.clamp_storage(state)
	equal(waste["food_wasted"], 400, "perte avec plafond 100")
	equal(state["resources"]["food"], 100, "stock ecrete a 100")


func test_clamping_twice_wastes_nothing_more() -> void:
	var none := {
		"food_wasted": 0,
		"water_wasted": 0,
		"wood_wasted": 0,
		"stone_wasted": 0,
		"planks_wasted": 0,
	}
	for case in _oracle()["cases"]:
		var state := _state_for(case)
		Storage.clamp_storage(state)
		check(
			_same(Storage.clamp_storage(state), none),
			"%s : second ecremage sans perte" % case["name"],
		)
