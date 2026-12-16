extends "res://tests/test_case.gd"
## Portage de l'eau et de la nourriture recoltee jusqu'au stock central :
## poste voisin livre le jour meme, poste eloigne par colis jusqu'a l'arrivee,
## delai pose a la pose selon la distance et les routes, integration au tick.

func _base_state(seed: String = "goods") -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": seed, "width": 14, "height": 14, "blocked_cells": []})
	state.resources.wood = 30
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func test_adjacent_workplace_delivers_same_tick() -> void:
	var state := _base_state()
	var well := Building.create_building("building-1", "well", 5, 4)
	well.status = "operational"
	well.staffed = true
	state.buildings[well.id] = well
	equal(well.goods_delay_ticks, 0, "voisin du Centre : aucun delai")
	Production.produce_water(state)
	equal(state.resources.water, 10, "eau livree le jour meme")
	equal(state.shipments.size(), 0, "aucun colis")
	var hut := Building.create_building("building-2", "gatheringHut", 4, 5)
	hut.status = "operational"
	hut.staffed = true
	state.buildings[hut.id] = hut
	var deposit := Deposit.new()
	deposit.remaining = 50
	deposit.capacity = 100
	state.food_deposits[Cells.cell_key(4, 6)] = deposit
	equal(Gathering.produce_gathered_food(state), 8, "huit unites prelevees au sol")
	equal(state.resources.food + state.herbs, 8, "nourriture et herbes livrees le jour meme")
	check(state.resources.food > 0, "nourriture livree")
	check(state.herbs > 0, "herbes rares livrees")
	equal(state.shipments.size(), 0, "aucun colis de nourriture")


func test_delayed_well_sends_shipment_until_arrival() -> void:
	var state := _base_state()
	var well := Building.create_building("building-1", "well", 4, 7)
	well.status = "operational"
	well.staffed = true
	well.goods_delay_ticks = 2
	state.buildings[well.id] = well
	Production.produce_water(state)
	equal(state.resources.water, 0, "rien au stock le tick de production")
	equal(state.shipments.size(), 1, "un colis en route")
	equal(state.shipments[0].ticks_left, 2, "deux ticks de trajet")
	equal(state.shipments[0].x, 4, "case d'origine x")
	equal(state.shipments[0].y, 7, "case d'origine y")
	GoodsDelivery.advance_shipments(state)
	equal(state.resources.water, 0, "toujours en route apres un tick")
	equal(state.shipments[0].ticks_left, 1, "un tick restant")
	equal(GoodsDelivery.advance_shipments(state), 10, "arrivee du colis")
	equal(state.resources.water, 10, "eau dans le stock")
	equal(state.shipments.size(), 0, "plus de colis")


func test_delayed_gathering_hut_ships_food_to_stock() -> void:
	var state := _base_state()
	var hut := Building.create_building("building-1", "gatheringHut", 4, 7)
	hut.status = "operational"
	hut.staffed = true
	hut.goods_delay_ticks = 1
	state.buildings[hut.id] = hut
	var deposit := Deposit.new()
	deposit.remaining = 50
	deposit.capacity = 100
	state.food_deposits[Cells.cell_key(4, 8)] = deposit
	equal(Gathering.produce_gathered_food(state), 8, "recolte prise au sol")
	equal(state.resources.food, 0, "nourriture pas encore au grenier")
	equal(state.shipments.size(), 1, "un colis de nourriture")
	equal(state.shipments[0].kind, "food", "nature du colis")
	var shipped := state.shipments[0].amount
	equal(shipped + state.herbs, 8, "colis et herbes forment les huit unites")
	check(shipped > 0, "nourriture dans le colis")
	equal(deposit.remaining, 42, "le sol a perdu la recolte")
	GoodsDelivery.advance_shipments(state)
	equal(state.resources.food, shipped, "nourriture arrivee au grenier")
	equal(state.shipments.size(), 0, "plus de colis")


func test_placement_sets_goods_delay_from_travel() -> void:
	var state := _base_state("goods-place")
	var near := Commands.place_building(state, "well", 5, 4)
	check(bool(near["ok"]), "puits voisin pose : %s" % str(near.get("reason", "")))
	if bool(near["ok"]):
		equal((state.buildings["building-1"] as Building).goods_delay_ticks, 0, "voisin : aucun delai")
	var far := Commands.place_building(state, "well", 8, 4)
	check(bool(far["ok"]), "puits a quatre cases : %s" % str(far.get("reason", "")))
	if bool(far["ok"]):
		equal((state.buildings["building-2"] as Building).goods_delay_ticks, 3, "quatre cases : trois ticks")
	state.roads["r1"] = Road.create("r1", ["4,5", "4,6", "4,7"])
	var fast := Commands.place_building(state, "gatheringHut", 4, 8)
	check(bool(fast["ok"]), "hutte au bout de la route : %s" % str(fast.get("reason", "")))
	if bool(fast["ok"]):
		equal((state.buildings["building-3"] as Building).goods_delay_ticks, 1, "route : un tick")


func test_simulation_delays_far_well_water_by_one_tick() -> void:
	var state := _base_state("goods-sim")
	state.population = 1
	var placed := Commands.place_building(state, "well", 4, 6)
	check(bool(placed["ok"]), "puits pose a deux cases")
	if not bool(placed["ok"]):
		return
	var well: Building = state.buildings["building-1"]
	equal(well.goods_delay_ticks, 1, "deux cases : un tick de delai")
	well.status = "operational"
	well.staffed = true
	Simulation.step_simulation(state)
	equal(state.resources.water, 0, "tick 1 : eau en route, rien a boire")
	equal(state.shipments.size(), 1, "un colis d'eau en route")
	Simulation.step_simulation(state)
	equal(state.resources.water, 9, "tick 2 : 10 arrivees, 1 bue")
	equal(state.shipments.size(), 1, "la production du tick 2 est en route")
