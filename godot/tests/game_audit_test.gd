extends "res://tests/test_case.gd"
## Audit de partie, age 1 : etat sain, bornes hautes des stocks, herbes,
## colis en route, reserve du feu et trajets du porteur de bois.

func _fresh() -> GameState:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(center.x, center.y)


func _lists(state: GameState, needle: String) -> bool:
	for problem in GameAudit.check(state):
		if problem.contains(needle):
			return true
	return false


func test_audit_checks_stock_caps_and_herbs() -> void:
	var state := _fresh()
	check(GameAudit.check(state).is_empty(), "partie neuve saine")
	state.resources.food = Storage.food_capacity(state.rules, state.buildings) + 1
	check(_lists(state, "stock trop haut : food="), "nourriture au-dessus du plafond")
	state.resources.food = 0
	state.resources.water = Storage.water_capacity(state.rules, state.buildings) + 1
	check(_lists(state, "stock trop haut : water="), "eau au-dessus du plafond")
	state.resources.water = 0
	var material := Storage.material_capacity(state.rules, state.buildings) + 1
	state.resources.wood = material
	check(_lists(state, "stock trop haut : wood="), "bois au-dessus du plafond")
	state.resources.wood = 0
	state.resources.stone = material
	check(_lists(state, "stock trop haut : stone="), "pierre au-dessus du plafond")
	state.resources.stone = 0
	state.resources.planks = material
	check(_lists(state, "stock trop haut : planks="), "planches au-dessus du plafond")
	state.resources.planks = 0
	state.herbs = -1
	check(_lists(state, "herbes negatives"), "herbes negatives signalees")
	state.herbs = 0
	check(GameAudit.check(state).is_empty(), "etat remis sain")


func _shipment(
	kind: String, amount: int, x: int, y: int, ticks_left: int,
) -> GoodsShipment:
	var shipment := GoodsShipment.new()
	shipment.kind = kind
	shipment.amount = amount
	shipment.x = x
	shipment.y = y
	shipment.ticks_left = ticks_left
	return shipment


func _free_cell(state: GameState, type: String) -> Vector2i:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	for candidate in Cells.diamond_cells(center.x, center.y, 3):
		if bool(Placement.validate_placement(state, type, candidate.x, candidate.y)["ok"]):
			return candidate
	return CellPicker.NO_CELL


func test_audit_checks_fire_reserve_and_trips() -> void:
	var state := _fresh()
	var cell := _free_cell(state, "campfire")
	var fire := Building.create_building("fire-1", "campfire", cell.x, cell.y)
	fire.status = "operational"
	fire.wood = Campfire.RESERVE_CAPACITY
	state.buildings[fire.id] = fire
	check(GameAudit.check(state).is_empty(), "feu plein accepte")
	var trip := FireSupply.Trip.new()
	trip.fire_id = fire.id
	trip.phase = FireSupply.PHASE_TO_FIRE
	trip.target = cell
	trip.ticks_left = 2
	trip.load = Campfire.WOOD_PER_TRIP
	state.fire_trips[fire.id] = trip
	check(GameAudit.check(state).is_empty(), "trajet valide accepte")
	fire.wood = Campfire.RESERVE_CAPACITY + 1
	check(_lists(state, "reserve de feu hors bornes"), "reserve trop haute signalee")
	fire.wood = -1
	check(_lists(state, "reserve de feu hors bornes"), "reserve negative signalee")
	fire.wood = 5
	trip.fire_id = "absent"
	check(_lists(state, "feu inexistant"), "trajet sans feu signale")
	trip.fire_id = fire.id
	trip.load = -1
	check(_lists(state, "charge hors bornes"), "charge negative signalee")
	trip.load = Campfire.WOOD_PER_TRIP + 1
	check(_lists(state, "charge hors bornes"), "charge trop haute signalee")
	trip.load = 5
	trip.ticks_left = 0
	check(_lists(state, "trajet non positif"), "trajet nul signale")


func test_audit_checks_shipments() -> void:
	var state := _fresh()
	state.shipments.append(_shipment("water", 5, 1, 1, 2))
	check(GameAudit.check(state).is_empty(), "colis valide accepte")
	state.shipments.clear()
	state.shipments.append(_shipment("gold", 0, -1, 0, 0))
	check(_lists(state, "nature inconnue"), "nature inconnue signalee")
	check(_lists(state, "quantite non positive"), "quantite nulle signalee")
	check(_lists(state, "trajet non positif"), "trajet nul signale")
	check(_lists(state, "hors carte"), "origine hors carte signalee")
