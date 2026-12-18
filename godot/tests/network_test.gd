extends "res://tests/test_case.gd"
## Comparaison de `Network` a l'oracle TypeScript
## (`tests/fixtures/network_oracle.json`, ecrit par
## tools/godot/gen-network-oracle.mjs).


func test_adjacency_matches_oracle() -> void:
	for case in oracle("network")["cases"]:
		var cells := cell_set(case["cells"])
		equal(
			Network.is_adjacent_to_cells(cells, int(case["x"]), int(case["y"])),
			case["expected"],
			"%s : adjacence" % case["name"],
		)


func test_adjacent_to_road_matches_oracle() -> void:
	for case in oracle("network")["road_cases"]:
		var roads := roads_from(case["roads"])
		equal(
			Network.is_adjacent_to_road(roads, int(case["x"]), int(case["y"])),
			case["expected"],
			"%s : adjacence a une route" % case["name"],
		)
