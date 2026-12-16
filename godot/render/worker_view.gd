class_name WorkerView
extends Node3D
## Ouvriers et porteurs visibles de l'age 1. Un ouvrier se tient sur chaque
## chantier tenu par un manoeuvre (`Manoeuvres.manned_site_ids`) ; pendant le
## trajet des materiaux (`Building.travel_ticks_left`), il marche du Centre
## vers le chantier. Un porteur marche entre le Centre et les maisons a garnir
## pendant l'automne (`Heating.carrier_count`). Le decor lit l'etat a chaque
## image et ne cree un jeton que quand la liste change.

const BODY_COLOR := Color(0.3, 0.72, 0.82)
const SKIN_COLOR := Color(0.87, 0.69, 0.52)
const HELMET_COLOR := Color(0.98, 0.82, 0.22)
const PACK_COLOR := Color(0.52, 0.36, 0.2)
const HAMMER_COLOR := Color(0.62, 0.63, 0.66)
## Vitesse de marche des porteurs, en cases par seconde (rendu seulement).
const WALK_SPEED := 1.4

var _state: GameState
var _elapsed := 0.0
var _signature := ""
var _sites: Array[Building] = []
var _trips: Array[Dictionary] = []

## Jetons crees, pour les tests.
var worker_tokens: Array[Node3D] = []
var carrier_tokens: Array[Node3D] = []


## Lier la vue a la partie vivante : elle se met a jour a chaque image.
func bind(state: GameState) -> void:
	_state = state
	advance(0.0)


func _process(delta: float) -> void:
	advance(delta)


## Avance l'animation de `delta` secondes et place les jetons.
func advance(delta: float) -> void:
	if _state == null:
		return
	_elapsed += delta
	sync()
	_place_workers()
	_place_carriers()


## Reconstruit les jetons si la liste lue dans l'etat a change.
func sync() -> void:
	if _state == null:
		return
	var sites := _manned_sites()
	var trips := _carrier_trips()
	var signature := _signature_of(sites, trips)
	if signature == _signature:
		return
	_signature = signature
	_sites = sites
	_trips = trips
	_clear_tokens()
	for index in _sites.size():
		worker_tokens.append(_make_person(false))
	for index in _trips.size():
		carrier_tokens.append(_make_person(true))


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


func _colony_center_cell() -> Vector2i:
	for building: Building in _state.buildings.values():
		if building.type == "colonyCenter":
			return Vector2i(building.x, building.y)
	return Vector2i.ZERO


static func _signature_of(sites: Array[Building], trips: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for building in sites:
		parts.append("w:%d,%d" % [building.x, building.y])
	for trip in trips:
		var home: Vector2i = trip["home"]
		var target: Vector2i = trip["target"]
		parts.append("c:%d,%d>%d,%d" % [home.x, home.y, target.x, target.y])
	return "|".join(parts)


func _make_person(carrier: bool) -> Node3D:
	var token := Node3D.new()
	token.name = "Carrier" if carrier else "Worker"
	add_child(token)
	Primitive.add_group(
		token, "Body", Primitive.cylinder(0.14, 0.12, 0.36, 6), BODY_COLOR,
		[Primitive.placed(0.0, 0.18, 0.0)],
	)
	Primitive.add_group(
		token, "Head", Primitive.sphere(0.1, 6), SKIN_COLOR,
		[Primitive.placed(0.0, 0.46, 0.0)],
	)
	if carrier:
		Primitive.add_group(
			token, "Pack", Primitive.box(Vector3(0.2, 0.22, 0.14)), PACK_COLOR,
			[Primitive.placed(0.0, 0.3, -0.16)],
		)
	else:
		Primitive.add_group(
			token, "Helmet", Primitive.cone(0.14, 0.13, 6), HELMET_COLOR,
			[Primitive.placed(0.0, 0.58, 0.0)],
		)
		var hammer := Primitive.multi(
			Primitive.box(Vector3(0.06, 0.22, 0.06)),
			HAMMER_COLOR,
			[Primitive.placed(0.2, 0.36, 0.0)],
		)
		hammer.name = "Hammer"
		token.add_child(hammer)
	return token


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
	for index in carrier_tokens.size():
		var token := carrier_tokens[index]
		var trip: Dictionary = _trips[index]
		var home: Vector2i = trip["home"]
		var target: Vector2i = trip["target"]
		var start := Vector3(home.x + 0.5, 0.0, home.y + 0.5)
		var finish := Vector3(target.x + 0.5, 0.0, target.y + 0.5)
		var span := start.distance_to(finish)
		if span < 0.01:
			token.position = start
			continue
		var leg := span / WALK_SPEED
		var t := fposmod(_elapsed + float(index) * 0.7, leg * 2.0)
		var progress := t / leg if t <= leg else 2.0 - t / leg
		var side := Vector3(0.0, 0.0, 0.14 if index % 2 == 0 else -0.14)
		var point := start.lerp(finish, progress) + side
		point.y = absf(sin(_elapsed * 9.0 + float(index))) * 0.03
		token.position = point
		var heading := atan2(finish.x - start.x, finish.z - start.z)
		token.rotation.y = heading if t <= leg else heading + PI


func _clear_tokens() -> void:
	for token in worker_tokens:
		token.free()
	for token in carrier_tokens:
		token.free()
	worker_tokens.clear()
	carrier_tokens.clear()
