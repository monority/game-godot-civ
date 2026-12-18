class_name JobsAccess
extends RefCounted
## Qui peut travailler, et dans quel ordre — portage de
## `src/domain/jobs/jobs.access.ts`. Ce module repond a une seule question :
## ce poste est-il atteignable, et qui passe devant ? Il ne distribue rien
## (la dotation vit dans `jobs.gd`).


## Vrai quand un batiment est un poste actif, dote d'au moins un emploi,
## et voisin d'une case du reseau d'acces.
static func is_eligible_workplace(building: Building, road_cells: Dictionary) -> bool:
	if not building.is_active():
		return false
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	if int(definition["job_capacity"]) <= 0:
		return false
	return Network.is_adjacent_to_cells(road_cells, building.x, building.y)


## Reseau d'acces du village : les routes posees, plus la case de chaque
## Centre et les huit cases de son carre.
static func village_access_cells(state: GameState) -> Dictionary:
	var centers: Array[Vector2i] = []
	for building: Building in state.buildings.values():
		if building.type == "colonyCenter":
			centers.append(Vector2i(building.x, building.y))
	return Road.access_cells(state.roads, centers)


## Postes eligibles dans l'ordre de dotation : nourriture d'abord (ferme,
## hutte de cueillette, camp de chasseurs), puits ensuite, reste par case
## puis identifiant.
static func staffing_order(state: GameState) -> Array[Building]:
	var road_cells := village_access_cells(state)
	var ordered: Array[Building] = []
	for building: Building in state.buildings.values():
		if is_eligible_workplace(building, road_cells):
			ordered.append(building)
	ordered.sort_custom(func(a: Building, b: Building) -> bool:
		var by_priority := _staff_priority(a.type) - _staff_priority(b.type)
		if by_priority != 0:
			return by_priority < 0
		return Cells.compare_cells_with_id(
			Vector2i(a.x, a.y), a.id, Vector2i(b.x, b.y), b.id
		) < 0
	)
	return ordered


static func _staff_priority(type: String) -> int:
	if Building.is_food_post(type):
		return 0
	if Production.is_water_post(type):
		return 1
	return 2
