class_name Inspector
extends RefCounted
## Selection de batiment : trouve l'identifiant du batiment pose sur une case,
## ou "" si la case est libre.


static func building_at(state: GameState, cell: Vector2i) -> String:
	for id in state.buildings:
		var building: Building = state.buildings[id]
		if building.x == cell.x and building.y == cell.y:
			return str(id)
	return ""
