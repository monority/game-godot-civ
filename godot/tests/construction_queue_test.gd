extends "res://tests/test_case.gd"
## File d'attente des chantiers : prioritaire d'abord, puis identifiants ;
## commande de bascule, manoeuvres et tick qui suivent la file.

func _queue_state(population: int = 1) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "queue", "width": 12, "height": 12, "blocked_cells": []})
	state.population = population
	state.resources.wood = 50
	state.resources.stone = 10
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	for index in range(1, 6):
		var site := Building.create_building("building-%d" % index, "residence", 2 + index, 2)
		state.buildings[site.id] = site
	return state


func test_queue_orders_priority_first_then_id() -> void:
	var state := _queue_state()
	var ordered := ConstructionQueue.ordered(state)
	equal(ordered.size(), 5, "cinq chantiers")
	equal(ordered[0].id, "building-1", "premier par identifiant")
	(state.buildings["building-4"] as Building).priority = true
	ordered = ConstructionQueue.ordered(state)
	equal(ordered[0].id, "building-4", "prioritaire en tete")
	equal(ordered[1].id, "building-1", "puis les autres par identifiant")
	equal(ConstructionQueue.rank_of(state, "building-4"), 1, "rang du prioritaire")
	equal(ConstructionQueue.rank_of(state, "building-1"), 2, "rang decale")
	equal(ConstructionQueue.rank_of(state, "inconnu"), 0, "inconnu hors file")
	(state.buildings["building-2"] as Building).status = "operational"
	equal(ConstructionQueue.size(state), 4, "un chantier fini sort de la file")
	equal(ConstructionQueue.rank_of(state, "building-2"), 0, "fini hors file")


func test_toggle_priority_command_refuses_non_sites() -> void:
	var state := _queue_state()
	(state.buildings["building-2"] as Building).status = "operational"
	var result := Commands.toggle_priority(state, "building-1")
	check(bool(result["ok"]), "bascule acceptee")
	equal(bool(result["priority"]), true, "priorite posee")
	check((state.buildings["building-1"] as Building).priority, "champ pose")
	result = Commands.toggle_priority(state, "building-1")
	check(bool(result["ok"]), "seconde bascule acceptee")
	check(not (state.buildings["building-1"] as Building).priority, "priorite retiree")
	var refused := Commands.toggle_priority(state, "building-2")
	check(not bool(refused["ok"]), "batiment fini refuse")
	equal(str(refused["reason"]), "notUnderConstruction", "raison chantier")
	var unknown := Commands.toggle_priority(state, "inconnu")
	check(not bool(unknown["ok"]), "inconnu refuse")
	equal(str(unknown["reason"]), "unknownBuilding", "raison inconnu")


func test_priority_site_is_manned_and_advances_first() -> void:
	var state := _queue_state(4)
	var manned := Manoeuvres.manned_site_ids(state)
	check(manned.has("building-1"), "premier chantier tenu")
	check(not manned.has("building-5"), "cinquieme chantier en attente")
	(state.buildings["building-5"] as Building).priority = true
	manned = Manoeuvres.manned_site_ids(state)
	check(manned.has("building-5"), "le prioritaire est tenu")
	check(not manned.has("building-4"), "le dernier recule")
	Simulation.step_simulation(state)
	equal(
		(state.buildings["building-5"] as Building).construction_ticks_left,
		2,
		"le prioritaire avance au tick",
	)
	equal(
		(state.buildings["building-4"] as Building).construction_ticks_left,
		3,
		"le dernier reste en attente",
	)
	equal(
		(state.buildings["building-1"] as Building).construction_ticks_left,
		2,
		"le premier avance aussi",
	)


func test_priority_action_copy_lines() -> void:
	var state := _queue_state()
	var result := Commands.toggle_priority(state, "building-1")
	check(bool(result["ok"]), "priorite posee")
	equal(
		ActionCopy.priority_line("building-1", state),
		"Priorite mise : Maison (rang 1 dans la file).",
		"confirmation de priorite",
	)
	Commands.toggle_priority(state, "building-1")
	equal(
		ActionCopy.priority_line("building-1", state),
		"Priorite retiree : Maison.",
		"confirmation de retrait",
	)
	equal(ActionCopy.priority_line("inconnu", state), "", "inconnu sans ligne")
	check(
		ActionCopy.refusal_line("notUnderConstruction") != "notUnderConstruction",
		"refus traduit",
	)
