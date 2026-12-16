extends "res://tests/test_case.gd"
## Ouverture de l'age 1 comparee a l'oracle TypeScript
## (`tests/fixtures/opening_oracle.json`, ecrit par
## tools/godot/gen-opening-oracle.mjs).

const RESOURCE_FIELDS: Array[String] = ["food", "water", "money", "wood", "stone", "planks"]


func _state_from(case: Dictionary) -> GameState:
	var config: Dictionary = case["config"]
	var state := GameState.new()
	state.world = World.create({
		"seed": config["seed"],
		"width": config["width"],
		"height": config["height"],
		"blocked_cells": config.get("blocked_cells", []),
	})
	state.wood_deposits = Deposits.normalize(config.get("wood_deposits", []))
	state.stone_deposits = Deposits.normalize(config.get("stone_deposits", []))
	state.food_deposits = Deposits.normalize(config.get("food_deposits", []))
	Opening.grant_start_kit(state)
	return state


func _building_snapshot(buildings: Dictionary) -> Dictionary:
	var snapshot := {}
	for id in buildings:
		var building: Building = buildings[id]
		snapshot[id] = {
			"type": building.type,
			"x": building.x,
			"y": building.y,
			"status": building.status,
			"construction_ticks_left": building.construction_ticks_left,
		}
	return snapshot


func test_start_kit_matches_oracle() -> void:
	var state := GameState.new()
	Opening.grant_start_kit(state)
	var expected: Dictionary = oracle("opening")["kit"]
	equal(state.population, int(expected["population"]), "population du kit")
	for field in RESOURCE_FIELDS:
		equal(
			state.resources.get(field),
			int(expected["resources"][field]),
			"stock du kit : %s" % field,
		)


func test_place_colony_center_matches_oracle() -> void:
	for case in oracle("opening")["place_cases"]:
		var state := _state_from(case)
		check(state.world != null, "%s : monde cree" % case["name"])
		if state.world == null:
			continue
		var center: Dictionary = case["center"]
		Opening.place_colony_center(state, int(center["x"]), int(center["y"]))
		same_check(
			_building_snapshot(state.buildings),
			case["expected"]["buildings"],
			"%s : batiments" % case["name"],
		)
