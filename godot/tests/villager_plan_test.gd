extends "res://tests/test_case.gd"
## Places des habitants sans poste, age 1 : les porteurs de chauffage ne
## s'ajoutent pas aux flaneurs.

func test_heating_carriers_are_not_counted_as_idle_villagers() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "carrier-idle", "width": 10, "height": 10, "blocked_cells": []})
	state.tick = 60
	state.population = 8
	state.resources.wood = 10
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var house_cells := [Vector2i(6, 4), Vector2i(6, 5)]
	for index in house_cells.size():
		var cell: Vector2i = house_cells[index]
		var house := Building.create_building("house-%d" % index, "residence", cell.x, cell.y)
		house.status = "operational"
		house.active = true
		state.buildings[house.id] = house
	var hut_cells := [Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(3, 4)]
	for index in hut_cells.size():
		var cell: Vector2i = hut_cells[index]
		var hut := Building.create_building("hut-%d" % index, "gatheringHut", cell.x, cell.y)
		hut.status = "operational"
		hut.staffed = true
		state.buildings[hut.id] = hut
	equal(Heating.carrier_count(state), 1, "un porteur de chauffage en automne")
	var view := WorkerView.new()
	view.bind(state)
	equal(view.carrier_tokens.size(), 1, "porteur visible")
	equal(view.villager_tokens.size(), 3, "huit habitants moins quatre postes et un porteur")
	view.free()
