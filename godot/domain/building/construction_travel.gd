class_name ConstructionTravel
extends RefCounted
## Trajet des materiaux d'un chantier, age 1 (nouvelle mecanique Godot).
## Un manoeuvre amene les materiaux du Centre jusqu'au chantier : a pied,
## une case par tick ; par les routes reliees au Centre, deux cases par tick.
## Le trajet est calcule a la pose dans `Commands.place_building` et stocke
## dans `Building.travel_ticks_left` ; `Building.create_building` le laisse a
## 0 (aucun trajet), ce qui garde les cas d'oracle inchanges.

const NO_CELL := Vector2i(-1, -1)
## Cases franchies par tick sur une route reliee au Centre.
const ROAD_CELLS_PER_TICK := 2


## Ticks de trajet entre le Centre et la case (x, y), au moins 1. Sans
## Centre pose, 1 tick : un chantier sans trajet mesurable reste jouable.
static func travel_ticks(state: GameState, x: int, y: int) -> int:
	var center := colony_center_cell(state)
	if center == NO_CELL:
		return 1
	var walk := maxi(1, absi(x - center.x) + absi(y - center.y))
	var route := _road_route_ticks(state, center, Vector2i(x, y))
	if route > 0 and route < walk:
		return route
	return walk


## Case du Centre de colonie, ou `NO_CELL`.
static func colony_center_cell(state: GameState) -> Vector2i:
	for building: Building in state.buildings.values():
		if building.type == "colonyCenter":
			return Vector2i(building.x, building.y)
	return NO_CELL


## Ticks par la route, ou -1 si aucune route reliee au Centre ne touche la
## case visee. BFS sur les cases de route depuis les voisines du Centre.
static func _road_route_ticks(state: GameState, center: Vector2i, target: Vector2i) -> int:
	var depth := _road_depths(state, center)
	var best := -1
	for neighbor in Cells.orthogonal_neighbors(target.x, target.y):
		var key := Cells.cell_key(neighbor.x, neighbor.y)
		if not depth.has(key):
			continue
		var steps := int(depth[key]) + 2
		var ticks := maxi(1, ceili(float(steps) / float(ROAD_CELLS_PER_TICK)))
		if best < 0 or ticks < best:
			best = ticks
	return best


## Pas de route depuis la premiere route voisine du carre du Centre
## (profondeur 0), comme `Road.access_cells` definit le reseau d'acces.
static func _road_depths(state: GameState, center: Vector2i) -> Dictionary:
	var roads := Road.all_road_cells(state.roads)
	var depth := {}
	var frontier: Array[Vector2i] = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var square := Vector2i(center.x + dx, center.y + dy)
			for neighbor in Cells.orthogonal_neighbors(square.x, square.y):
				var key := Cells.cell_key(neighbor.x, neighbor.y)
				if roads.has(key) and not depth.has(key):
					depth[key] = 0
					frontier.append(neighbor)
	while not frontier.is_empty():
		var next: Array[Vector2i] = []
		for cell in frontier:
			var step := int(depth[Cells.cell_key(cell.x, cell.y)]) + 1
			for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
				var key := Cells.cell_key(neighbor.x, neighbor.y)
				if not roads.has(key) or depth.has(key):
					continue
				depth[key] = step
				next.append(neighbor)
		frontier = next
	return depth
