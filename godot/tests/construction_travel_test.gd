extends "res://tests/test_case.gd"
## Trajet des materiaux d'un chantier : duree selon la distance et les routes,
## pose, avancement sous manoeuvre, attente sans manoeuvre.

func _travel_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "travel-test", "width": 14, "height": 14, "blocked_cells": []})
	state.population = 1
	state.resources.wood = 30
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _add_road_line(state: GameState, keys: Array) -> void:
	var cells: Array[String] = []
	cells.assign(keys)
	state.roads["r1"] = Road.create("r1", cells)


func test_travel_ticks_grow_with_distance_and_shrink_on_roads() -> void:
	var state := _travel_state()
	equal(ConstructionTravel.travel_ticks(state, 3, 2), 1, "case voisine du Centre")
	equal(ConstructionTravel.travel_ticks(state, 2, 4), 2, "deux cases a pied")
	equal(ConstructionTravel.travel_ticks(state, 2, 6), 4, "quatre cases a pied")
	equal(ConstructionTravel.travel_ticks(state, 6, 2), 4, "quatre cases vers l'est")
	_add_road_line(state, ["2,3", "2,4", "2,5"])
	equal(ConstructionTravel.travel_ticks(state, 2, 6), 2, "route droite : 4 cases en 2 ticks")
	equal(ConstructionTravel.travel_ticks(state, 2, 4), 1, "deux cases par la route")
	_add_road_line(state, ["10,10"])
	equal(ConstructionTravel.travel_ticks(state, 10, 11), 17, "route non reliee ignoree")
	var alone := GameState.new()
	alone.world = state.world
	equal(ConstructionTravel.travel_ticks(alone, 5, 5), 1, "sans Centre, un tick")


func test_placed_site_walks_only_with_a_manoeuvre() -> void:
	var state := _travel_state()
	var placed := Commands.place_building(state, "residence", 2, 6)
	check(bool(placed["ok"]), "maison posee : %s" % str(placed.get("reason", "")))
	if not bool(placed["ok"]):
		return
	var site: Building = state.buildings["building-1"]
	equal(site.travel_ticks_left, 4, "quatre ticks de trajet")
	equal(site.construction_ticks_left, 3, "portage et construction inchanges")
	Simulation.step_ticks(state, 3)
	equal(site.travel_ticks_left, 1, "encore un tick de trajet apres trois ticks")
	equal(site.construction_ticks_left, 3, "materiaux pas encore portes")
	Simulation.step_simulation(state)
	equal(site.travel_ticks_left, 0, "arrive au quatrieme tick")
	equal(site.construction_ticks_left, 2, "le tick d'arrivee porte les materiaux")
	equal(site.status, "underConstruction", "encore un chantier apres le portage")
	Simulation.step_simulation(state)
	equal(site.status, "operational", "construit le tick suivant")
	equal(site.construction_ticks_left, 0, "plus de travail")


func test_site_waits_without_manoeuvre_and_adjacent_site_is_unchanged() -> void:
	var state := _travel_state()
	state.population = 0
	var placed := Commands.place_building(state, "residence", 2, 6)
	check(bool(placed["ok"]), "maison posee sans main libre")
	if not bool(placed["ok"]):
		return
	var site: Building = state.buildings["building-1"]
	Simulation.step_ticks(state, 5)
	equal(site.travel_ticks_left, 4, "sans manoeuvre, le trajet attend")
	equal(site.status, "underConstruction", "sans manoeuvre, le chantier attend")
	var near := _travel_state()
	var adjacent := Commands.place_building(near, "residence", 3, 2)
	check(bool(adjacent["ok"]), "maison voisine du Centre")
	if not bool(adjacent["ok"]):
		return
	var close_site: Building = near.buildings["building-1"]
	equal(close_site.travel_ticks_left, 1, "un tick pour une case voisine")
	Simulation.step_ticks(near, 2)
	equal(close_site.status, "operational", "voisine : deux ticks comme avant")


func test_road_shortens_placed_site_travel() -> void:
	var state := _travel_state()
	_add_road_line(state, ["2,3", "2,4", "2,5"])
	var placed := Commands.place_building(state, "residence", 2, 6)
	check(bool(placed["ok"]), "maison posee au bout de la route")
	if not bool(placed["ok"]):
		return
	var site: Building = state.buildings["building-1"]
	equal(site.travel_ticks_left, 2, "deux ticks par la route au lieu de quatre")
	Simulation.step_ticks(state, 3)
	equal(site.status, "operational", "fini en trois ticks avec la route")
