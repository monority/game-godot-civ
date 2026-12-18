class_name SiteFinder
extends RefCounted
## Choix de la case d'un batiment par le gouverneur, age 1 : pur et
## deterministe (ordre canonique des cases, aucun tirage). Pour un poste hors
## du reseau d'acces (`Road.access_cells`), rend le chemin de routes neuves qui
## relie le Centre a une voisine du poste (`ConstructionTravel` voit ces
## routes comme reliees). La regle TS « toutes les routes comptent » reste
## intacte.

const NO_CELL := Vector2i(-1, -1)
## Plafond de gisement compte dans le choix (au-dela, meme preference).
const DEPOSIT_WEIGHT_CAP := 2000

## Une pose possible : case du batiment, cases de route d'acces a poser dans
## l'ordre du reseau vers le batiment (vide si l'acces existe deja ou si le
## batiment n'a pas de poste).
class Site:
	extends RefCounted

	var cell := NO_CELL
	var road_cells: Array[Vector2i] = []


## Carte d'acces d'un `find` : acces existants, routes posees, composante
## reliee au Centre, batiments, et arbre des routes neuves (profondeur, parent).
class RoadMap:
	extends RefCounted

	var access := {}
	var existing := {}
	var connected := {}
	var building_cells := {}
	var depth := {}
	var parent := {}


## Meilleure case valable pour le type, ou null si aucune n'existe.
static func find(state: GameState, type: String) -> Site:
	if state.world == null:
		return null
	var plan: RoadMap = _road_map(state) if _is_workplace(type) else null
	var best: Site = null
	var best_score := 0
	for y in range(state.world.height):
		for x in range(state.world.width):
			var site := _site_at(state, type, x, y, plan)
			if site == null:
				continue
			var score := _score(state, type, site)
			if best == null or score < best_score:
				best = site
				best_score = score
	return best


## Construit une case candidate, ou null si le type ne peut pas y aller.
static func _site_at(state: GameState, type: String, x: int, y: int, plan: RoadMap) -> Site:
	if not bool(Placement.validate_placement(state, type, x, y)["ok"]):
		return null
	if _requires_ground(type) and _useful_remaining(state, type, x, y) <= 0:
		return null
	var site := Site.new()
	site.cell = Vector2i(x, y)
	if _is_workplace(type) and not Network.is_adjacent_to_cells(plan.access, x, y):
		site.road_cells = _road_path(state, plan, x, y)
		if site.road_cells.is_empty():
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
	var definition: Dictionary = BuildingCatalog.definition(type)
	return int(definition.get("job_capacity", 0)) > 0


## Construit la carte d'acces une fois par `find` : routes existantes reliees
## au Centre, puis BFS des routes neuves possibles depuis le reseau.
static func _road_map(state: GameState) -> RoadMap:
	var plan := RoadMap.new()
	plan.access = JobsAccess.village_access_cells(state)
	plan.existing = Road.all_road_cells(state.roads)
	for building: Building in state.buildings.values():
		plan.building_cells[Cells.cell_key(building.x, building.y)] = true
	var center := ConstructionTravel.colony_center_cell(state)
	var queue: Array[Vector2i] = []
	if center == NO_CELL:
		_seed_all_existing(plan, queue)
	else:
		_seed_connected_roads(plan, center, queue)
		_seed_center_neighbors(state, plan, center, queue)
	_expand_road_map(state, plan, queue)
	return plan


static func _seed_all_existing(plan: RoadMap, queue: Array[Vector2i]) -> void:
	var keys: Array[String] = []
	for key in plan.existing.keys():
		keys.append(str(key))
	for key in Cells.sorted_cell_keys(keys):
		plan.connected[key] = true
		plan.depth[key] = 0
		queue.append(Cells.parse_cell_key(key))


## Les neuf cases du carre d'acces du Centre, dans l'ordre canonique.
static func _center_square(center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			cells.append(Vector2i(center.x + dx, center.y + dy))
	return cells


## Routes existantes reliees au Centre : memes graines que le trajet des
## materiaux (routes voisines orthogonales du carre du Centre).
static func _seed_connected_roads(plan: RoadMap, center: Vector2i, queue: Array[Vector2i]) -> void:
	for square_cell in _center_square(center):
		for neighbor in Cells.orthogonal_neighbors(square_cell.x, square_cell.y):
			var key := Cells.cell_key(neighbor.x, neighbor.y)
			if plan.existing.has(key) and not plan.connected.has(key):
				plan.connected[key] = true
				plan.depth[key] = 0
				queue.append(neighbor)
	var index := 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
			var key := Cells.cell_key(neighbor.x, neighbor.y)
			if plan.existing.has(key) and not plan.connected.has(key):
				plan.connected[key] = true
				plan.depth[key] = 0
				queue.append(neighbor)


## Premieres routes possibles : les cases libres voisines du carre du Centre.
static func _seed_center_neighbors(
	state: GameState, plan: RoadMap, center: Vector2i, queue: Array[Vector2i]
) -> void:
	for square_cell in _center_square(center):
		for neighbor in Cells.orthogonal_neighbors(square_cell.x, square_cell.y):
			if not _open_road_cell(state, plan, neighbor.x, neighbor.y):
				continue
			var key := Cells.cell_key(neighbor.x, neighbor.y)
			plan.depth[key] = 1
			plan.parent[key] = ""
			queue.append(neighbor)


static func _expand_road_map(state: GameState, plan: RoadMap, queue: Array[Vector2i]) -> void:
	var index := 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		var key := Cells.cell_key(cell.x, cell.y)
		var next_depth := int(plan.depth.get(key, 0)) + 1
		for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
			if not _open_road_cell(state, plan, neighbor.x, neighbor.y):
				continue
			var nkey := Cells.cell_key(neighbor.x, neighbor.y)
			plan.depth[nkey] = next_depth
			plan.parent[nkey] = key
			queue.append(neighbor)


## Vrai pour une case libre ou poser une route neuve.
static func _open_road_cell(state: GameState, plan: RoadMap, x: int, y: int) -> bool:
	if state.world == null or not state.world.in_bounds(x, y):
		return false
	if state.world.is_blocked(x, y):
		return false
	var key := Cells.cell_key(x, y)
	if plan.existing.has(key) or plan.building_cells.has(key) or plan.depth.has(key):
		return false
	return not _has_stock_deposit(state, x, y)


## Chemin de routes neuves de la voisine du poste vers le reseau, ou vide.
static func _road_path(state: GameState, plan: RoadMap, x: int, y: int) -> Array[Vector2i]:
	var candidates: Array[String] = []
	var best_depth := 0
	for neighbor in Cells.orthogonal_neighbors(x, y):
		var key := Cells.cell_key(neighbor.x, neighbor.y)
		if not plan.depth.has(key) or plan.connected.has(key):
			continue
		var depth := int(plan.depth[key])
		if candidates.is_empty() or depth < best_depth:
			candidates = [key]
			best_depth = depth
		elif depth == best_depth:
			candidates.append(key)
	for key in candidates:
		var path := _trace_path(plan, key, Vector2i(x, y))
		if not path.is_empty() and _valid_road_path(state, path):
			return path
	return []


## Remonte les parents jusqu'au reseau ; refuse un chemin qui traverse le
## batiment vise (la route serait posee sur sa case).
static func _trace_path(plan: RoadMap, start_key: String, avoid: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var current := start_key
	while current != "":
		var cell := Cells.parse_cell_key(current)
		if cell == avoid:
			return []
		path.append(cell)
		var previous := str(plan.parent.get(current, ""))
		if previous == "" or plan.connected.has(previous):
			break
		current = previous
	path.reverse()
	return path


static func _valid_road_path(state: GameState, path: Array[Vector2i]) -> bool:
	var keys: Array[String] = []
	for cell in path:
		keys.append(Cells.cell_key(cell.x, cell.y))
	return bool(Placement.validate_roads(state, keys)["ok"])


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
	var road_cost := 0 if site.road_cells.is_empty() else 100000
	return deposit_cost + distance + road_cost
