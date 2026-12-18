extends "res://tests/test_case.gd"
## Recolte economique sans gaspillage (Godot seul) : un gisement fini (bois,
## pierre) n'est preleve que dans la place libre du stock materiaux ; stock
## plein, le cycle attend au gisement ; la place liberee est reprise au tick
## suivant.

func _base_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "stock-room", "width": 10, "height": 10, "blocked_cells": []})
	state.population = 1
	state.work_cycles_take_stock = true
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _add_post(state: GameState, id: String, type: String, x: int, y: int) -> Building:
	var building := Building.create_building(id, type, x, y)
	building.status = "operational"
	building.staffed = true
	state.buildings[building.id] = building
	return building


func _deposit(amount: int) -> Deposit:
	var deposit := Deposit.new()
	deposit.remaining = amount
	deposit.capacity = maxi(amount, 100)
	return deposit


func test_wood_harvest_stops_at_the_material_cap() -> void:
	var state := _base_state()
	var cap := Storage.material_capacity(state.rules, state.buildings)
	state.resources.wood = cap
	_add_post(state, "camp", "lumberCamp", 3, 3)
	var deposit := _deposit(100)
	state.wood_deposits[Cells.cell_key(4, 3)] = deposit
	for _step in range(10):
		WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles["camp"]
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "le bucheron attend au gisement")
	equal(cycle.load, 0, "sac vide tant que le stock est plein")
	equal(deposit.remaining, 100, "le gisement n'est pas coupe pour rien")
	equal(state.resources.wood, cap, "le stock ne depasse pas le plafond")
	state.resources.wood = cap - 2
	WorkCycles.advance(state)
	equal(deposit.remaining, 98, "place partielle : deux unites prelevees")
	equal(cycle.load, 2, "deux unites dans le sac")
	equal(state.resources.wood, cap, "le stock atteint le plafond sans le depasser")
	WorkCycles.advance(state)
	equal(deposit.remaining, 98, "plus de place : rien de plus")
	equal(cycle.load, 2, "la charge ne grandit plus")
	state.resources.wood = cap - 1
	WorkCycles.advance(state)
	equal(deposit.remaining, 97, "une place liberee : une unite prelevee")
	equal(cycle.load, 3, "trois unites dans le sac")
	equal(state.resources.wood, cap, "stock au plafond apres reprise")
	state.resources.wood = cap - 5
	WorkCycles.advance(state)
	equal(deposit.remaining, 94, "place suffisante : le rendement complet repart")
	equal(cycle.load, 6, "six unites dans le sac")
	equal(state.resources.wood, cap - 2, "le stock reste sous le plafond")


func test_stone_quarry_keeps_its_deposit_when_stock_is_full() -> void:
	var state := _base_state()
	var cap := Storage.material_capacity(state.rules, state.buildings)
	state.resources.stone = cap
	_add_post(state, "quarry", "quarry", 6, 6)
	var deposit := _deposit(100)
	state.stone_deposits[Cells.cell_key(7, 6)] = deposit
	for _step in range(10):
		WorkCycles.advance(state)
	var cycle: WorkCycles.Cycle = state.worker_cycles["quarry"]
	equal(cycle.phase, WorkCycles.PHASE_HARVEST, "le carrier attend a la carriere")
	equal(cycle.load, 0, "sac vide tant que la pierre est pleine")
	equal(deposit.remaining, 100, "la carriere ne taille pas pour rien")
	equal(state.resources.stone, cap, "la pierre ne depasse pas le plafond")
	state.resources.stone = cap - 1
	WorkCycles.advance(state)
	equal(deposit.remaining, 99, "une place liberee : une pierre prelevee")
	equal(cycle.load, 1, "une pierre dans le sac")
	equal(state.resources.stone, cap, "pierre au plafond apres reprise")
	var food_state := _base_state()
	food_state.resources.food = Storage.food_capacity(food_state.rules, food_state.buildings)
	food_state.gather_rare_rate = 0.0
	_add_post(food_state, "hut", "gatheringHut", 3, 3)
	var forage := _deposit(100)
	forage.kind = "forage"
	food_state.food_deposits[Cells.cell_key(4, 3)] = forage
	for _step in range(4):
		WorkCycles.advance(food_state)
	var food_cycle: WorkCycles.Cycle = food_state.worker_cycles["hut"]
	equal(forage.remaining, 84, "la nourriture repousse : la recolte continue stock plein")
	equal(food_cycle.load, 16, "deux recoltes de huit unites en charge")


func test_worker_line_reports_waiting_at_deposit() -> void:
	var state := _base_state()
	var cap := Storage.material_capacity(state.rules, state.buildings)
	state.resources.wood = cap
	_add_post(state, "camp", "lumberCamp", 3, 3)
	state.wood_deposits[Cells.cell_key(4, 3)] = _deposit(100)
	for _step in range(10):
		WorkCycles.advance(state)
	var row := ColonyInventory.worker_row(state, "camp")
	equal(
		InventoryCopy.villager_line(row),
		"Bûcheron — attend au gisement (stock plein) · sac vide",
		"ligne du bucheron en attente",
	)
	state.resources.wood = cap - 4
	WorkCycles.advance(state)
	row = ColonyInventory.worker_row(state, "camp")
	equal(
		InventoryCopy.villager_line(row),
		"Bûcheron — récolte · 3/24 bois",
		"place liberee : le cycle repart",
	)
	var food := _base_state()
	food.resources.food = Storage.food_capacity(food.rules, food.buildings)
	food.gather_rare_rate = 0.0
	_add_post(food, "hut", "gatheringHut", 3, 3)
	var forage := _deposit(100)
	forage.kind = "forage"
	food.food_deposits[Cells.cell_key(4, 3)] = forage
	for _step in range(4):
		WorkCycles.advance(food)
	var food_row := ColonyInventory.worker_row(food, "hut")
	check(not bool(food_row.get("waiting", true)), "cueillette : jamais en attente")
	var display := _base_state()
	display.work_cycles_take_stock = false
	display.resources.wood = cap
	_add_post(display, "camp", "lumberCamp", 3, 3)
	display.wood_deposits[Cells.cell_key(4, 3)] = _deposit(100)
	for _step in range(3):
		WorkCycles.advance(display)
	var display_row := ColonyInventory.worker_row(display, "camp")
	check(not bool(display_row.get("waiting", true)), "mode affichage : jamais en attente")
