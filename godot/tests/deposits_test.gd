extends "res://tests/test_case.gd"
## Comparaison de `Deposits` a l'oracle TypeScript
## (`tests/fixtures/deposits_oracle.json`, ecrit par
## tools/godot/gen-deposits-oracle.mjs).


func _sources(items: Array) -> Array:
	var sources := []
	for item in items:
		var source := Deposits.Source.new()
		source.x = int(item["x"])
		source.y = int(item["y"])
		source.share = int(item["share"])
		sources.append(source)
	return sources


func test_normalize_and_capacities_match_oracle() -> void:
	var data := oracle("deposits")
	for case in data["normalize_cases"]:
		same_check(
			deposits_to_dict(Deposits.normalize(case["seeds"])),
			case["expected"],
			"%s : normalisation" % case["name"],
		)
	for case in data["capacities_cases"]:
		same_check(
			Deposits.capacities(case["seeds"]),
			case["expected"],
			"%s : capacites" % case["name"],
		)


func test_add_seeds_and_has_deposit_match_oracle() -> void:
	var data := oracle("deposits")
	for case in data["add_cases"]:
		var map := deposits_from(case["base"])
		Deposits.add_seeds(map, case["seeds"])
		same_check(
			deposits_to_dict(map),
			case["expected"],
			"%s : ajout de semis" % case["name"],
		)
	for case in data["has_cases"]:
		var map := deposits_from(case["base"])
		for probe in case["probes"]:
			equal(
				Deposits.has_deposit_at(map, int(probe["x"]), int(probe["y"])),
				probe["expected"],
				"%s (%d,%d) : gisement present" % [case["name"], int(probe["x"]), int(probe["y"])],
			)


func test_extract_matches_oracle() -> void:
	var data := oracle("deposits")
	for case in data["extract_cases"]:
		var map := deposits_from(case["base"])
		var taken := Deposits.extract_adjacent(
			map, int(case["x"]), int(case["y"]), int(case["amount"])
		)
		var expected: Dictionary = case["expected"]
		equal(taken, expected["taken"], "%s : extrait" % case["name"])
		same_check(deposits_to_dict(map), expected["deposits"], "%s : gisements apres" % case["name"])
	for case in data["source_cases"]:
		var map := deposits_from(case["base"])
		var taken := Deposits.extract_from_sources(map, _sources(case["sources"]))
		var expected: Dictionary = case["expected"]
		equal(taken, expected["taken"], "%s : extrait des sources" % case["name"])
		same_check(deposits_to_dict(map), expected["deposits"], "%s : gisements apres" % case["name"])


func test_regrow_matches_oracle() -> void:
	for case in oracle("deposits")["regrow_cases"]:
		var map := deposits_from(case["base"])
		var grown := Deposits.regrow_adjacent(
			map, int(case["x"]), int(case["y"]), int(case["amount"])
		)
		var expected: Dictionary = case["expected"]
		equal(grown, expected["grown"], "%s : repousse" % case["name"])
		same_check(deposits_to_dict(map), expected["deposits"], "%s : gisements apres" % case["name"])
