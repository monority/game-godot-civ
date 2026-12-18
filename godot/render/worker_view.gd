class_name WorkerView
extends Node3D
## Ouvriers, porteurs et habitants visibles de l'age 1. Un ouvrier se tient
## sur chaque chantier tenu par un manoeuvre (`Manoeuvres.manned_site_ids`) ;
## pendant le trajet des materiaux (`Building.travel_ticks_left`), il marche
## du Centre vers le chantier, charge d'un sac (`SiteMaterials.load_kind`). Un porteur marche entre le Centre et les
## maisons a garnir pendant l'automne (`Heating.carrier_count`) ; le porteur
## du feu marche entre le Centre et le feu (`FireSupply.Trip`). Un porteur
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
const MAX_VILLAGERS := VillagerPlan.MAX_VILLAGERS

var _state: GameState
var _elapsed := 0.0
## Vitesse de l'animation : 0 = pause (jetons figes), 1 = 1x, 2 = 2x, 4 = 4x.
var time_scale := 1.0
var _signature := ""
var _sites: Array[Building] = []
var _trips: Array[Dictionary] = []
var _goods_trips: Array[Dictionary] = []
var _villagers: Array[Dictionary] = []
## Cycles de travail des postes de gisement (enfants de cette vue).
var work_cycles: WorkCycleView

## Jetons crees, pour les tests.
var worker_tokens: Array[Node3D] = []
var carrier_tokens: Array[Node3D] = []
var goods_tokens: Array[Node3D] = []
var villager_tokens: Array[Node3D] = []


## Lier la vue a la partie vivante : elle se met a jour a chaque image.
func bind(state: GameState) -> void:
	_state = state
	if work_cycles == null:
		work_cycles = WorkCycleView.new()
		work_cycles.name = "WorkCycles"
		add_child(work_cycles)
	work_cycles.bind(state)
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
	if work_cycles != null:
		work_cycles.advance(delta)


## Reconstruit les jetons si la liste lue dans l'etat a change.
func sync() -> void:
	if _state == null:
		return
	var sites := _manned_sites()
	var trips := _carrier_trips()
	var goods := _goods_carrier_trips()
	var villagers := VillagerPlan.places(_state, sites)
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
		var load := SiteMaterials.load_kind(_state, _sites[index])
		var kind := "worker" if load == "" else "worker:" + load
		_token(worker_tokens, kind, TokenTargets.manoeuvre(_sites[index].id))
	for index in _trips.size():
		var trip: Dictionary = _trips[index]
		var target: Vector2i = trip["target"]
		var fire := str(trip["role"]) == "fire"
		var pick := TokenTargets.fire_carrier(target, index) if fire else TokenTargets.heating(target, index)
		_token(carrier_tokens, "wood", pick)
	for index in _goods_trips.size():
		var trip: Dictionary = _goods_trips[index]
		var goods_target: Vector2i = trip["target"]
		_token(goods_tokens, str(trip["kind"]), TokenTargets.goods(str(trip["kind"]), goods_target, index))
	for index in _villagers.size():
		_token(villager_tokens, "villager", TokenTargets.idle(_villagers[index], index))


## Cree un jeton et lui pose sa cible de selection (lue par `TokenPicker`).
func _token(tokens: Array[Node3D], kind: String, target: Dictionary) -> void:
	var token := PersonMesh.make(self, kind)
	token.set_meta("target", target)
	tokens.append(token)


## Chantiers tenus par un manoeuvre ce tick.
func _manned_sites() -> Array[Building]:
	var sites: Array[Building] = []
	var manned := Manoeuvres.manned_site_ids(_state)
	for building in Manoeuvres.construction_sites(_state):
		if manned.has(building.id):
			sites.append(building)
	return sites


## Un trajet par porteur : chauffage vers une maison, puis porteur du feu.
func _carrier_trips() -> Array[Dictionary]:
	var trips: Array[Dictionary] = []
	var home := _colony_center_cell()
	var targets := Heating.delivery_targets(_state)
	for index in Heating.carrier_count(_state):
		if targets.is_empty():
			break
		var target := targets[index % targets.size()]
		trips.append({"home": home, "target": Vector2i(target.x, target.y), "role": "heating"})
	for trip in _state.fire_trips.values():
		trips.append({"home": home, "target": trip.target, "role": "fire"})
	return trips


## Un trajet par colis reel en route vers le stock : un porteur ne marche que
## s'il y a quelque chose a porter. La nature suit le colis (`water`, `food`).
func _goods_carrier_trips() -> Array[Dictionary]:
	var trips: Array[Dictionary] = []
	var home := ConstructionTravel.colony_center_cell(_state)
	if home == ConstructionTravel.NO_CELL:
		return trips
	var seen := {}
	for shipment in _state.shipments:
		var key := "%s:%d,%d" % [shipment.kind, shipment.x, shipment.y]
		if seen.has(key):
			continue
		seen[key] = true
		trips.append({
			"home": home, "target": Vector2i(shipment.x, shipment.y), "kind": shipment.kind,
		})
	return trips


func _colony_center_cell() -> Vector2i:
	for building: Building in _state.buildings.values():
		if building.type == "colonyCenter":
			return Vector2i(building.x, building.y)
	return Vector2i.ZERO


func _signature_of(
	sites: Array[Building],
	trips: Array[Dictionary],
	goods: Array[Dictionary],
	villagers: Array[Dictionary],
) -> String:
	var parts: PackedStringArray = []
	for building in sites:
		parts.append("w:%d,%d:%s" % [
			building.x, building.y, SiteMaterials.load_kind(_state, building),
		])
	for trip in trips:
		var home: Vector2i = trip["home"]
		var target: Vector2i = trip["target"]
		parts.append("c:%s:%d,%d>%d,%d" % [str(trip["role"]), home.x, home.y, target.x, target.y])
	for trip in goods:
		var target: Vector2i = trip["target"]
		parts.append("g:%s:%d,%d" % [str(trip["kind"]), target.x, target.y])
	for place in villagers:
		var home: Vector2i = place["home"]
		var target: Vector2i = place["target"]
		var path := ""
		var cells: Array = place.get("path", [])
		for cell in cells:
			var point: Vector2i = cell
			path += Cells.cell_key(point.x, point.y) + ";"
		parts.append("v:%d,%d>%d,%d:%s:%s:%s" % [
			home.x, home.y, target.x, target.y, str(place["orbit"]),
			str(place.get("gather", false)), path,
		])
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
		if bool(place.get("gather", false)):
			_place_gather(villager_tokens[index], place, index)
		elif bool(place["orbit"]):
			_place_orbit(villager_tokens[index], place, index)
		else:
			_walk_token(villager_tokens[index], place, index, VILLAGER_SPEED)


## Rassemble au feu : chacun a son angle autour du foyer, face aux flammes,
## avec un petit balancement au lieu d'un aller-retour.
func _place_gather(token: Node3D, place: Dictionary, index: int) -> void:
	var fire: Vector2i = place["home"]
	var count := maxi(1, villager_tokens.size())
	var angle := float(index) * TAU / float(count) + 0.7
	var radius := 0.72
	var point := Vector3(fire.x + 0.5 + cos(angle) * radius, 0.0, fire.y + 0.5 + sin(angle) * radius)
	point.y = absf(sin(_elapsed * 3.0 + float(index))) * 0.02
	token.position = point
	token.rotation.y = atan2(fire.x + 0.5 - point.x, fire.y + 0.5 - point.z)


func _walk_token(token: Node3D, trip: Dictionary, index: int, speed: float) -> void:
	var pose := WalkRoute.pose(trip, index, _elapsed, speed)
	token.position = pose["position"]
	token.rotation.y = float(pose["heading"])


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
