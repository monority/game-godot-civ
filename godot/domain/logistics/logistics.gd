class_name Logistics
extends RefCounted
## Rendement logistique — portage de `src/domain/logistics/logistics.ts`.
## La production d'un chantier d'extraction baisse avec la distance routiere
## jusqu'au depot le plus proche : 100 % dans le rayon libre, puis -4 % par
## pas, plancher a 60 %. Sans depot, tout est a 100 %.

const LOGISTICS_FREE_RADIUS := 12
const LOGISTICS_DECAY_PER_CELL := 4
const LOGISTICS_FLOOR_PERCENT := 60
const WHEELBARROW_FREE_RADIUS_BONUS := 6


## Distances de route : cle de case -> nombre de pas jusqu'au premier depot.
class Map:
	extends RefCounted

	var distance := {}


static func free_logistics_radius(state: GameState) -> int:
	return (
		LOGISTICS_FREE_RADIUS
		+ Progression.tech_level(state.researched_techs, "logisticsRadius")
		* WHEELBARROW_FREE_RADIUS_BONUS
	)


## Parcours en largeur sur le graphe des routes depuis les cases voisines des
## depots operationnels et actifs.
static func build_map(state: GameState) -> Map:
	var map := Map.new()
	var roads := Road.all_road_cells(state.roads)
	var frontier: Array[String] = []
	for building: Building in state.buildings.values():
		if building.type != "warehouse" or not building.is_active():
			continue
		for cell in Cells.orthogonal_neighbors(building.x, building.y):
			var key := Cells.cell_key(cell.x, cell.y)
			if roads.has(key) and not map.distance.has(key):
				map.distance[key] = 0
				frontier.append(key)
	while not frontier.is_empty():
		var next_frontier: Array[String] = []
		for key in frontier:
			var depth: int = int(map.distance[key])
			var cell := Cells.parse_cell_key(key)
			for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
				var neighbor_key := Cells.cell_key(neighbor.x, neighbor.y)
				if not roads.has(neighbor_key) or map.distance.has(neighbor_key):
					continue
				map.distance[neighbor_key] = depth + 1
				next_frontier.append(neighbor_key)
		frontier = next_frontier
	return map


## Pas de route d'un batiment jusqu'au depot le plus proche ; `INF` si aucun.
static func logistics_distance(state: GameState, building: Building, map: Map = null) -> float:
	var built := map if map != null else build_map(state)
	var best := INF
	for neighbor in Cells.orthogonal_neighbors(building.x, building.y):
		var key := Cells.cell_key(neighbor.x, neighbor.y)
		if built.distance.has(key):
			var depth := float(built.distance[key])
			if depth < best:
				best = depth
	return best


## Pourcentage entier dans [60..100] applique au batiment.
static func logistics_efficiency_percent(
	state: GameState,
	building: Building,
	map: Map = null,
) -> int:
	var has_warehouse := false
	for other: Building in state.buildings.values():
		if other.type == "warehouse" and other.is_active():
			has_warehouse = true
			break
	if not has_warehouse:
		return 100
	var built := map if map != null else build_map(state)
	var distance := logistics_distance(state, building, built)
	var radius := free_logistics_radius(state)
	if distance <= float(radius):
		return 100
	return int(max(
		float(LOGISTICS_FLOOR_PERCENT),
		100.0 - (distance - float(radius)) * float(LOGISTICS_DECAY_PER_CELL),
	))


## Part entiere d'un rendement de base apres la penalite logistique.
static func apply_logistics(
	state: GameState,
	building: Building,
	base: int,
	map: Map = null,
) -> int:
	var percent := logistics_efficiency_percent(state, building, map)
	return floori(float(base * percent) / 100.0)
