class_name WorkerPlan
extends RefCounted
## Lectures pures des jetons de `WorkerView` (age 1, rendu seulement) :
## chantiers tenus par un manoeuvre, trajets des porteurs (chauffage, feu,
## marchandises) et signature qui declenche la reconstruction des jetons.
## Aucune ecriture dans l'etat, aucune creation de noeud.

## Chantiers tenus par un manoeuvre ce tick.
static func manned_sites(state: GameState) -> Array[Building]:
	var sites: Array[Building] = []
	var manned := Manoeuvres.manned_site_ids(state)
	for building in Manoeuvres.construction_sites(state):
		if manned.has(building.id):
			sites.append(building)
	return sites


## Un trajet par porteur : chauffage vers une maison, puis porteur du feu.
static func carrier_trips(state: GameState) -> Array[Dictionary]:
	var trips: Array[Dictionary] = []
	var home := ConstructionTravel.colony_center_cell(state)
	if home == ConstructionTravel.NO_CELL:
		home = Vector2i.ZERO
	var targets := Heating.delivery_targets(state)
	for index in Heating.carrier_count(state):
		if targets.is_empty():
			break
		var target := targets[index % targets.size()]
		trips.append({"home": home, "target": Vector2i(target.x, target.y), "role": "heating"})
	for trip in state.fire_trips.values():
		trips.append({"home": home, "target": trip.target, "role": "fire"})
	return trips


## Un trajet par colis reel en route vers le stock : un porteur ne marche que
## s'il y a quelque chose a porter. La nature suit le colis (`water`, `food`).
static func goods_trips(state: GameState) -> Array[Dictionary]:
	var trips: Array[Dictionary] = []
	var home := ConstructionTravel.colony_center_cell(state)
	if home == ConstructionTravel.NO_CELL:
		return trips
	var seen := {}
	for shipment in state.shipments:
		var key := "%s:%d,%d" % [shipment.kind, shipment.x, shipment.y]
		if seen.has(key):
			continue
		seen[key] = true
		trips.append({
			"home": home, "target": Vector2i(shipment.x, shipment.y), "kind": shipment.kind,
		})
	return trips


## Signature des jetons : deux etats qui la partagent n'ont pas besoin d'etre
## reconstruits.
static func signature(
	state: GameState,
	sites: Array[Building],
	trips: Array[Dictionary],
	goods: Array[Dictionary],
	villagers: Array[Dictionary],
) -> String:
	var parts: PackedStringArray = []
	for building in sites:
		parts.append("w:%d,%d:%s" % [
			building.x, building.y, SiteMaterials.load_kind(state, building),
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
