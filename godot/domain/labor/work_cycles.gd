class_name WorkCycles
extends RefCounted
## Actions des habitants qui travaillent un gisement a l'age 1 (Godot seul).
## Chaque poste dote a un cycle lisible : partir de son poste, rejoindre la
## case de ressource, prelever jusqu'a la charge, rentrer au poste pour vider
## la charge, puis repartir. En mode economique (`work_cycles_take_stock`),
## le cycle debite le gisement et credite le stock au retour (`WorkStock`) ;
## en mode affichage (oracles TS), stocks et gisements ne bougent pas. Les
## cycles vivent dans `GameState.worker_cycles` (hors snapshots).

const PHASE_IDLE := "idle"
const PHASE_TO_WORK := "to_work"
const PHASE_HARVEST := "harvest"
const PHASE_RETURN := "return"

## Charge d'un habitant avant de rentrer au poste (mode affichage).
const CARRY_CAPACITY := WorkStock.DISPLAY_CAPACITY

## Postes de travail et nature de leur charge. Un poste d'eau (`well`,
## `waterSource`) ne vit qu'en mode economique : le porteur puise au poste et
## livre au Centre.
const JOBS: Dictionary = {
	"gatheringHut": "food",
	"huntingCamp": "food",
	"lumberCamp": "wood",
	"quarry": "stone",
	"well": "water",
	"waterSource": "water",
}


## Cycle d'un habitant pour un poste de travail.
class Cycle:
	extends RefCounted

	var building_id := ""
	var job_type := ""
	var kind := ""
	var phase := PHASE_IDLE
	var target := Vector2i(-1, -1)
	var load := 0
	var capacity := CARRY_CAPACITY
	var trips := 0
	var travel_ticks_left := 0
	var travel_total := 0
	var workplace := Vector2i(-1, -1)
	## Case de retour : le poste pour un gisement, le Centre pour l'eau.
	var home := Vector2i(-1, -1)
	## Vrai quand la charge est creditee au retour (eau livree au Centre).
	var delivery := false
	var carry_food := 0
	var carry_herbs := 0
	var unit_offset := 0


## Avance d'un tick les cycles des postes qui travaillent. Un poste qui
## s'arrete, perd sa main ou disparait perd son cycle.
static func advance(state: GameState) -> void:
	var working := {}
	for id in state.buildings:
		var building: Building = state.buildings[id]
		if not is_working(state, building):
			continue
		var key := str(id)
		working[key] = true
		var cycle: Cycle = state.worker_cycles.get(key)
		if cycle == null:
			cycle = Cycle.new()
			cycle.building_id = key
			cycle.job_type = building.type
			cycle.kind = str(JOBS[building.type])
			state.worker_cycles[key] = cycle
		cycle.workplace = Vector2i(building.x, building.y)
		_prepare_home(state, cycle)
		_step(state, building, cycle)
	for id in state.worker_cycles.keys():
		if not working.has(str(id)):
			state.worker_cycles.erase(id)


## Cycles actifs (phase differente de `idle`), tries par identifiant.
static func active_cycles(state: GameState) -> Array:
	var result: Array = []
	var ids: Array = state.worker_cycles.keys()
	ids.sort()
	for id in ids:
		var cycle: Cycle = state.worker_cycles[id]
		if cycle.phase != PHASE_IDLE:
			result.append(cycle)
	return result


## Vrai si le batiment est un poste de travail qui travaille ce tick. Un
## poste d'eau ne cree un cycle qu'en mode economique.
static func is_working(state: GameState, building: Building) -> bool:
	if not JOBS.has(building.type):
		return false
	if str(JOBS[building.type]) == "water" and not state.work_cycles_take_stock:
		return false
	if not building.is_working():
		return false
	return not Tools.is_resting_for_tools(state, building)


static func _prepare_home(state: GameState, cycle: Cycle) -> void:
	if cycle.kind == "water":
		var center := ConstructionTravel.colony_center_cell(state)
		cycle.home = center if center != ConstructionTravel.NO_CELL else cycle.workplace
		cycle.delivery = true
		return
	cycle.home = cycle.workplace
	cycle.delivery = false


## Case de gisement choisie par un poste (la plus fournie ; a egalite, la
## plus proche puis l'ordre canonique), ou `NO_CELL`. Pour un poste d'eau :
## la case du poste.
static func pick_target(state: GameState, building: Building) -> Vector2i:
	if Production.is_water_post(building.type):
		return Vector2i(building.x, building.y)
	var profile := FoodGrounds.post_profile(building.type)
	if profile != null:
		return _food_target(state, building, profile)
	if building.type == "lumberCamp":
		return _neighbor_target(state, building, state.wood_deposits)
	if building.type == "quarry":
		return _neighbor_target(state, building, state.stone_deposits)
	return ConstructionTravel.NO_CELL


static func _food_target(state: GameState, building: Building, profile: FoodGrounds.Profile) -> Vector2i:
	var best := ConstructionTravel.NO_CELL
	var best_remaining := 0
	var best_distance := 999
	for cell in FoodGrounds.post_reach_cells(building.x, building.y, profile.reach):
		var key := Cells.cell_key(cell.x, cell.y)
		var deposit: Deposit = state.food_deposits.get(key)
		if deposit == null or deposit.remaining <= 0:
			continue
		if FoodGrounds.ground_kind(deposit) != profile.kind:
			continue
		var better := deposit.remaining > best_remaining
		if deposit.remaining == best_remaining and cell.distance < best_distance:
			better = true
		if deposit.remaining == best_remaining and cell.distance == best_distance:
			better = best == ConstructionTravel.NO_CELL or Cells.compare_cell_coords(
				Vector2i(cell.x, cell.y), best
			) < 0
		if better:
			best = Vector2i(cell.x, cell.y)
			best_remaining = deposit.remaining
			best_distance = cell.distance
	return best


static func _neighbor_target(state: GameState, building: Building, deposits: Dictionary) -> Vector2i:
	var best := ConstructionTravel.NO_CELL
	var best_remaining := 0
	for neighbor in Cells.orthogonal_neighbors(building.x, building.y):
		var deposit: Deposit = deposits.get(Cells.cell_key(neighbor.x, neighbor.y))
		if deposit == null or deposit.remaining <= 0:
			continue
		var better := deposit.remaining > best_remaining
		if deposit.remaining == best_remaining:
			better = best == ConstructionTravel.NO_CELL or Cells.compare_cell_coords(neighbor, best) < 0
		if better:
			best = neighbor
			best_remaining = deposit.remaining
	return best


static func _step(state: GameState, building: Building, cycle: Cycle) -> void:
	match cycle.phase:
		PHASE_IDLE:
			_begin_next(state, building, cycle)
		PHASE_TO_WORK:
			cycle.travel_ticks_left -= 1
			if cycle.travel_ticks_left <= 0:
				cycle.travel_ticks_left = 0
				cycle.phase = PHASE_HARVEST
		PHASE_HARVEST:
			_harvest(state, building, cycle)
		PHASE_RETURN:
			cycle.travel_ticks_left -= 1
			if cycle.travel_ticks_left <= 0:
				cycle.travel_ticks_left = 0
				cycle.trips += 1
				if cycle.delivery:
					WorkStock.deliver_water(state, cycle)
				else:
					WorkStock.unload(state, cycle)
				_begin_next(state, building, cycle)


static func _begin_next(state: GameState, building: Building, cycle: Cycle) -> void:
	cycle.phase = PHASE_IDLE
	cycle.target = pick_target(state, building)
	if cycle.target == ConstructionTravel.NO_CELL:
		return
	cycle.capacity = WorkStock.capacity(state, building, cycle)
	_start_travel(cycle, PHASE_TO_WORK)


static func _harvest(state: GameState, building: Building, cycle: Cycle) -> void:
	if cycle.kind == "water":
		_harvest_water(state, building, cycle)
		return
	var deposit := _target_deposit(state, building, cycle.target)
	if deposit == null or deposit.remaining <= 0:
		if cycle.load > 0:
			_start_travel(cycle, PHASE_RETURN)
			return
		_begin_next(state, building, cycle)
		return
	if state.work_cycles_take_stock:
		WorkStock.harvest(state, building, cycle, deposit)
	else:
		cycle.load += 1
	if cycle.load >= cycle.capacity:
		_start_travel(cycle, PHASE_RETURN)


## Vrai quand un cycle de bois ou de pierre attend au gisement faute de place
## dans le stock materiaux (mode economique seulement). La nourriture repousse
## et l'eau ne s'epuise pas : jamais en attente.
static func waiting_at_deposit(state: GameState, cycle: Cycle) -> bool:
	if not state.work_cycles_take_stock or cycle.phase != PHASE_HARVEST:
		return false
	if cycle.kind != "wood" and cycle.kind != "stone":
		return false
	return WorkStock.material_room(state, cycle.kind) <= 0


## Recolte d'eau : puise une recolte dans la charge, rentre quand elle est
## pleine (le premier voyage est plus court si la reserve est vide).
static func _harvest_water(state: GameState, building: Building, cycle: Cycle) -> void:
	WorkStock.harvest_water(state, building, cycle)
	if cycle.load >= cycle.capacity:
		_start_travel(cycle, PHASE_RETURN)


static func _target_deposit(state: GameState, building: Building, cell: Vector2i) -> Deposit:
	if cell == ConstructionTravel.NO_CELL:
		return null
	var key := Cells.cell_key(cell.x, cell.y)
	var profile := FoodGrounds.post_profile(building.type)
	if profile != null:
		var food: Deposit = state.food_deposits.get(key)
		if food == null or FoodGrounds.ground_kind(food) != profile.kind:
			return null
		return food
	if building.type == "lumberCamp":
		return state.wood_deposits.get(key)
	if building.type == "quarry":
		return state.stone_deposits.get(key)
	return null


static func _start_travel(cycle: Cycle, phase: String) -> void:
	var from_cell := cycle.home if phase == PHASE_TO_WORK else cycle.target
	var to_cell := cycle.target if phase == PHASE_TO_WORK else cycle.home
	var distance := absi(to_cell.x - from_cell.x) + absi(to_cell.y - from_cell.y)
	cycle.travel_total = maxi(1, distance)
	cycle.travel_ticks_left = cycle.travel_total
	cycle.phase = phase
