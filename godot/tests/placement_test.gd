extends "res://tests/test_case.gd"
## Validation de pose et de route comparee a l'oracle TypeScript
## (`tests/fixtures/placement_oracle.json`, ecrit par
## tools/godot/gen-placement-oracle.mjs).


func test_placement_validation_matches_oracle() -> void:
	for case in oracle("placement")["placement_cases"]:
		var state := state_from_case(case)
		var query: Dictionary = case["query"]
		var result := Placement.validate_placement(
			state,
			str(query["type"]),
			int(query["x"]),
			int(query["y"]),
		)
		same_check(result, case["expected"], "%s : validation" % case["name"])


func test_road_validation_matches_oracle() -> void:
	for case in oracle("placement")["road_cases"]:
		var state := state_from_case(case)
		var cells: Array[String] = []
		cells.assign(case["cells"])
		same_check(
			Placement.validate_roads(state, cells),
			case["expected"],
			"%s : route" % case["name"],
		)
