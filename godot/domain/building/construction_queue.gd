class_name ConstructionQueue
extends RefCounted
## File d'attente des chantiers : l'ordre dans lequel les manoeuvres les
## prennent. Un chantier prioritaire (choisi par le joueur) passe devant les
## autres ; a priorite egale, l'ordre des identifiants, comme avant ce lot.

## Vrai si le batiment est un chantier.
static func is_queued(building: Building) -> bool:
	return building.status == "underConstruction"


## Chantiers dans l'ordre de la file : prioritaires d'abord, puis identifiant.
static func ordered(state: GameState) -> Array[Building]:
	var sites: Array[Building] = []
	for building: Building in state.buildings.values():
		if is_queued(building):
			sites.append(building)
	sites.sort_custom(func(a: Building, b: Building) -> bool:
		if a.priority != b.priority:
			return a.priority
		return a.id < b.id
	)
	return sites


## Rang 1..N d'un chantier dans la file, 0 s'il n'est pas un chantier.
static func rank_of(state: GameState, building_id: String) -> int:
	var sites := ordered(state)
	for index in sites.size():
		if sites[index].id == building_id:
			return index + 1
	return 0


## Nombre de chantiers dans la file.
static func size(state: GameState) -> int:
	return ordered(state).size()
