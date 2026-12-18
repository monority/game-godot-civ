class_name GameAudit
extends RefCounted
## Audit de la partie, age 1 : le gouverneur refuse de jouer un etat
## incoherent. `check` rend la liste des violations (vide = partie saine).
## Lecture seule, aucune exception, ordre des violations deterministe.

const RESOURCE_FIELDS: Array[String] = [
	"food", "water", "money", "wood", "stone", "planks", "tools",
]
const STATUSES: Array[String] = ["underConstruction", "operational"]


## Liste des violations d'etat ; vide quand la partie est saine.
static func check(state: GameState) -> Array[String]:
	var problems: Array[String] = []
	if state == null:
		problems.append("etat absent")
		return problems
	if state.world == null:
		problems.append("monde absent")
	else:
		_check_buildings(state, problems)
		_check_roads(state, problems)
	_check_stocks(state, problems)
	_check_colony(state, problems)
	_check_deposits(state, problems)
	_check_shipments(state, problems)
	_check_fire_trips(state, problems)
	return problems


static func _check_stocks(state: GameState, problems: Array[String]) -> void:
	for field in RESOURCE_FIELDS:
		var value := int(state.resources.get(field))
		if value < 0:
			problems.append("stock negatif : %s=%d" % [field, value])
	if state.herbs < 0:
		problems.append("herbes negatives : %d" % state.herbs)
	_check_stock_caps(state, problems)


static func _check_stock_caps(state: GameState, problems: Array[String]) -> void:
	var food_cap := Storage.food_capacity(state.rules, state.buildings)
	if state.resources.food > food_cap:
		problems.append(
			"stock trop haut : food=%d (plafond %d)" % [state.resources.food, food_cap]
		)
	var water_cap := Storage.water_capacity(state.rules, state.buildings)
	if state.resources.water > water_cap:
		problems.append(
			"stock trop haut : water=%d (plafond %d)" % [state.resources.water, water_cap]
		)
	var material_cap := Storage.material_capacity(state.rules, state.buildings)
	for field in ["wood", "stone", "planks"]:
		var value := int(state.resources.get(field))
		if value > material_cap:
			problems.append(
				"stock trop haut : %s=%d (plafond %d)" % [field, value, material_cap]
			)


static func _check_shipments(state: GameState, problems: Array[String]) -> void:
	for index in state.shipments.size():
		var shipment: GoodsShipment = state.shipments[index]
		var label := "colis %d" % index
		if shipment.kind != "water" and shipment.kind != "food":
			problems.append("%s : nature inconnue (%s)" % [label, shipment.kind])
		if shipment.amount <= 0:
			problems.append("%s : quantite non positive (%d)" % [label, shipment.amount])
		if shipment.ticks_left <= 0:
			problems.append("%s : trajet non positif (%d)" % [label, shipment.ticks_left])
		if state.world != null and not state.world.in_bounds(shipment.x, shipment.y):
			problems.append("%s : hors carte (%d,%d)" % [label, shipment.x, shipment.y])


static func _check_fire_trips(state: GameState, problems: Array[String]) -> void:
	for key in state.fire_trips:
		var trip: FireSupply.Trip = state.fire_trips[key]
		var label := "trajet de feu %s" % str(key)
		var fire: Building = state.buildings.get(trip.fire_id)
		if fire == null or fire.type != "campfire":
			problems.append("%s : feu inexistant" % label)
		if trip.load < 0 or trip.load > Campfire.WOOD_PER_TRIP:
			problems.append("%s : charge hors bornes (%d)" % [label, trip.load])
		if trip.ticks_left <= 0:
			problems.append("%s : trajet non positif (%d)" % [label, trip.ticks_left])


static func _check_colony(state: GameState, problems: Array[String]) -> void:
	if state.tick < 0:
		problems.append("tick negatif : %d" % state.tick)
	if state.population < 0:
		problems.append("population negative : %d" % state.population)
	if state.satisfaction < 0 or state.satisfaction > 100:
		problems.append("satisfaction hors bornes : %d" % state.satisfaction)
	if state.pollution < 0 or state.pollution > 100:
		problems.append("pollution hors bornes : %d" % state.pollution)


static func _check_deposits(state: GameState, problems: Array[String]) -> void:
	for pair in [["bois", state.wood_deposits], ["pierre", state.stone_deposits], ["nourriture", state.food_deposits]]:
		var label: String = pair[0]
		var deposits: Dictionary = pair[1]
		for key in deposits:
			var deposit: Deposit = deposits[key]
			if deposit.remaining < 0 or deposit.remaining > deposit.capacity:
				problems.append("gisement %s incoherent : %s" % [label, str(key)])


static func _check_buildings(state: GameState, problems: Array[String]) -> void:
	var taken := {}
	var road_cells := Road.all_road_cells(state.roads)
	for id in state.buildings:
		var building: Building = state.buildings[id]
		if not BuildingCatalog.has_type(building.type):
			problems.append("type inconnu : %s" % str(id))
			continue
		var key := Cells.cell_key(building.x, building.y)
		if not state.world.in_bounds(building.x, building.y):
			problems.append("batiment hors carte : %s" % str(id))
		if state.world.is_blocked(building.x, building.y):
			problems.append("batiment sur case bloquee : %s" % str(id))
		if taken.has(key):
			problems.append("deux batiments sur %s" % key)
		taken[key] = true
		if road_cells.has(key):
			problems.append("batiment sur une route : %s" % str(id))
		if not STATUSES.has(building.status):
			problems.append("statut inconnu : %s=%s" % [str(id), building.status])
		if building.construction_ticks_left < 0:
			problems.append("chantier negatif : %s" % str(id))
		if building.type == "campfire" and (
			building.wood < 0 or building.wood > Campfire.RESERVE_CAPACITY
		):
			problems.append("reserve de feu hors bornes : %s=%d" % [str(id), building.wood])
		if _has_stock_deposit(state, building.x, building.y):
			problems.append("batiment sur un gisement : %s" % str(id))
		var capacity := int(BuildingCatalog.definition(building.type)["job_capacity"])
		if building.staffed and capacity <= 0:
			problems.append("poste sans emploi dote : %s" % str(id))


static func _check_roads(state: GameState, problems: Array[String]) -> void:
	var seen := {}
	var taken := {}
	for id in state.buildings:
		var building: Building = state.buildings[id]
		taken[Cells.cell_key(building.x, building.y)] = true
	for road: Road in state.roads.values():
		for key in road.cells:
			var cell := Cells.parse_cell_key(key)
			if not state.world.in_bounds(cell.x, cell.y):
				problems.append("route hors carte : %s" % key)
			elif state.world.is_blocked(cell.x, cell.y):
				problems.append("route sur case bloquee : %s" % key)
			if taken.has(key):
				problems.append("route sur un batiment : %s" % key)
			if seen.has(key):
				problems.append("route en double : %s" % key)
			seen[key] = true


static func _has_stock_deposit(state: GameState, x: int, y: int) -> bool:
	return (
		Deposits.has_deposit_at(state.wood_deposits, x, y)
		or Deposits.has_deposit_at(state.stone_deposits, x, y)
		or Deposits.has_deposit_at(state.food_deposits, x, y)
	)
