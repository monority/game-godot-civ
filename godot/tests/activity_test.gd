extends "res://tests/test_case.gd"
## Raison d'activite d'un batiment comparee a l'oracle TypeScript
## (`tests/fixtures/activity_oracle.json`, ecrit par
## tools/godot/gen-activity-oracle.mjs).


func test_building_activity_matches_oracle() -> void:
	var cases: Array = oracle("activity")["cases"]
	check(not cases.is_empty(), "oracle activity non vide")
	for case in cases:
		var state := _activity_state_from(case)
		var building: Building = state.buildings.get(str(case["building_id"]))
		check(building != null, "batiment present : %s" % str(case["building_id"]))
		if building == null:
			continue
		equal(
			Activity.building_activity(state, building),
			str(case["expected"]),
			"activite de %s" % str(case["name"]),
		)


func _activity_state_from(case: Dictionary) -> GameState:
	var config: Dictionary = case["config"]
	var state := GameState.new()
	state.world = World.create({
		"seed": config["seed"],
		"width": config["width"],
		"height": config["height"],
		"blocked_cells": config.get("blocked_cells", []),
	})
	state.tick = int(case["tick"])
	state.age = int(case["age"])
	state.population = int(case["population"])
	for field in ["food", "water", "money", "wood", "stone", "planks", "tools"]:
		state.resources.set(field, 0)
	var resources: Dictionary = case["resources"]
	for field in resources:
		state.resources.set(field, int(resources[field]))
	var resting: Dictionary = case["resting_workplaces"]
	for key in resting:
		state.resting_workplaces[str(key)] = bool(resting[key])
	var deposits: Dictionary = case["deposits"]
	state.wood_deposits = Deposits.normalize(deposits["wood"])
	state.stone_deposits = Deposits.normalize(deposits["stone"])
	state.food_deposits = Deposits.normalize(deposits["food"])
	for item in case["roads"]:
		var cells: Array[String] = []
		cells.assign(item["cells"])
		var road := Road.create(str(item["id"]), cells)
		state.roads[road.id] = road
	for item in case["buildings"]:
		var building := Building.create_building(
			str(item["id"]), str(item["type"]), int(item["x"]), int(item["y"])
		)
		building.status = str(item["status"])
		building.construction_ticks_left = int(item["construction_ticks_left"])
		building.active = bool(item["active"])
		building.staffed = bool(item["staffed"])
		building.level = int(item["level"])
		building.wood = int(item["wood"])
		state.buildings[building.id] = building
	return state
