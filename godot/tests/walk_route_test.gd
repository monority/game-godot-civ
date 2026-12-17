extends "res://tests/test_case.gd"
## Chemin a pied du decor age 1 : cases libres seulement, portes des
## batiments, ordre deterministe, aucun trajet si la carte ferme le passage.

func _fresh() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "walk", "width": 8, "height": 8, "blocked_cells": []})
	state.population = 2
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var house := Building.create_building("building-1", "residence", 4, 6)
	house.status = "operational"
	state.buildings[house.id] = house
	return state


func test_route_between_buildings_uses_free_cells_only() -> void:
	var state := _fresh()
	var path := WalkRoute.between(state, Vector2i(4, 6), Vector2i(4, 4))
	check(path.size() >= 2, "chemin d'au moins deux cases")
	for index in path.size():
		var cell := path[index]
		check(state.world.in_bounds(cell.x, cell.y), "case dans la carte")
		check(cell != Vector2i(4, 4) and cell != Vector2i(4, 6), "case libre, pas un batiment")
		if index > 0:
			var step := cell - path[index - 1]
			check(absi(step.x) + absi(step.y) == 1, "pas orthogonal")
	var first := path[0]
	var last := path[path.size() - 1]
	check(absi(first.x - 4) + absi(first.y - 6) == 1, "depart voisin de la maison")
	check(absi(last.x - 4) + absi(last.y - 4) == 1, "arrivee voisine du Centre")
	check(path == WalkRoute.between(state, Vector2i(4, 6), Vector2i(4, 4)), "chemin deterministe")


func test_route_is_empty_without_a_free_path() -> void:
	var state := _fresh()
	equal(
		WalkRoute.between(state, Vector2i(4, 4), Vector2i(4, 4)).size(), 0,
		"meme case : aucun chemin",
	)
	var blocked := [Vector2i(4, 3), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 5)]
	for index in blocked.size():
		var cell: Vector2i = blocked[index]
		var wall := Building.create_building("wall-%d" % index, "residence", cell.x, cell.y)
		wall.status = "operational"
		state.buildings[wall.id] = wall
	equal(
		WalkRoute.between(state, Vector2i(4, 6), Vector2i(4, 4)).size(), 0,
		"Centre entoure : aucun chemin",
	)
