class_name Herds
extends RefCounted
## Le gibier mobile — portage de `src/domain/world/herds.ts` (Step191).
##
## Un troupeau garde sa cellule d'ORIGINE (`home`) et reste dans un rayon
## `GAME_HERD_RANGE` autour d'elle. Tous les `GAME_HERD_MOVE_EVERY` ticks, un
## tirage deterministe (graine, tick, aire d'origine) decide s'il fait un pas
## orthogonal vers une case LIBRE : jamais un obstacle, un autre gisement, une
## route ou un batiment. Le troupeau emporte son stock ; un troupeau vide ne
## bouge plus.

## Sel distinct des autres tirages (terrain, evenements).
const HERD_SEED_SALT := 0x68e2d


## Deplace les troupeaux sur leur battement ; rend le nombre de pas.
static func move_game_herds(state: GameState) -> int:
	if state.tick % GatheringContent.GAME_HERD_MOVE_EVERY != 0:
		return 0
	var keys: Array[String] = []
	for key in state.food_deposits:
		var deposit: Deposit = state.food_deposits[key]
		if deposit.kind == "game" and deposit.remaining > 0:
			keys.append(str(key))
	keys = Cells.sorted_cell_keys(keys)
	var moved := 0
	for key in keys:
		var deposit: Deposit = state.food_deposits[key]
		var home := deposit.home if deposit.home != "" else key
		var rng := Rng.new(_herd_seed(state.world.seed, home, state.tick))
		if rng.next() >= GatheringContent.GAME_HERD_MOVE_CHANCE:
			continue
		var targets := _herd_targets(state, key, home)
		if targets.is_empty():
			continue
		var target: String = targets[floori(rng.next() * float(targets.size()))]
		state.food_deposits.erase(key)
		deposit.home = home
		state.food_deposits[target] = deposit
		moved += 1
	return moved


## Zone ou un troupeau peut se trouver : losange de rayon `GAME_HERD_RANGE`
## autour de son aire, sans l'aire elle-meme. Tableau vide si la case n'est
## pas un terrain de gibier vivant (l'ancien code rend `null`).
static func herd_range_cells(state: GameState, key: String) -> Array[Vector2i]:
	var deposit: Deposit = state.food_deposits.get(key)
	if deposit == null or deposit.kind != "game" or deposit.remaining <= 0:
		return []
	var home_key := deposit.home if deposit.home != "" else key
	var home := Cells.parse_cell_key(home_key)
	return Cells.diamond_cells(home.x, home.y, GatheringContent.GAME_HERD_RANGE)


## Tirage d'un troupeau : pur de (graine, aire d'origine, tick).
static func _herd_seed(seed: String, home: String, tick: int) -> int:
	return Rng.hash_string("%s|herd|%s|%d" % [seed, home, tick]) ^ HERD_SEED_SALT


## Les cases ou le troupeau peut faire son pas : les quatre voisines
## orthogonales, dans son aire, libres, dans l'ordre fixe des voisines.
static func _herd_targets(state: GameState, from_key: String, home: String) -> Array[String]:
	var from := Cells.parse_cell_key(from_key)
	var origin := Cells.parse_cell_key(home)
	var roads := Road.all_road_cells(state.roads)
	var buildings := {}
	for building: Building in state.buildings.values():
		buildings[Cells.cell_key(building.x, building.y)] = true
	var targets: Array[String] = []
	for cell in Cells.orthogonal_neighbors(from.x, from.y):
		var distance := absi(cell.x - origin.x) + absi(cell.y - origin.y)
		if distance > GatheringContent.GAME_HERD_RANGE:
			continue
		if not state.world.in_bounds(cell.x, cell.y) or state.world.is_blocked(cell.x, cell.y):
			continue
		var key := Cells.cell_key(cell.x, cell.y)
		if state.wood_deposits.has(key) or state.stone_deposits.has(key):
			continue
		if state.food_deposits.has(key) or buildings.has(key) or roads.has(key):
			continue
		targets.append(key)
	return targets
