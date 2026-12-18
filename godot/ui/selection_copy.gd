class_name SelectionCopy
extends RefCounted
## Textes du panneau pour un element clique de la carte (age 1) : batiment,
## gisement (gibier, cueillette, pierre, bois), foret ou habitant. Aucune
## regle ici : les valeurs viennent de l'etat, d'`InfoCopy` et des constantes
## des modules de regles.

const VILLAGER_PREFIX := "Habitant — "


## Titre d'une cible, ou "" si elle n'est plus valide.
static func title(state: GameState, target: Dictionary) -> String:
	match str(target.get("type", "")):
		"building":
			var building := _building_of(state, target)
			return InfoCopy.building_title(building) if building != null else ""
		"food":
			return _food_title(state, target)
		"stone":
			return _deposit_title(state.stone_deposits, target, "Gisement de pierre")
		"wood":
			return _deposit_title(state.wood_deposits, target, "Gisement de bois")
		"forest":
			return _forest_title(target)
		"villager":
			return _villager_title(target)
	return ""


## Ligne d'etat d'une cible, ou "" si elle n'est plus valide.
static func line(state: GameState, target: Dictionary) -> String:
	match str(target.get("type", "")):
		"building":
			return _building_line(state, target)
		"food":
			return _food_line(state, target)
		"stone":
			return _stock_line(
				state.stone_deposits, target,
				"Pierre : %d/%d · extrait par les carrières voisines.",
			)
		"wood":
			return _stock_line(
				state.wood_deposits, target,
				"Bois : %d/%d · extrait par les camps voisins.",
			)
		"forest":
			return _forest_line(state, target)
		"villager":
			return _villager_line(state, target)
	return ""


static func _building_of(state: GameState, target: Dictionary) -> Building:
	return state.buildings.get(str(target.get("id", "")))


static func _building_line(state: GameState, target: Dictionary) -> String:
	var building := _building_of(state, target)
	if building == null:
		return ""
	return InfoCopy.activity_line(state, building, Activity.building_activity(state, building))


static func _food_title(state: GameState, target: Dictionary) -> String:
	var cell: Vector2i = target.get("cell", Inspector.NO_CELL)
	var deposit := _food_deposit(state, cell)
	if deposit == null or deposit.remaining <= 0:
		return ""
	var label := "Troupeau de cerfs" if FoodGrounds.ground_kind(deposit) == "game" else "Buisson à baies"
	return "%s (%d,%d)" % [label, cell.x, cell.y]


static func _food_line(state: GameState, target: Dictionary) -> String:
	var cell: Vector2i = target.get("cell", Inspector.NO_CELL)
	var key := Cells.cell_key(cell.x, cell.y)
	var deposit: Deposit = state.food_deposits.get(key)
	if deposit == null or deposit.remaining <= 0:
		return ""
	if FoodGrounds.ground_kind(deposit) == "game":
		var home := Cells.parse_cell_key(deposit.home if deposit.home != "" else key)
		return "Gibier : %d/%d · troupeau mobile dans un rayon de %d autour de (%d,%d)." % [
			deposit.remaining, deposit.capacity,
			GatheringContent.GAME_HERD_RANGE, home.x, home.y,
		]
	return "Cueillette : %d/%d · repousse sur place." % [deposit.remaining, deposit.capacity]


static func _food_deposit(state: GameState, cell: Vector2i) -> Deposit:
	if cell == Inspector.NO_CELL:
		return null
	return state.food_deposits.get(Cells.cell_key(cell.x, cell.y))


static func _deposit_title(deposits: Dictionary, target: Dictionary, label: String) -> String:
	var deposit := _deposit_of(deposits, target)
	if deposit == null:
		return ""
	var cell: Vector2i = target.get("cell", Inspector.NO_CELL)
	return "%s (%d,%d)" % [label, cell.x, cell.y]


static func _stock_line(deposits: Dictionary, target: Dictionary, pattern: String) -> String:
	var deposit := _deposit_of(deposits, target)
	if deposit == null:
		return ""
	return pattern % [deposit.remaining, deposit.capacity]


static func _deposit_of(deposits: Dictionary, target: Dictionary) -> Deposit:
	var cell: Vector2i = target.get("cell", Inspector.NO_CELL)
	if cell == Inspector.NO_CELL:
		return null
	var deposit: Deposit = deposits.get(Cells.cell_key(cell.x, cell.y))
	if deposit == null or deposit.remaining <= 0:
		return null
	return deposit


static func _forest_title(target: Dictionary) -> String:
	var cell: Vector2i = target.get("cell", Inspector.NO_CELL)
	if cell == Inspector.NO_CELL or Inspector.forest_zone_at(cell) < 0:
		return ""
	return "Forêt (%d,%d)" % [cell.x, cell.y]


static func _forest_line(state: GameState, target: Dictionary) -> String:
	var cell: Vector2i = target.get("cell", Inspector.NO_CELL)
	if cell == Inspector.NO_CELL:
		return ""
	var zone := Inspector.forest_zone_at(cell)
	if zone < 0:
		return ""
	var totals := Inspector.forest_totals(state, zone)
	var cells := int(totals["cells"])
	if cells <= 0:
		return "Aucun gisement de bois dans cette forêt."
	var suffix := "case" if cells == 1 else "cases"
	return "Bois : %d/%d sur %d %s." % [
		int(totals["remaining"]), int(totals["capacity"]), cells, suffix,
	]


static func _villager_title(target: Dictionary) -> String:
	match str(target.get("role", "")):
		"worker":
			var job := str(target.get("job_type", ""))
			var label := str(InventoryCopy.ROLE_LABELS.get(job, "Travailleur"))
			return VILLAGER_PREFIX + label
		"manoeuvre":
			return VILLAGER_PREFIX + "Manœuvre"
		"heating":
			return VILLAGER_PREFIX + "Porteur de chauffage"
		"fire":
			return VILLAGER_PREFIX + "Porteur de bois"
		"goods":
			return VILLAGER_PREFIX + "Porteur"
		"idle":
			return VILLAGER_PREFIX + "Sans poste"
	return ""


static func _villager_line(state: GameState, target: Dictionary) -> String:
	match str(target.get("role", "")):
		"worker":
			return _worker_line(state, target)
		"manoeuvre":
			return _manoeuvre_line(state, target)
		"heating":
			return _heating_line(state, target)
		"fire":
			return _fire_line(state, target)
		"goods":
			return _goods_line(state, target)
		"idle":
			return _idle_line(target)
	return ""


static func _worker_line(state: GameState, target: Dictionary) -> String:
	var row := ColonyInventory.worker_row(state, str(target.get("building_id", "")))
	if row.is_empty():
		return "Au repos."
	return InventoryCopy.villager_line(row)


static func _manoeuvre_line(state: GameState, target: Dictionary) -> String:
	var row := ColonyInventory.manoeuvre_row(state, str(target.get("building_id", "")))
	if row.is_empty():
		return "Chantier terminé."
	return InventoryCopy.villager_line(row)


static func _heating_line(state: GameState, target: Dictionary) -> String:
	var cell: Vector2i = target.get("target_cell", Vector2i.ZERO)
	var place := _building_name_at(state, cell, "Maison")
	return "Porte du bois vers %s (%d,%d)." % [place, cell.x, cell.y]


static func _fire_line(state: GameState, target: Dictionary) -> String:
	var cell: Vector2i = target.get("target_cell", Vector2i.ZERO)
	var place := _building_name_at(state, cell, "Feu de camp")
	return "Porte du bois vers %s (%d,%d)." % [place, cell.x, cell.y]


static func _goods_line(state: GameState, target: Dictionary) -> String:
	var cell: Vector2i = target.get("target_cell", Vector2i.ZERO)
	var kind := str(target.get("goods_kind", ""))
	var amount := 0
	for shipment in state.shipments:
		if shipment.kind == kind and shipment.x == cell.x and shipment.y == cell.y:
			amount += shipment.amount
	var label := str(InventoryCopy.KIND_LABELS.get(kind, kind))
	if amount <= 0:
		return "Porte du %s vers le Centre (%d,%d)." % [label, cell.x, cell.y]
	return "Porte %d %s vers le Centre (%d,%d)." % [amount, label, cell.x, cell.y]


static func _idle_line(target: Dictionary) -> String:
	var home: Vector2i = target.get("home", Vector2i.ZERO)
	match str(target.get("mode", "")):
		"gather":
			return "Se rassemble autour du feu de camp (%d,%d)." % [home.x, home.y]
		"orbit":
			return "Tourne autour du Centre (%d,%d)." % [home.x, home.y]
		"walk":
			var center: Vector2i = target.get("target_cell", Vector2i.ZERO)
			return "Marche entre Maison (%d,%d) et le Centre (%d,%d)." % [
				home.x, home.y, center.x, center.y,
			]
	return ""


static func _building_name_at(state: GameState, cell: Vector2i, fallback: String) -> String:
	var building_id := Inspector.building_at(state, cell)
	if building_id == "":
		return fallback
	var building: Building = state.buildings[building_id]
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	return str(definition.get("display_name", building.type))
