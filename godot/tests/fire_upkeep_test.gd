extends "res://tests/test_case.gd"
## Porteur de bois des feux de camp, age 1 (mecanique Godot) : prise au stock
## au depart, versement dans la reserve du feu a l'arrivee, retour du bois si
## le feu disparait, main libre exigee, porteur visible et selectionnable.

const GOVERNOR_TURNS := 400


func _state(population: int = 5, wood: int = 20) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "fire-upkeep", "width": 8, "height": 8, "blocked_cells": []})
	state.population = population
	state.resources.food = 500
	state.resources.water = 500
	state.resources.wood = wood
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _fire(state: GameState, reserve: int = 0) -> Building:
	var fire := Building.create_building("fire-1", "campfire", 2, 4)
	fire.status = "operational"
	fire.wood = reserve
	state.buildings[fire.id] = fire
	return fire


func test_carrier_fills_reserve_and_fire_burns_from_it() -> void:
	var state := _state(5, 20)
	var fire := _fire(state)
	check(not Campfire.is_lit(fire), "reserve vide : feu eteint meme avec du bois au stock")
	equal(Campfire.burn_wood(state), 0, "aucune buche brulee sans reserve")
	equal(state.resources.wood, 20, "le stock global n'est pas touche par la combustion")
	equal(FireSupply.carrier_count(state), 1, "un porteur libre pour le feu")
	Simulation.step_simulation(state)
	equal(state.resources.wood, 14, "6 buches prises au depart")
	equal(fire.wood, 0, "encore rien dans la reserve")
	equal(state.campfire_lit, 0, "feu eteint sans reserve")
	Simulation.step_simulation(state)
	equal(fire.wood, 0, "le porteur marche (distance 2)")
	Simulation.step_simulation(state)
	equal(fire.wood, 6, "6 buches versees a l'arrivee")
	equal(state.campfire_lit, 0, "le depot vient apres la combustion du tick")
	Simulation.step_simulation(state)
	equal(fire.wood, 5, "le feu brule dans sa reserve")
	equal(state.campfire_lit, 1, "un feu allume")
	equal(Campfire.satisfaction_bonus(state), 6, "bonus du feu")
	Simulation.step_simulation(state)
	equal(fire.wood, 4, "encore une buche brulee")
	equal(state.resources.wood, 8, "second voyage pris au stock")
	equal(state.fire_trips.size(), 1, "un seul porteur pour le feu")


func test_no_free_hand_means_no_carrier() -> void:
	var state := _state(1, 20)
	var fire := _fire(state)
	var source := Building.create_building("source-1", "waterSource", 4, 5)
	source.status = "operational"
	state.buildings[source.id] = source
	equal(Heating.posted_hands(state), 1, "la source occupe la seule main")
	equal(FireSupply.carrier_count(state), 0, "aucune main libre : aucun porteur")
	Simulation.step_ticks(state, 4)
	check(state.fire_trips.is_empty(), "aucun trajet n'a commence")
	equal(state.resources.wood, 20, "le stock global n'est pas entame")
	equal(fire.wood, 0, "la reserve reste vide")
	equal(state.campfire_lit, 0, "le feu reste eteint")


func test_trip_returns_wood_when_fire_disappears_or_reserve_low() -> void:
	var state := _state(5, 20)
	var fire := _fire(state)
	Simulation.step_simulation(state)
	equal(state.resources.wood, 14, "charge prise au depart")
	equal(state.fire_trips.size(), 1, "un trajet en cours")
	state.buildings.erase(fire.id)
	Simulation.step_simulation(state)
	equal(state.resources.wood, 20, "feu disparu : les buches reviennent au stock")
	check(state.fire_trips.is_empty(), "trajet annule")
	equal(FireSupply.carrier_count(state), 0, "plus de porteur sans feu")
	var partial := _state(5, 20)
	var low := _fire(partial, Campfire.RESERVE_CAPACITY - 2)
	FireSupply.advance(partial)
	equal(partial.resources.wood, 18, "seule la place libre du feu est prise (2 buches)")
	equal(partial.fire_trips.size(), 1, "trajet lance")
	FireSupply.advance(partial)
	FireSupply.advance(partial)
	equal(low.wood, Campfire.RESERVE_CAPACITY, "la reserve plafonne a son maximum")
	equal(partial.resources.wood, 18, "aucune buche en trop n'est debitee")


func test_fire_carrier_visible_clickable_and_listed() -> void:
	var state := _state(4, 10)
	var fire := _fire(state, 5)
	equal(VillagerPlan.places(state, []).size(), 3, "le porteur du feu n'est pas un flaneur")
	FireSupply.advance(state)
	var view := WorkerView.new()
	view.bind(state)
	equal(view.carrier_tokens.size(), 1, "un porteur de bois visible")
	var token := view.carrier_tokens[0]
	check(token.get_node_or_null("Pack") is MultiMeshInstance3D, "sac de bois")
	equal(str(token.get_meta("kind")), "wood", "nature du porteur")
	var target: Dictionary = token.get_meta("target")
	equal(str(target.get("role")), "fire", "role du porteur")
	equal(SelectionCopy.title(state, target), "Habitant — Porteur de bois", "titre du porteur")
	equal(
		SelectionCopy.line(state, target),
		"Porte du bois vers Feu de camp (2,4).",
		"ligne du porteur",
	)
	var start := token.position
	view.advance(0.5)
	check(start.distance_to(token.position) > 0.1, "le porteur marche vers le feu")
	view.free()
	var lines: Array[String] = []
	for row in ColonyInventory.villagers(state):
		lines.append(InventoryCopy.villager_line(row))
	check(lines.has("Feu de camp : 1 porteur de bois"), "ligne d'inventaire du porteur")
	fire.wood = Campfire.RESERVE_CAPACITY
	state.fire_trips.clear()
	equal(FireSupply.carrier_count(state), 0, "reserve pleine : plus de porteur")
	equal(VillagerPlan.places(state, []).size(), 4, "les quatre habitants se rassemblent")


func test_fire_carrier_uses_a_road_from_the_center() -> void:
	var state := _state(5, 20)
	state.roads["road-1"] = Road.create("road-1", ["3,4"])
	var fire := _fire(state)
	equal(ConstructionTravel.travel_ticks(state, fire.x, fire.y), 1, "route : un tick")
	FireSupply.advance(state)
	equal(state.resources.wood, 14, "charge prise au depart")
	equal(fire.wood, 0, "le porteur marche encore")
	FireSupply.advance(state)
	equal(fire.wood, 6, "arrivee au deuxieme tick par la route")
	equal(state.fire_trips.size(), 1, "retour par la route")
	FireSupply.advance(state)
	equal(fire.wood, 6, "la reserve ne bouge pas au retour")
	equal(state.resources.wood, 8, "retour en un tick, second voyage pris")


func test_opening_with_governor_keeps_the_fire_alive() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	var governor := Governor.new()
	var broken := 0
	var lit_ticks := 0
	var autumn_dry := 0
	for _turn in range(GOVERNOR_TURNS):
		Simulation.step_simulation(state)
		governor.play_turn(state)
		if not GameAudit.check(state).is_empty():
			broken += 1
		if state.campfire_lit >= 1:
			lit_ticks += 1
		if _autumn_dry(state):
			autumn_dry += 1
	equal(broken, 0, "aucune violation en %d ticks" % GOVERNOR_TURNS)
	equal(state.population, 8, "huit habitants")
	equal(ColonyReads.count_active(state, "campfire"), 1, "un feu de camp actif")
	check(lit_ticks >= 370, "le feu brule presque tout le temps (%d ticks)" % lit_ticks)
	equal(autumn_dry, 0, "aucun tick sec en automne : la reserve couvre la saison")
	check(state.fire_trips.size() <= FireSupply.MAX_CARRIERS, "un porteur au plus")
	check(state.satisfaction >= 50, "satisfaction tenue (%d)" % state.satisfaction)


## Vrai quand un feu operationnel a une reserve vide en automne.
func _autumn_dry(state: GameState) -> bool:
	if str(Season.current_season(state.tick)["id"]) != "autumn":
		return false
	for building: Building in state.buildings.values():
		if building.type == "campfire" and building.is_active() and building.wood == 0:
			return true
	return false
