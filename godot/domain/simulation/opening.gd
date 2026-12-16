class_name Opening
extends RefCounted
## Ouverture de la partie, age 1 — portage de la partie age 1 de
## `src/domain/simulation/opening.ts` et de `bootstrap.ts` : kit de depart,
## pose du Centre de colonie et de son depot de depart.
## Les terrains de cueillette sont deja sur la carte (decision 2026-12-08).


## Donne le kit de depart du village : population et stocks de `START_KIT`.
static func grant_start_kit(state: GameState) -> void:
	var kit: Dictionary = OpeningContent.START_KIT
	state.population = int(kit["population"])
	state.resources.food = int(kit["food"])
	state.resources.water = int(kit["water"])
	state.resources.wood = int(kit["wood"])
	state.resources.planks = int(kit["planks"])


## Pose le Centre de colonie, operationnel et sans chantier, puis son depot
## de depart sur la premiere voisine orthogonale libre.
static func place_colony_center(state: GameState, x: int, y: int) -> void:
	if state.world == null:
		push_error("pose du Centre impossible : monde absent")
		return
	var anchor := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", x, y)
	if anchor == null:
		return
	anchor.status = "operational"
	anchor.construction_ticks_left = 0
	state.buildings[Building.COLONY_CENTER_ID] = anchor
	_place_starting_depot(state, x, y)


## Le depot du kit prend la premiere voisine libre : dans les bornes, non
## bloquee, sans gisement (meme epuise) et sans batiment.
static func _place_starting_depot(state: GameState, x: int, y: int) -> void:
	for cell in Cells.orthogonal_neighbors(x, y):
		if not state.world.in_bounds(cell.x, cell.y):
			continue
		if state.world.is_blocked(cell.x, cell.y):
			continue
		var key := Cells.cell_key(cell.x, cell.y)
		if state.wood_deposits.has(key) or state.stone_deposits.has(key) or state.food_deposits.has(key):
			continue
		if _has_building_at(state, cell.x, cell.y):
			continue
		var depot := Building.create_building(Building.STARTING_DEPOT_ID, "depot", cell.x, cell.y)
		if depot == null:
			return
		depot.status = "operational"
		depot.construction_ticks_left = 0
		state.buildings[Building.STARTING_DEPOT_ID] = depot
		return


static func _has_building_at(state: GameState, x: int, y: int) -> bool:
	for building: Building in state.buildings.values():
		if building.x == x and building.y == y:
			return true
	return false
