extends "res://tests/test_case.gd"
## Cycle d'eau des habitants (Godot seul) : le porteur d'un puits ou d'une
## source puise au poste, rentre au Centre avec sa charge, livre l'eau
## (plafonnee), repart ; la loi directe est coupee avec le drapeau, gardee
## sans lui.

const TURNS := 400


func _base_state(flag: bool = true) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "water-cycle", "width": 10, "height": 10, "blocked_cells": []})
	state.work_cycles_take_stock = flag
	state.population = 1
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _add_water_post(state: GameState, id: String, type: String, x: int, y: int) -> Building:
	var post := Building.create_building(id, type, x, y)
	post.status = "operational"
	post.staffed = true
	post.active = true
	state.buildings[post.id] = post
	return post


func test_water_cycle_harvests_returns_and_delivers_capped() -> void:
	var state := _base_state()
	state.resources.water = 520
	_add_water_post(state, "source-1", "waterSource", 4, 2)
	WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles.get("source-1")
	check(cycle != null, "cycle cree pour la source dotee")
	if cycle == null:
		return
	equal(cycle.kind, "water", "charge d'eau")
	equal(cycle.target, Vector2i(4, 2), "cible : case du poste")
	equal(cycle.home, Vector2i(2, 2), "retour au Centre")
	check(cycle.delivery, "livraison au retour")
	equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "depart du Centre vers la source")
	equal(cycle.travel_total, 2, "distance Centre - source")
	for _step in range(2):
		WorkCycles.advance(state)
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "arrive a la source")
	equal(cycle.capacity, 112, "huit recoltes de quatorze eau")
	for _step in range(8):
		WorkCycles.advance(state)
	equal(cycle.load, 112, "charge pleine")
	equal(state.resources.water, 520, "eau non creditee avant le Centre")
	equal(cycle.phase, WorkCycles.PHASE_RETURN, "retour vers le Centre")
	equal(cycle.travel_total, 2, "distance source - Centre")
	for _step in range(2):
		WorkCycles.advance(state)
	equal(cycle.trips, 1, "un voyage livre")
	equal(cycle.load, 0, "charge videe")
	equal(state.resources.water, 600, "eau creditee et plafonnee")
	equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "repart pour un second voyage")
	equal(cycle.home, Vector2i(2, 2), "toujours le Centre comme retour")
	for _step in range(2):
		WorkCycles.advance(state)
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "second voyage arrive a la source")


func test_direct_water_law_cut_with_flag_and_kept_without() -> void:
	var state := _base_state(true)
	_add_water_post(state, "near", "waterSource", 3, 2)
	var far := _add_water_post(state, "far", "well", 6, 2)
	far.goods_delay_ticks = 2
	Production.produce_water(state)
	equal(state.resources.water, 0, "loi directe coupee : aucune eau")
	equal(state.shipments.size(), 0, "loi directe coupee : aucun colis")
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 2, "deux cycles d'eau en mode economique")
	var legacy := _base_state(false)
	_add_water_post(legacy, "near", "waterSource", 3, 2)
	var legacy_far := _add_water_post(legacy, "far", "well", 6, 2)
	legacy_far.goods_delay_ticks = 2
	WorkCycles.advance(legacy)
	equal(legacy.worker_cycles.size(), 0, "aucun cycle d'eau sans le drapeau")
	Production.produce_water(legacy)
	equal(legacy.resources.water, 10, "loi intacte : poste voisin livre 10 eau")
	equal(legacy.shipments.size(), 1, "loi intacte : poste eloigne en colis")
	equal(legacy.shipments[0].amount, 10, "colis de dix eau")


func test_water_cycle_stops_without_hands_or_on_rest() -> void:
	var state := _base_state()
	state.resources.water = 40
	var post := _add_water_post(state, "source-1", "waterSource", 4, 2)
	for _step in range(4):
		WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles.get("source-1")
	check(cycle != null and cycle.load > 0, "porteur en pleine recolte")
	post.staffed = false
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 0, "poste sans main : cycle retire")
	for _step in range(12):
		WorkCycles.advance(state)
	equal(state.resources.water, 40, "aucune livraison sans main")
	post.staffed = true
	WorkCycles.advance(state)
	post.active = false
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 0, "poste arrete : cycle retire")
	post.active = true
	WorkCycles.advance(state)
	state.resting_workplaces["source-1"] = true
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 0, "poste au repos d'outil : cycle retire")
	state.resting_workplaces.erase("source-1")
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 1, "poste de nouveau disponible : cycle recree")


func test_first_trip_with_empty_reserve_is_short_then_full() -> void:
	var state := _base_state()
	state.resources.water = 0
	_add_water_post(state, "source-1", "waterSource", 3, 2)
	WorkCycles.advance(state)
	WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles["source-1"]
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "arrive a la source")
	equal(cycle.capacity, 24, "reserve vide : premier voyage a deux recoltes")
	WorkCycles.advance(state)

	equal(cycle.load, 12, "premiere recolte")
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "la charge n'est pas pleine")
	WorkCycles.advance(state)
	equal(cycle.load, 24, "deux recoltes")
	equal(cycle.phase, WorkCycles.PHASE_RETURN, "charge pleine : retour au Centre")
	WorkCycles.advance(state)
	equal(state.resources.water, 24, "livraison rapide au Centre")
	equal(cycle.trips, 1, "un voyage livre")
	equal(cycle.capacity, 96, "voyage suivant plein : huit recoltes")
	equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "repart pour un voyage plein")


func test_real_opening_with_governor_keeps_water_positive() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	var governor := Governor.new()
	var broken := ""
	for _turn in range(TURNS):
		Simulation.step_simulation(state)
		governor.play_turn(state)
		var problems := GameAudit.check(state)
		if not problems.is_empty() and broken == "":
			broken = problems[0]
	equal(broken, "", "audit sain sur %d ticks" % TURNS)
	equal(ColonyReads.count_type(state, "waterSource"), 1, "une source d'eau")
	var water_cycle: WorkCycles.Cycle = null
	for cycle in state.worker_cycles.values():
		if (cycle as WorkCycles.Cycle).kind == "water":
			water_cycle = cycle
	check(water_cycle != null, "cycle du porteur d'eau actif")
	check(state.resources.water > 0, "eau positive en fin de partie (%d)" % state.resources.water)
	check(state.satisfaction >= 50, "satisfaction tenue (%d)" % state.satisfaction)
	check(state.population >= 8, "population tenue (%d)" % state.population)
