extends "res://tests/test_case.gd"
## Trace d'une route au glisser : ouverture, ajout de cases valides, pose au
## relachement, abandon sans ecriture.

func _road_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "road-draw", "width": 8, "height": 8, "blocked_cells": []})
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


## `count` cases libres de suite sur la ligne `y`, hors case du Centre.
func _free_row(state: GameState, y: int, count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(state.world.width):
		if state.world.is_blocked(x, y) or (x == 2 and y == 2):
			cells.clear()
			continue
		cells.append(Vector2i(x, y))
		if cells.size() == count:
			return cells
	return []


func test_drag_places_road_and_cancel_abandons() -> void:
	var state := _road_state()
	var row := _free_row(state, 3, 3)
	check(row.size() == 3, "trois cases libres sur la ligne 3")
	if row.size() < 3:
		return
	var drawing := RoadDrawing.new()
	var refused := drawing.begin(state, Vector2i(2, 2))
	check(not bool(refused["ok"]), "case du Centre refusee")
	check(not drawing.dragging, "aucun trace apres refus")
	var opened := drawing.begin(state, row[0])
	check(bool(opened["ok"]), "trace ouvert")
	check(drawing.dragging and drawing.path.size() == 1, "une case dans le trace")
	var second := row[1]
	drawing.add(second)
	drawing.add(second)
	equal(drawing.path.size(), 2, "case ajoutee une seule fois")
	check(bool(drawing.validate(row[2])["ok"]), "prochaine case valide")
	var placed := drawing.finish()
	check(bool(placed["ok"]), "route posee")
	check(not drawing.dragging and drawing.path.is_empty(), "trace ferme")
	equal(state.roads.size(), 1, "une route dans l'etat")
	var cells := (state.roads["road-1"] as Road).cells
	equal(cells.size(), 2, "deux cases posees")
	check(cells.has(Cells.cell_key(row[0].x, row[0].y)), "premiere case posee")
	check(cells.has(Cells.cell_key(second.x, second.y)), "seconde case posee")
	drawing.begin(state, row[2])
	drawing.cancel()
	check(not drawing.dragging and drawing.path.is_empty(), "trace abandonne")
	equal(state.roads.size(), 1, "aucune route apres abandon")
