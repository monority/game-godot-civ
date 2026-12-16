extends "res://tests/test_case.gd"
## Comparaison de `Network` a l'oracle TypeScript
## (`tests/fixtures/network_oracle.json`, ecrit par
## tools/godot/gen-network-oracle.mjs).


func _cell_set(keys: Array) -> Dictionary:
	var cells := {}
	for key in keys:
		cells[key] = true
	return cells


func test_adjacency_matches_oracle() -> void:
	for case in oracle("network")["cases"]:
		var cells := _cell_set(case["cells"])
		equal(
			Network.is_adjacent_to_cells(cells, int(case["x"]), int(case["y"])),
			case["expected"],
			"%s : adjacence" % case["name"],
		)
