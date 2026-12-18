extends "res://tests/test_case.gd"
## Recoltes rares, age 1 (mecanique Godot) : tirage deterministe par tick et
## case, 24 % d'herbes sur 100 unites, total preleve inchange, stock hors
## snapshots, integration au tick avec le guerisseur.

func _gather_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "rare", "width": 10, "height": 10, "blocked_cells": []})
	state.tick = 2
	state.population = 5
	state.resources.food = 0
	state.resources.water = 30
	state.resources.wood = 20
	state.resources.stone = 10
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var hut := Building.create_building("building-1", "gatheringHut", 4, 5)
	hut.status = "operational"
	hut.staffed = true
	state.buildings[hut.id] = hut
	var deposit := Deposit.new()
	deposit.remaining = 100
	deposit.capacity = 100
	state.food_deposits[Cells.cell_key(4, 6)] = deposit
	return state


func test_rare_draw_is_deterministic_and_24_percent() -> void:
	var state := GameState.new()
	state.tick = 2
	var herbs := 0
	var draws: Array[bool] = []
	for index in range(100):
		var rare := Gathering._is_rare(state, 12, 12, index)
		draws.append(rare)
		if rare:
			herbs += 1
	equal(herbs, 24, "24 herbes sur 100 unites")
	for index in range(100):
		equal(
			Gathering._is_rare(state, 12, 12, index),
			draws[index],
			"meme tick, meme case, meme unite : meme tirage (%d)" % index,
		)
	var other_tick := GameState.new()
	other_tick.tick = 3
	var different := false
	for index in range(100):
		if Gathering._is_rare(other_tick, 12, 12, index) != draws[index]:
			different = true
	check(different, "un autre tick change le tirage")
	state.gather_rare_rate = 0.0
	var none := 0
	for index in range(100):
		if Gathering._is_rare(state, 12, 12, index):
			none += 1
	equal(none, 0, "taux nul : aucune herbe")
	equal(Gathering.expected_food(8, 0.24), 6, "nourriture attendue avec 24 % d'herbes")
	equal(Gathering.expected_food(8, 0.0), 8, "nourriture attendue sans herbes")


func test_gathering_splits_food_and_herbs_without_changing_total() -> void:
	var state := _gather_state()
	var deposit: Deposit = state.food_deposits[Cells.cell_key(4, 6)]
	var taken := Gathering.produce_gathered_food(state)
	equal(taken, 8, "huit unites prelevees au sol")
	equal(deposit.remaining, 92, "le gisement a perdu huit unites")
	equal(state.resources.food + state.herbs, 8, "nourriture + herbes = total preleve")
	check(state.resources.food > 0, "de la nourriture arrivee")
	check(state.herbs > 0, "des herbes rares arrivees")
	equal(state.shipments.size(), 0, "aucun colis pour un poste voisin")
	var snapshot := state_snapshot(state)
	check(not snapshot.has("herbs"), "les herbes restent hors snapshot")
	check(not (snapshot["resources"] as Dictionary).has("herbs"), "ressources d'oracle intactes")


func test_tick_harvests_herbs_and_healer_consumes_them() -> void:
	var state := _gather_state()
	state.tick = 0
	state.resources.food = 30
	var healer_cell := Vector2i(-1, -1)
	for cell in Cells.orthogonal_neighbors(4, 4):
		if not state.world.is_blocked(cell.x, cell.y) and cell != Vector2i(4, 5):
			healer_cell = cell
			break
	check(healer_cell != Vector2i(-1, -1), "case libre pour le guerisseur")
	var healer := Building.create_building("building-2", "healer", healer_cell.x, healer_cell.y)
	healer.status = "operational"
	healer.staffed = true
	state.buildings[healer.id] = healer
	var treated := 0
	for _index in range(12):
		Simulation.step_simulation(state)
		treated += state.healer_treated
	check(state.herbs > 0, "herbes recoltees au stock (%d)" % state.herbs)
	check(treated >= 1, "le guerisseur a soigne au moins un tick (%d)" % treated)
	check(state.herbs + treated > 0, "herbes recoltees puis consommees")
	var problems := GameAudit.check(state)
	equal(problems.is_empty(), true, "etat sain apres recolte rare : %s" % str(problems))
