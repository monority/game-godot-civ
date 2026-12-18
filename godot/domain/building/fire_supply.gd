class_name FireSupply
extends RefCounted
## Porte-bois des feux de camp, age 1 (mecanique Godot, aucune regle TS) : un
## habitant libre au plus fait l'aller-retour Centre <-> feu avec une brassee
## de `Campfire.WOOD_PER_TRIP` buches, prise au stock du Centre au depart et
## versee dans la reserve du feu a l'arrivee (plafonnee a
## `Campfire.RESERVE_CAPACITY`). Un feu qui disparait en route rend sa charge
## au stock. Pas de route : Manhattan, une case par tick.

## Un seul porteur de bois pour tous les feux.
const MAX_CARRIERS := 1
## Phases d'un trajet : aller charge vers le feu, retour a vide.
const PHASE_TO_FIRE := "to_fire"
const PHASE_TO_CENTER := "to_center"


## Un trajet de porteur : du Centre vers le feu (`to_fire`, charge) ou retour
## a vide (`to_center`).
class Trip:
	extends RefCounted

	var fire_id := ""
	## `PHASE_TO_FIRE` ou `PHASE_TO_CENTER`.
	var phase := "to_fire"
	var ticks_left := 0
	var load := 0
	var target := Vector2i(-1, -1)


## Feux operationnels dont la reserve n'est pas pleine, le plus vide d'abord
## (a egalite, identifiant).
static func carrier_targets(state: GameState) -> Array[Building]:
	var targets: Array[Building] = []
	for building: Building in state.buildings.values():
		if building.type != "campfire" or not building.is_active():
			continue
		if building.wood < Campfire.RESERVE_CAPACITY:
			targets.append(building)
	targets.sort_custom(func(a: Building, b: Building) -> bool:
		if a.wood != b.wood:
			return a.wood < b.wood
		return a.id < b.id
	)
	return targets


## Un trajet en cours, ou un porteur libre qui peut en commencer un.
static func carrier_count(state: GameState) -> int:
	if not state.fire_trips.is_empty():
		return mini(state.fire_trips.size(), MAX_CARRIERS)
	return 1 if _can_start(state) else 0


## Mains libres pour le porteur : les mains que les postes laissent, moins
## les porteurs de chauffage.
static func _free_hands(state: GameState) -> int:
	return maxi(0, Heating.free_hands(state) - Heating.carrier_count(state))


static func _can_start(state: GameState) -> bool:
	if state.resources.wood < 1:
		return false
	if ConstructionTravel.colony_center_cell(state) == ConstructionTravel.NO_CELL:
		return false
	if carrier_targets(state).is_empty() or _free_hands(state) <= 0:
		return false
	return true


## Avance les trajets d'un tick : retour au stock si le feu a disparu,
## arrivee et depot, retour a vide, puis depart d'un nouveau trajet.
static func advance(state: GameState) -> void:
	for fire_id in state.fire_trips.keys():
		_advance_trip(state, str(fire_id))
	if state.fire_trips.size() >= MAX_CARRIERS or not _can_start(state):
		return
	_start_trip(state, carrier_targets(state)[0])


static func _advance_trip(state: GameState, key: String) -> void:
	var trip: Trip = state.fire_trips[key]
	var fire: Building = state.buildings.get(trip.fire_id)
	if fire == null or fire.type != "campfire" or not fire.is_active():
		_return_load(state, trip)
		state.fire_trips.erase(key)
		return
	if trip.ticks_left > 0:
		trip.ticks_left -= 1
	if trip.ticks_left > 0:
		return
	if trip.phase == PHASE_TO_FIRE:
		_deposit(fire, trip)
		_return_load(state, trip)
		trip.phase = PHASE_TO_CENTER
		trip.ticks_left = _distance(state, trip.target)
		if trip.ticks_left <= 0:
			state.fire_trips.erase(key)
		return
	state.fire_trips.erase(key)


static func _start_trip(state: GameState, fire: Building) -> void:
	var room := Campfire.RESERVE_CAPACITY - fire.wood
	var load := mini(Campfire.WOOD_PER_TRIP, mini(state.resources.wood, room))
	if load <= 0:
		return
	var trip := Trip.new()
	trip.fire_id = fire.id
	trip.phase = PHASE_TO_FIRE
	trip.load = load
	trip.target = Vector2i(fire.x, fire.y)
	trip.ticks_left = _distance(state, trip.target)
	state.resources.wood -= load
	state.fire_trips[fire.id] = trip


## Verse la charge dans la reserve, plafonnee ; le reste revient au stock.
static func _deposit(fire: Building, trip: Trip) -> void:
	var room := maxi(0, Campfire.RESERVE_CAPACITY - fire.wood)
	var given := mini(trip.load, room)
	fire.wood += given
	trip.load -= given


static func _return_load(state: GameState, trip: Trip) -> void:
	if trip.load > 0:
		state.resources.add_wood(trip.load)
		trip.load = 0


static func _distance(state: GameState, target: Vector2i) -> int:
	var center := ConstructionTravel.colony_center_cell(state)
	if center == ConstructionTravel.NO_CELL:
		return 1
	return maxi(1, absi(target.x - center.x) + absi(target.y - center.y))
