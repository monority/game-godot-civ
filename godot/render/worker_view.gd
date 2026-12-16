class_name WorkerView
extends Node3D
## Ouvriers, porteurs et habitants visibles de l'age 1. Un ouvrier se tient
## sur chaque chantier tenu par un manoeuvre (`Manoeuvres.manned_site_ids`) ;
## pendant le trajet des materiaux (`Building.travel_ticks_left`), il marche
## du Centre vers le chantier. Un porteur marche entre le Centre et les
## maisons a garnir pendant l'automne (`Heating.carrier_count`). Un porteur
## d'eau ou de nourriture marche entre le Centre et chaque poste eloigne qui
## travaille (`Building.goods_delay_ticks`). Les habitants qui ne travaillent
## pas marchent entre une maison et le Centre, ou tournent autour du Centre
## quand il n'y a pas encore de maison. Le decor lit l'etat a chaque image et
## ne cree un jeton que quand la liste change.

## Vitesse de marche des porteurs, en cases par seconde (rendu seulement).
const WALK_SPEED := 1.4
## Vitesse de marche des habitants, en cases par seconde.
const VILLAGER_SPEED := 0.8
## Nombre maximal d'habitants visibles (le reste dort).
const MAX_VILLAGERS := 4

var _state: GameState
var _elapsed := 0.0
## Vitesse de l'animation : 0 = pause (jetons figes), 1 = 1x, 2 = 2x, 4 = 4x.
var time_scale := 1.0
var _signature := ""
var _sites: Array[Building] = []
var _trips: Array[Dictionary] = []
var _goods_trips: Array[Dictionary] = []
var _villagers: Array[Dictionary] = []

## Jetons crees, pour les tests.
var worker_tokens: Array[Node3D] = []
var carrier_tokens: Array[Node3D] = []
var goods_tokens: Array[Node3D] = []
var villager_tokens: Array[Node3D] = []


## Lier la vue a la partie vivante : elle se met a jour a chaque image.
func bind(state: GameState) -> void:
	_state = state
	advance(0.0)


func _process(delta: float) -> void:
	if time_scale <= 0.0:
		advance(0.0)
		return
	advance(delta * time_scale)


## Avance l'animation de `delta` secondes et place les jetons.
func advance(delta: float) -> void:
	if _state == null:
		return
	_elapsed += delta
	sync()
	_place_workers()
	_place_carriers()
	_place_villagers()


## Reconstruit les jetons si la liste lue dans l'etat a change.
func sync() -> void:
	if _state == null:
		return
	var sites := _manned_sites()
	var trips := _carrier_trips()
	var goods := _goods_carrier_trips()
	var villagers := _villager_places(sites)
	var signature := _signature_of(sites, trips, goods, villagers)
	if signature == _signature:
		return
	_signature = signature
	_sites = sites
	_trips = trips
	_goods_trips = goods
	_villagers = villagers
	_clear_tokens()
	for index in _sites.size():
		worker_tokens.append(PersonMesh.make(self, "worker"))
	for index in _trips.size():
		carrier_tokens.append(PersonMesh.make(self, "wood"))
	for index in _goods_trips.size():
		goods_tokens.append(PersonMesh.make(self, str(_goods_trips[index]["kind"])))
	for index in _villagers.size():
		villager_tokens.append(PersonMesh.make(self, "villager"))


## Chantiers tenus par un manoeuvre ce tick.
func _manned_sites() -> Array[Building]:
	var sites: Array[Building] = []
	var manned := Manoeuvres.manned_site_ids(_state)
	for building in Manoeuvres.construction_sites(_state):
		if manned.has(building.id):
			sites.append(building)
	return sites


## Un trajet par porteur : du Centre vers une maison a garnir.
func _carrier_trips() -> Array[Dictionary]:
	var trips: Array[Dictionary] = []
	var count := Heating.carrier_count(_state)
	if count <= 0:
		return trips
	var targets := Heating.delivery_targets(_state)
	if targets.is_empty():
		return trips
	var home := _colony_center_cell()
	for index in count:
		var target := targets[index % targets.size()]
		trips.append({"home": home, "target": Vector2i(target.x, target.y)})
	return trips


## Un trajet par poste eloigne qui travaille : eau du puits, nourriture de
## la cueillette ou de la chasse.
func _goods_carrier_trips() -> Array[Dictionary]:
	var trips: Array[Dictionary] = []
	var home := ConstructionTravel.colony_center_cell(_state)
	if home == ConstructionTravel.NO_CELL:
		return trips
	var workplaces: Array[Building] = []
	for building: Building in _state.buildings.values():
		if building.goods_delay_ticks <= 0 or not building.is_working():
			continue
		if building.type not in ["well", "gatheringHut", "huntingCamp"]:
			continue
		workplaces.append(building)
	workplaces.sort_custom(func(a: Building, b: Building) -> bool: return a.id < b.id)
	for building in workplaces:
		var kind := "water" if building.type == "well" else "food"
		trips.append({"home": home, "target": Vector2i(building.x, building.y), "kind": kind})
	return trips


func _colony_center_cell() -> Vector2i:
	for building: Building in _state.buildings.values():
		if building.type == "colonyCenter":
			return Vector2i(building.x, building.y)
	return Vector2i.ZERO


## Places des habitants sans poste : population moins les postes tenus
## (chantiers et postes dotes). Chacun marche entre une maison et le Centre ;
## sans maison, il tourne autour du Centre.
func _villager_places(sites: Array[Building]) -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	var center := ConstructionTravel.colony_center_cell(_state)
	if center == ConstructionTravel.NO_CELL:
		return places
	var busy := sites.size()
	var homes: Array[Vector2i] = []
	for building: Building in _state.buildings.values():
		if building.is_working():
			busy += 1
		if building.type == "residence" and building.status == "operational":
			homes.append(Vector2i(building.x, building.y))
	var count := clampi(_state.population - busy, 0, MAX_VILLAGERS)
	if count <= 0:
		return places
	homes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y != b.y:
			return a.y < b.y
		return a.x < b.x
	)
	for index in count:
		var orbit := homes.is_empty()
		var home := center if orbit else homes[index % homes.size()]
		places.append({"home": home, "target": center, "orbit": orbit})
	return places


static func _signature_of(
	sites: Array[Building],
	trips: Array[Dictionary],
	goods: Array[Dictionary],
	villagers: Array[Dictionary],
) -> String:
	var parts: PackedStringArray = []
	for building in sites:
		parts.append("w:%d,%d" % [building.x, building.y])
	for trip in trips:
		var home: Vector2i = trip["home"]
		var target: Vector2i = trip["target"]
		parts.append("c:%d,%d>%d,%d" % [home.x, home.y, target.x, target.y])
	for trip in goods:
		var target: Vector2i = trip["target"]
		parts.append("g:%s:%d,%d" % [str(trip["kind"]), target.x, target.y])
	for place in villagers:
		var home: Vector2i = place["home"]
		var target: Vector2i = place["target"]
		parts.append("v:%d,%d>%d,%d:%s" % [home.x, home.y, target.x, target.y, str(place["orbit"])])
	return "|".join(parts)


func _place_workers() -> void:
	for index in worker_tokens.size():
		var token := worker_tokens[index]
		var building := _sites[index]
		var hammer := token.get_node_or_null("Hammer") as Node3D
		if building.travel_ticks_left > 0:
			_place_walking_worker(token, building, index)
			if hammer != null:
				hammer.rotation.x = 0.0
			continue
		var angle := float(index) * 1.7 + 0.6
		token.position = Vector3(
			building.x + 0.5 + cos(angle) * 0.36, 0.0, building.y + 0.5 + sin(angle) * 0.36
		)
		token.rotation.y = -angle
		if hammer != null:
			hammer.rotation.x = sin(_elapsed * 6.0 + float(index)) * 0.9


## Ouvrier en route : part du Centre et avance selon les ticks restants.
func _place_walking_worker(token: Node3D, building: Building, index: int) -> void:
	var center := ConstructionTravel.colony_center_cell(_state)
	if center == ConstructionTravel.NO_CELL:
		token.position = Vector3(building.x + 0.5, 0.0, building.y + 0.5)
		return
	var total := maxi(1, ConstructionTravel.travel_ticks(_state, building.x, building.y))
	var progress := clampf(1.0 - float(building.travel_ticks_left) / float(total), 0.0, 1.0)
	var start := Vector3(center.x + 0.5, 0.0, center.y + 0.5)
	var finish := Vector3(building.x + 0.5, 0.0, building.y + 0.5)
	var point := start.lerp(finish, progress)
	point.y = absf(sin(_elapsed * 9.0 + float(index))) * 0.03
	token.position = point
	token.rotation.y = atan2(finish.x - start.x, finish.z - start.z)


func _place_carriers() -> void:
	_place_walkers(carrier_tokens, _trips)
	_place_walkers(goods_tokens, _goods_trips)


func _place_walkers(tokens: Array[Node3D], trips: Array[Dictionary]) -> void:
	for index in tokens.size():
		_walk_token(tokens[index], trips[index], index, WALK_SPEED)


## Habitants : marche en aller-retour entre maison et Centre, ou tour autour
## du Centre quand aucun logement n'existe encore.
func _place_villagers() -> void:
	for index in villager_tokens.size():
		var place: Dictionary = _villagers[index]
		if bool(place["orbit"]):
			_place_orbit(villager_tokens[index], place, index)
		else:
			_walk_token(villager_tokens[index], place, index, VILLAGER_SPEED)


func _walk_token(token: Node3D, trip: Dictionary, index: int, speed: float) -> void:
	var home: Vector2i = trip["home"]
	var target: Vector2i = trip["target"]
	var start := Vector3(home.x + 0.5, 0.0, home.y + 0.5)
	var finish := Vector3(target.x + 0.5, 0.0, target.y + 0.5)
	var span := start.distance_to(finish)
	if span < 0.01:
		token.position = start
		return
	var leg := span / speed
	var t := fposmod(_elapsed + float(index) * 0.7, leg * 2.0)
	var progress := t / leg if t <= leg else 2.0 - t / leg
	var side := Vector3(0.0, 0.0, 0.14 if index % 2 == 0 else -0.14)
	var point := start.lerp(finish, progress) + side
	point.y = absf(sin(_elapsed * 9.0 + float(index))) * 0.03
	token.position = point
	var heading := atan2(finish.x - start.x, finish.z - start.z)
	token.rotation.y = heading if t <= leg else heading + PI


func _place_orbit(token: Node3D, place: Dictionary, index: int) -> void:
	var home: Vector2i = place["home"]
	var center := Vector3(home.x + 0.5, 0.0, home.y + 0.5)
	var count := maxi(1, villager_tokens.size())
	var angle := _elapsed * 0.6 + float(index) * TAU / float(count) + 0.8
	var radius := 0.9 + 0.15 * float(index % 2)
	var point := center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	point.y = absf(sin(_elapsed * 9.0 + float(index))) * 0.03
	token.position = point
	token.rotation.y = atan2(-sin(angle), cos(angle))


func _clear_tokens() -> void:
	for token in worker_tokens:
		token.free()
	for token in carrier_tokens:
		token.free()
	for token in goods_tokens:
		token.free()
	for token in villager_tokens:
		token.free()
	worker_tokens.clear()
	carrier_tokens.clear()
	goods_tokens.clear()
	villager_tokens.clear()
