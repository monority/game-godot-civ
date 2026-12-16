class_name Inspector
extends RefCounted
## Selection de batiment : trouve l'identifiant du batiment pose sur une case,
## ou "" si la case est libre ; rend la case d'un batiment, ou `NO_CELL`.

const NO_CELL := Vector2i(-1, -1)


static func building_at(state: GameState, cell: Vector2i) -> String:
	for id in state.buildings:
		var building: Building = state.buildings[id]
		if building.x == cell.x and building.y == cell.y:
			return str(id)
	return ""


static func cell_of(state: GameState, building_id: String) -> Vector2i:
	if building_id == "" or not state.buildings.has(building_id):
		return NO_CELL
	var building: Building = state.buildings[building_id]
	return Vector2i(building.x, building.y)
