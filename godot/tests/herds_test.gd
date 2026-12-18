extends "res://tests/test_case.gd"
## Comparaison de `Herds` a l'oracle TypeScript
## (`tests/fixtures/herds_oracle.json`, ecrit par
## tools/godot/gen-herds-oracle.mjs).


func _world(data: Dictionary) -> World:
	var world := World.new()
	world.seed = data["seed"]
	world.width = int(data["width"])
	world.height = int(data["height"])
	world.blocked_cells = cell_set(data.get("blocked_cells", []))
	return world


func _state(case: Dictionary) -> GameState:
	var state := GameState.new()
	state.tick = int(case["tick"])
	state.world = _world(case["world"])
	state.food_deposits = deposits_from(case["food_deposits"])
	state.wood_deposits = deposits_from(case["wood_deposits"])
	state.stone_deposits = deposits_from(case["stone_deposits"])
	state.roads = roads_from(case["roads"])
	for item in case["buildings"]:
		var building := Building.new()
		building.id = str(item["id"])
		building.x = int(item["x"])
		building.y = int(item["y"])
		state.buildings[building.id] = building
	return state


func test_move_game_herds_matches_oracle() -> void:
	for case in oracle("herds")["move_cases"]:
		var state := _state(case)
		var moved := Herds.move_game_herds(state)
		var expected: Dictionary = case["expected"]
		equal(moved, expected["moved"], "%s : pas deplaces" % case["name"])
		same_check(
			deposits_to_dict(state.food_deposits),
			expected["food_deposits"],
			"%s : troupeaux apres" % case["name"],
		)


func test_herd_range_cells_matches_oracle() -> void:
	for case in oracle("herds")["range_cases"]:
		var state := GameState.new()
		state.food_deposits = deposits_from(case["food_deposits"])
		var cells := Herds.herd_range_cells(state, case["key"])
		var keys: Array = []
		for cell in cells:
			keys.append(Cells.cell_key(cell.x, cell.y))
		same_check(keys, case["expected"], "%s : zone du troupeau" % case["name"])
