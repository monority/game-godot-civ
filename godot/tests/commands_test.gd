extends "res://tests/test_case.gd"
## Commandes de pose comparees a l'oracle TypeScript
## (`tests/fixtures/placement_oracle.json`) : resultat et etat complet apres
## la commande (stocks, batiments, routes, compteurs).


func _apply(state: GameState, command: Dictionary) -> Dictionary:
	match str(command["kind"]):
		"placeBuilding":
			return Commands.place_building(
				state,
				str(command["type"]),
				int(command["x"]),
				int(command["y"]),
			)
		"placeRoads":
			var cells: Array[String] = []
			cells.assign(command["cells"])
			return Commands.place_roads(state, cells)
	check(false, "commande inconnue : %s" % str(command["kind"]))
	return {}


func test_place_building_matches_oracle() -> void:
	for case in oracle("placement")["place_building_cases"]:
		var state := state_from_case(case)
		var result := _apply(state, case["command"])
		same_check(result, case["expected"]["result"], "%s : resultat" % case["name"])
		same_check(
			state_snapshot(state),
			case["expected"]["state"],
			"%s : etat" % case["name"],
		)


func test_place_roads_matches_oracle() -> void:
	for case in oracle("placement")["place_road_cases"]:
		var state := state_from_case(case)
		var result := _apply(state, case["command"])
		same_check(result, case["expected"]["result"], "%s : resultat" % case["name"])
		same_check(
			state_snapshot(state),
			case["expected"]["state"],
			"%s : etat" % case["name"],
		)
