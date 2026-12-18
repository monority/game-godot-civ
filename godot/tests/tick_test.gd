extends "res://tests/test_case.gd"
## Le tick de l'age 1 compare a l'oracle TypeScript (`tests/fixtures/tick_oracle.json`,
## ecrit par tools/godot/gen-tick-oracle.mjs) : construction sous manoeuvre,
## dotation, eau, nourriture, cueillette/chasse, bois, pierre, conservation,
## repas, plafonds, satisfaction, population, pression hydrique, chauffage.

const RESOURCE_FIELDS := ["food", "water", "money", "wood", "stone", "planks", "tools"]


func test_tick_scenarios_match_oracle() -> void:
	var cases: Array = oracle("tick")["cases"]
	check(not cases.is_empty(), "oracle tick non vide")
	for case in cases:
		var state := _tick_state_from(case)
		Simulation.step_ticks(state, int(case["ticks"]))
		same_check(
			_tick_snapshot(state),
			case["expected"],
			"scenario %s apres %d ticks" % [str(case["name"]), int(case["ticks"])],
		)


func test_player_flow_produces_water() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	var cell := _free_cell_for(state, "waterSource")
	check(cell != CellPicker.NO_CELL, "case libre pour une source d'eau")
	if cell == CellPicker.NO_CELL:
		return
	var placed := Commands.place_building(state, "waterSource", cell.x, cell.y)
	check(bool(placed["ok"]), "source d'eau posee : %s" % str(placed.get("reason", "")))
	if not bool(placed["ok"]):
		return
	equal(state.resources.wood, 30, "materiaux pas encore debites a la pose")
	Simulation.step_ticks(state, 8)
	equal(state.resources.wood, 28, "prix de la source d'eau debite a la prise")
	var source: Building = state.buildings.get("building-1")
	check(source != null, "source d'eau creee")
	if source != null:
		equal(source.status, "operational", "chantier fini sous manoeuvre")
		check(source.staffed, "source d'eau dotee")
	check(state.resources.water > 0, "la source d'eau produit de l'eau")


func _free_cell_for(state: GameState, type: String) -> Vector2i:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	for radius in range(1, 4):
		for cell in Cells.diamond_cells(center.x, center.y, radius):
			if bool(Placement.validate_placement(state, type, cell.x, cell.y)["ok"]):
				return cell
	return CellPicker.NO_CELL


func _tick_state_from(case: Dictionary) -> GameState:
	var spec: Dictionary = case["state"]
	var config: Dictionary = case["config"]
	var state := GameState.new()
	state.world = World.create({
		"seed": config["seed"],
		"width": config["width"],
		"height": config["height"],
		"blocked_cells": config.get("blocked_cells", []),
	})
	state.tick = int(spec["tick"])
	# Les scenarios TS comparent les lois portees : la regle Godot seule des
	# herbes rares (hors snapshots) est coupee ici, elle a ses propres tests.
	state.gather_rare_rate = 0.0
	state.population = int(spec["population"])
	for field in RESOURCE_FIELDS:
		state.resources.set(field, 0)
	var resources: Dictionary = spec["resources"]
	for field in resources:
		state.resources.set(field, int(resources[field]))
	state.satisfaction = int(spec["satisfaction"])
	state.satisfaction_palier_ticks = int(spec["satisfaction_palier_ticks"])
	state.mecontentement_ticks = int(spec["mecontentement_ticks"])
	state.water_pressure = int(spec["water_pressure"])
	state.water_crisis_ticks = int(spec["water_crisis_ticks"])
	state.water_reserve_latched = bool(spec["water_reserve_latched"])
	state.pollution = int(spec["pollution"])
	state.food_spoil_carry = float(spec["food_spoil_carry"])
	var deposits: Dictionary = spec["deposits"]
	state.wood_deposits = Deposits.normalize(deposits["wood"])
	state.stone_deposits = Deposits.normalize(deposits["stone"])
	state.food_deposits = Deposits.normalize(deposits["food"])
	for item in spec["roads"]:
		var cells: Array[String] = []
		cells.assign(item["cells"])
		var road := Road.create(str(item["id"]), cells)
		state.roads[road.id] = road
	for item in spec["buildings"]:
		var building := Building.create_building(
			str(item["id"]), str(item["type"]), int(item["x"]), int(item["y"])
		)
		if item.get("status") != null:
			building.status = str(item["status"])
		if item.get("construction_ticks_left") != null:
			building.construction_ticks_left = int(item["construction_ticks_left"])
		building.active = bool(item["active"])
		building.staffed = bool(item["staffed"])
		building.level = int(item["level"])
		building.wood = int(item["wood"])
		state.buildings[building.id] = building
	return state


func _tick_snapshot(state: GameState) -> Dictionary:
	var resources := {}
	for field in RESOURCE_FIELDS:
		resources[field] = state.resources.get(field)
	var buildings := {}
	for id in state.buildings:
		var building: Building = state.buildings[id]
		buildings[id] = {
			"type": building.type,
			"x": building.x,
			"y": building.y,
			"status": building.status,
			"construction_ticks_left": building.construction_ticks_left,
			"active": building.active,
			"staffed": building.staffed,
			"level": building.level,
			"wood": building.wood,
		}
	var roads := {}
	for id in state.roads:
		var road: Road = state.roads[id]
		roads[id] = {"cells": road.cells}
	return {
		"tick": state.tick,
		"population": state.population,
		"resources": resources,
		"satisfaction": state.satisfaction,
		"satisfaction_palier_ticks": state.satisfaction_palier_ticks,
		"mecontentement_ticks": state.mecontentement_ticks,
		"water_pressure": state.water_pressure,
		"water_crisis_ticks": state.water_crisis_ticks,
		"water_reserve_latched": state.water_reserve_latched,
		"pollution": state.pollution,
		"food_spoil_carry": state.food_spoil_carry,
		"buildings": buildings,
		"roads": roads,
		"wood_deposits": deposits_to_dict(state.wood_deposits),
		"stone_deposits": deposits_to_dict(state.stone_deposits),
		"food_deposits": deposits_to_dict(state.food_deposits),
	}


func test_run_clock_advances_ticks_by_speed() -> void:
	var state := GameOpening.build(OpeningContent.DEFAULT_CENTER_CELL.x, OpeningContent.DEFAULT_CENTER_CELL.y)
	var clock := RunClock.new()
	check(not clock.advance(state, 1.5), "moins d'un tick a 1x : rien")
	equal(state.tick, 0, "aucun tick avant le seuil")
	check(clock.advance(state, 0.5), "un tick atteint")
	equal(state.tick, 1, "un tick passe a 1x")
	clock.set_speed(2)
	check(clock.advance(state, 1.0), "un tick a 2x")
	equal(state.tick, 2, "un tick de plus a 2x")
	equal(clock.toggle_pause(), 0, "pause")
	check(not clock.advance(state, 2.0), "rien n'avance en pause")
	equal(state.tick, 2, "tick fige en pause")
	equal(clock.toggle_pause(), 2, "reprise a la vitesse precedente")
