extends "res://tests/test_case.gd"
## Feu de camp, age 1 (mecanique Godot) : pose, combustion dans la reserve,
## bonus de satisfaction, textes du panneau et du prix.

func _campfire_state(wood: int = 5) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "fire", "width": 8, "height": 8, "blocked_cells": []})
	state.population = 5
	state.resources.food = 10
	state.resources.water = 10
	state.resources.wood = wood
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _fire(state: GameState, id: String, x: int, y: int) -> Building:
	var fire := Building.create_building(id, "campfire", x, y)
	fire.status = "operational"
	state.buildings[id] = fire
	return fire


func test_campfire_placement_costs_wood_and_builds() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	var cell := CellPicker.NO_CELL
	for radius in range(1, 4):
		for candidate in Cells.diamond_cells(center.x, center.y, radius):
			var valid := bool(
				Placement.validate_placement(state, "campfire", candidate.x, candidate.y)["ok"]
			)
			if valid and cell == CellPicker.NO_CELL:
				cell = candidate
	check(cell != CellPicker.NO_CELL, "case libre pour un feu de camp")
	if cell == CellPicker.NO_CELL:
		return
	var placed := Commands.place_building(state, "campfire", cell.x, cell.y)
	check(bool(placed["ok"]), "feu de camp pose : %s" % str(placed.get("reason", "")))
	equal(state.resources.wood, 30, "materiaux pas encore debites a la pose")
	var fire: Building = state.buildings.get("building-1")
	check(fire != null and fire.type == "campfire", "batiment feu de camp cree")
	if fire == null:
		return
	check(fire.status == "underConstruction", "le feu commence en chantier")
	Simulation.step_ticks(state, 4)
	equal(fire.status, "operational", "feu operationnel apres 4 ticks")
	check(Campfire.is_lit(state, fire), "feu allume avec sa reserve")
	equal(fire.wood, Campfire.WOOD_PER_TRIP - Campfire.WOOD_PER_TICK, "6 buches versees puis 1 brulee")
	equal(state.resources.wood, 16, "2 buches au chantier et deux voyages de 6")
	equal(state.campfire_lit, 1, "un feu a brule ce tick")


func test_campfire_burns_at_most_two_and_raises_satisfaction() -> void:
	var state := _campfire_state(5)
	var first := _fire(state, "fire-1", 1, 1)
	first.wood = 5
	var second := _fire(state, "fire-2", 2, 1)
	second.wood = 1
	var third := _fire(state, "fire-3", 3, 1)
	third.wood = 5
	equal(Campfire.lit_count(state), 2, "deux feux au plus")
	equal(Campfire.burn_wood(state), 2, "deux feux brulent")
	equal(first.wood, 4, "premiere reserve baissee")
	equal(second.wood, 0, "seconde reserve vide")
	equal(third.wood, 5, "troisieme feu non compte")
	equal(state.resources.wood, 5, "le stock global n'est pas touche")
	equal(Campfire.satisfaction_bonus(state), 12, "bonus de deux feux")
	third.wood = 0
	equal(Campfire.burn_wood(state), 1, "plus qu'un feu avec une buche")
	equal(first.wood, 3, "une buche de plus dans la reserve")
	equal(Campfire.satisfaction_bonus(state), 6, "bonus d'un feu")
	first.wood = 0
	equal(Campfire.burn_wood(state), 0, "plus de reserve, plus de feu")
	equal(Campfire.satisfaction_bonus(state), 0, "aucun bonus sans feu")
	var inputs := Needs.Inputs.new()
	inputs.population = 5
	inputs.fed = 5
	inputs.served = 5
	equal(Needs.satisfaction_target(inputs), 57, "cible sans feu")
	inputs.fire_bonus = 12
	equal(Needs.satisfaction_target(inputs), 69, "cible avec deux feux")
	var ticked := _campfire_state(0)
	var lit := _fire(ticked, "fire-1", 1, 1)
	lit.wood = Campfire.RESERVE_CAPACITY
	ticked.satisfaction = 0
	Simulation.step_simulation(ticked)
	equal(lit.wood, Campfire.RESERVE_CAPACITY - 1, "le tick a brule une buche")
	equal(ticked.resources.wood, 0, "le tick n'a pas touche le stock global")
	equal(ticked.campfire_lit, 1, "un feu allume au tick")
	equal(Satisfaction.satisfaction_percent(ticked, 5, 5), 63, "cible du tick avec le feu")


func test_campfire_copy_lines_and_panel() -> void:
	equal(ActionCopy.price_label("campfire"), "2 bois", "prix du feu")
	equal(ActionCopy.placed_line("campfire"), "Pose reussie : Feu de camp.", "pose du feu")
	var state := _campfire_state(5)
	var fire := _fire(state, "fire-1", 1, 1)
	fire.wood = 5
	equal(
		InfoCopy.building_title(fire),
		"Feu de camp — opérationnel",
		"titre du feu",
	)
	equal(
		InfoCopy.activity_line(state, fire, Activity.OPERATIONAL),
		"Feu allumé : rassemble les habitants sans poste (satisfaction +6).",
		"ligne de feu allume",
	)
	state.resources.wood = 0
	fire.wood = 0
	equal(
		InfoCopy.activity_line(state, fire, Activity.OPERATIONAL),
		"Feu éteint : il faut du bois.",
		"ligne de feu eteint",
	)
