class_name VillagerPlan
extends RefCounted
## Qui bouge parmi les habitants, et ou (rendu seul, aucune regle de jeu).
## Un habitant sans poste s'assoit autour d'un feu de camp allume s'il y en
## a un ; sinon il marche entre une maison et le Centre par des cases libres
## (`WalkRoute`), ou tourne autour du Centre quand aucun logement n'existe
## encore. Les porteurs de chauffage et le porteur du feu ne sont pas comptes
## comme flaneurs.

## Nombre maximal d'habitants visibles (le reste dort).
const MAX_VILLAGERS := 4


## Places des habitants sans poste : population moins les postes tenus
## (chantiers et postes dotes). `gather` = rassemble au feu de camp.
static func places(state: GameState, sites: Array[Building]) -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	var center := ConstructionTravel.colony_center_cell(state)
	if center == ConstructionTravel.NO_CELL:
		return places
	var busy := sites.size()
	var homes: Array[Vector2i] = []
	for building: Building in state.buildings.values():
		if building.is_working():
			busy += 1
		if building.type == "residence" and building.status == "operational":
			homes.append(Vector2i(building.x, building.y))
	busy += Heating.carrier_count(state) + FireSupply.carrier_count(state)
	var count := clampi(state.population - busy, 0, MAX_VILLAGERS)
	if count <= 0:
		return places
	homes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y != b.y:
			return a.y < b.y
		return a.x < b.x
	)
	var fire := campfire_cell(state)
	for index in count:
		if fire != ConstructionTravel.NO_CELL:
			places.append({"home": fire, "target": fire, "orbit": false, "gather": true})
			continue
		if homes.is_empty():
			places.append({"home": center, "target": center, "orbit": true})
			continue
		var home := homes[index % homes.size()]
		places.append({
			"home": home, "target": center, "orbit": false,
			"path": WalkRoute.between(state, home, center),
		})
	return places


## Case du premier feu de camp allume (ordre canonique), ou `NO_CELL`.
static func campfire_cell(state: GameState) -> Vector2i:
	var best := ConstructionTravel.NO_CELL
	for building: Building in state.buildings.values():
		if not Campfire.is_lit(state, building):
			continue
		var cell := Vector2i(building.x, building.y)
		if best == ConstructionTravel.NO_CELL or Cells.compare_cell_coords(cell, best) < 0:
			best = cell
	return best
