extends "res://tests/test_case.gd"
## Cycles de travail des postes de gisement (Godot seul) : trajet du Centre
## a la ressource, prelevement unite par unite, retour au Centre quand la
## charge est pleine, ciblage deterministe et arret propre.

func _base_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "cycles", "width": 10, "height": 10, "blocked_cells": []})
	state.population = 1
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _add_post(state: GameState, id: String, type: String, x: int, y: int) -> Building:
	var building := Building.create_building(id, type, x, y)
	building.status = "operational"
	building.staffed = true
	building.active = true
	state.buildings[building.id] = building
	return building


func _deposit(amount: int, kind: String = "") -> Deposit:
	var deposit := Deposit.new()
	deposit.remaining = amount
	deposit.capacity = maxi(amount, 100)
	deposit.kind = kind
	return deposit


func test_lumberjack_walks_harvests_three_and_returns() -> void:
	var state := _base_state()
	_add_post(state, "building-1", "lumberCamp", 3, 3)
	state.wood_deposits[Cells.cell_key(4, 3)] = _deposit(100)
	WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles.get("building-1")
	check(cycle != null, "cycle cree pour le camp dote")
	if cycle == null:
		return
	equal(cycle.kind, "wood", "charge de bois")
	equal(cycle.target, Vector2i(4, 3), "cible : case de bois voisine")
	equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "depart vers le bois")
	equal(cycle.travel_total, 3, "distance du Centre a la case de bois")
	for _step in range(3):
		WorkCycles.advance(state)
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "arrive sur le bois")
	equal(cycle.load, 0, "aucune unite avant de couper")
	var loads: Array = []
	for _step in range(3):
		WorkCycles.advance(state)
		loads.append(cycle.load)
	same_check(loads, [1, 2, 3], "un, deux, trois bois")
	equal(cycle.phase, WorkCycles.PHASE_RETURN, "charge pleine : retour au Centre")
	equal(cycle.travel_total, 3, "distance du retour")
	for _step in range(3):
		WorkCycles.advance(state)
	equal(cycle.trips, 1, "un voyage livre")
	equal(cycle.load, 0, "charge videe au Centre")
	equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "repart pour un second voyage")
	equal((state.wood_deposits[Cells.cell_key(4, 3)] as Deposit).remaining, 100, "le gisement n'est pas touche")
	equal(state.resources.wood, 0, "le stock n'est pas touche")


func test_gathering_quarry_and_hunting_targets() -> void:
	var state := _base_state()
	_add_post(state, "hut", "gatheringHut", 3, 4)
	state.food_deposits[Cells.cell_key(3, 5)] = _deposit(500, "game")
	state.food_deposits[Cells.cell_key(5, 4)] = _deposit(80)
	state.food_deposits[Cells.cell_key(3, 6)] = _deposit(40)
	var hut: Building = state.buildings["hut"]
	equal(WorkCycles.pick_target(state, hut), Vector2i(5, 4), "cueillette : terre la plus fournie, pas le gibier")
	(state.food_deposits[Cells.cell_key(5, 4)] as Deposit).remaining = 0
	equal(WorkCycles.pick_target(state, hut), Vector2i(3, 6), "repli sur la seconde terre")
	_add_post(state, "camp", "huntingCamp", 4, 4)
	var camp: Building = state.buildings["camp"]
	equal(WorkCycles.pick_target(state, camp), Vector2i(3, 5), "chasse : seul le gibier est vise")
	_add_post(state, "quarry", "quarry", 7, 4)
	state.wood_deposits[Cells.cell_key(8, 4)] = _deposit(200)
	state.stone_deposits[Cells.cell_key(7, 5)] = _deposit(150)
	var quarry: Building = state.buildings["quarry"]
	equal(WorkCycles.pick_target(state, quarry), Vector2i(7, 5), "carriere : la pierre voisine")
	WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles.get("hut")
	check(cycle != null and cycle.kind == "food", "cycle de cueillette en nourriture")


func test_retarget_after_depletion_then_returns_and_clears() -> void:
	var state := _base_state()
	_add_post(state, "building-1", "lumberCamp", 3, 3)
	state.wood_deposits[Cells.cell_key(4, 3)] = _deposit(100)
	state.wood_deposits[Cells.cell_key(3, 2)] = _deposit(50)
	for _step in range(5):
		WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles["building-1"]
	equal(cycle.load, 1, "une unite dans le sac")
	(state.wood_deposits[Cells.cell_key(4, 3)] as Deposit).remaining = 0
	WorkCycles.advance(state)
	equal(cycle.phase, WorkCycles.PHASE_RETURN, "bois epuise avec charge : retour")
	for _step in range(3):
		WorkCycles.advance(state)
	equal(cycle.trips, 1, "charge livree")
	equal(cycle.target, Vector2i(3, 2), "nouvelle cible sur le bois restant")
	equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "repart vers le nouveau bois")
	(state.buildings["building-1"] as Building).staffed = false
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 0, "poste sans main : cycle retire")
	(state.buildings["building-1"] as Building).staffed = true
	WorkCycles.advance(state)
	(state.buildings.erase("building-1"))
	WorkCycles.advance(state)
	equal(state.worker_cycles.size(), 0, "poste demoli : cycle retire")


func test_tick_runs_work_cycles_without_changing_laws() -> void:
	var state := _base_state()
	_add_post(state, "building-1", "lumberCamp", 3, 3)
	state.wood_deposits[Cells.cell_key(4, 3)] = _deposit(100)
	Simulation.step_simulation(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles.get("building-1")
	check(cycle != null, "le tick avance le cycle")
	if cycle != null:
		equal(cycle.phase, WorkCycles.PHASE_TO_WORK, "depart au premier tick")
		equal(cycle.target, Vector2i(4, 3), "cible du tick")
	check(GameAudit.check(state).is_empty(), "audit sain avec des cycles")
