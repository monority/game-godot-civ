class_name SiteFinder
extends RefCounted
## Choix de la case d'un batiment par le gouverneur, age 1 : pur et
## deterministe (ordre canonique des cases, aucun tirage). Pour un poste qui
## n'est pas deja relie au reseau d'acces (`Road.access_cells`), rend la case
## de route a poser a cote (`Network.is_adjacent_to_cells`).

const NO_CELL := Vector2i(-1, -1)
## Plafond de gisement compte dans le choix (au-dela, meme preference).
const DEPOSIT_WEIGHT_CAP := 2000

## Une pose possible : case du batiment, case de route d'acces a poser
## (`NO_CELL` si l'acces existe deja ou si le batiment n'a pas de poste).
class Site:
	extends RefCounted

	var cell := NO_CELL
	var road_cell := NO_CELL


## Meilleure case valable pour le type, ou null si aucune n'existe.
static func find(state: GameState, type: String) -> Site:
	if state.world == null:
		return null
	var best: Site = null
	var best_score := 0
	for y in range(state.world.height):
		for x in range(state.world.width):
			var site := _site_at(state, type, x, y)
			if site == null:
				continue
			var score := _score(state, type, site)
			if best == null or score < best_score:
				best = site
				best_score = score
	return best


## Construit une case candidate, ou null si le type ne peut pas y aller.
static func _site_at(state: GameState, type: String, x: int, y: int) -> Site:
	if not bool(Placement.validate_placement(state, type, x, y)["ok"]):
		return null
	if _requires_ground(type) and _useful_remaining(state, type, x, y) <= 0:
		return null
	var site := Site.new()
	site.cell = Vector2i(x, y)
	if _is_workplace(type) and not _has_access(state, x, y):
		site.road_cell = _access_road_cell(state, x, y)
		if site.road_cell == NO_CELL:
			return null
	return site


## Ce que la case apporte comme gisement utile ; -1 si le type exige un
## gisement et que la case n'en atteint aucun.
static func _useful_remaining(state: GameState, type: String, x: int, y: int) -> int:
	match type:
		"gatheringHut":
			return _ground_remaining(state, "forage", x, y)
		"huntingCamp":
			return _ground_remaining(state, "game", x, y)
		"quarry":
			return _adjacent_remaining(state.stone_deposits, x, y)
		"lumberCamp":
			return _adjacent_remaining(state.wood_deposits, x, y)
	return 0


## Troupeau ou terre atteignable par un poste pose en (x, y), meme nature.
static func _ground_remaining(state: GameState, kind: String, x: int, y: int) -> int:
	var total := 0
	for cell in FoodGrounds.post_reach_cells(x, y, FoodGrounds.FOOD_HUT_REACH):
		var deposit: Deposit = state.food_deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit != null and FoodGrounds.ground_kind(deposit) == kind:
			total += deposit.remaining
	return total


## Gisement voisin orthogonal (portee 1 d'extraction) encore fourni.
static func _adjacent_remaining(deposits: Dictionary, x: int, y: int) -> int:
	var total := 0
	for cell in Cells.diamond_cells(x, y, Extraction.LUMBER_CAMP_REACH):
		var deposit: Deposit = deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit != null and deposit.remaining > 0:
			total += deposit.remaining
	return total


static func _requires_ground(type: String) -> bool:
	return (
		type == "gatheringHut"
		or type == "huntingCamp"
		or type == "quarry"
		or type == "lumberCamp"
	)


static func _is_workplace(type: String) -> bool:
	var definition: Dictionary = BuildingContent.DEFINITIONS.get(type, {})
	return int(definition.get("job_capacity", 0)) > 0


static func _has_access(state: GameState, x: int, y: int) -> bool:
	var access := JobsAccess.village_access_cells(state)
	return Network.is_adjacent_to_cells(access, x, y)


## Premiere voisine ou l'on peut poser une route d'acces, ou `NO_CELL`.
static func _access_road_cell(state: GameState, x: int, y: int) -> Vector2i:
	for neighbor in Cells.orthogonal_neighbors(x, y):
		if not _has_stock_deposit(state, neighbor.x, neighbor.y):
			var cells: Array[String] = [Cells.cell_key(neighbor.x, neighbor.y)]
			if bool(Placement.validate_roads(state, cells)["ok"]):
				return neighbor
	return NO_CELL


static func _has_stock_deposit(state: GameState, x: int, y: int) -> bool:
	return (
		Deposits.has_deposit_at(state.wood_deposits, x, y)
		or Deposits.has_deposit_at(state.stone_deposits, x, y)
		or Deposits.has_deposit_at(state.food_deposits, x, y)
	)


## Plus petit score gagnant : d'abord le gisement utile (le plus fourni),
## puis la distance au Centre, puis une route d'acces a poser en dernier.
static func _score(state: GameState, type: String, site: Site) -> int:
	var remaining := _useful_remaining(state, type, site.cell.x, site.cell.y)
	var deposit_cost := (DEPOSIT_WEIGHT_CAP - mini(remaining, DEPOSIT_WEIGHT_CAP)) * 10
	var center := ConstructionTravel.colony_center_cell(state)
	var distance := 0
	if center != NO_CELL:
		distance = absi(site.cell.x - center.x) + absi(site.cell.y - center.y)
	var road_cost := 0 if site.road_cell == NO_CELL else 100000
	return deposit_cost + distance + road_cost
