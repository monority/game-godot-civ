class_name ColonyInventory
extends RefCounted
## Lecture seule de la colonie pour le panneau Inventaire (age 1) : stock
## global et plafonds, resume des habitants, activites des habitants actifs
## et contenu de chaque batiment. Aucune regle ici : les valeurs viennent de
## `Storage`, `WorkCycles`, `Heating`, `Manoeuvres`, `Campfire`, `Healer`,
## `Residence`, `Activity` et `SiteMaterials`.

## Stock global et plafonds : nourriture, eau, bois, pierre, herbes.
static func stock(state: GameState) -> Dictionary:
	var material_cap := Storage.material_capacity(state.rules, state.buildings)
	return {
		"food": state.resources.food,
		"food_capacity": Storage.food_capacity(state.rules, state.buildings),
		"water": state.resources.water,
		"water_capacity": Storage.water_capacity(state.rules, state.buildings),
		"wood": state.resources.wood,
		"stone": state.resources.stone,
		"material_capacity": material_cap,
		"herbs": state.herbs,
	}


## Population, couchages, postes dotes, manoeuvres et porteurs de chauffage.
static func summary(state: GameState) -> Dictionary:
	var workers := 0
	for building: Building in state.buildings.values():
		workers += _staffed_jobs(building)
	return {
		"population": state.population,
		"beds": Population.housing_capacity(state),
		"workers": workers,
		"manoeuvres": Manoeuvres.manoeuvre_count(state),
		"heating_carriers": Heating.carrier_count(state),
	}


static func _staffed_jobs(building: Building) -> int:
	if not building.staffed:
		return 0
	return int(BuildingCatalog.definition(building.type)["job_capacity"])


## Lignes des habitants actifs : cycles de travail, manoeuvres, chauffage,
## puis colis en route. Chaque ligne est un dictionnaire brut.
static func villagers(state: GameState) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for cycle in WorkCycles.active_cycles(state):
		rows.append(_worker_row(state, cycle))
	rows.append_array(_manoeuvre_rows(state))
	var heating := Heating.carrier_count(state)
	if heating > 0:
		rows.append({"role": "heating", "count": heating})
	var fire := FireSupply.carrier_count(state)
	if fire > 0:
		rows.append({"role": "fire", "count": fire})
	for shipment in state.shipments:
		rows.append({
			"role": "shipment",
			"kind": shipment.kind,
			"amount": shipment.amount,
			"x": shipment.x,
			"y": shipment.y,
			"ticks_left": shipment.ticks_left,
		})
	return rows


static func _worker_row(state: GameState, cycle: WorkCycles.Cycle) -> Dictionary:
	return {
		"role": "worker",
		"id": cycle.building_id,
		"type": cycle.job_type,
		"phase": cycle.phase,
		"kind": cycle.kind,
		"load": cycle.load,
		"capacity": cycle.capacity,
		"carry_food": cycle.carry_food,
		"carry_herbs": cycle.carry_herbs,
		"delivery": cycle.delivery,
		"waiting": WorkCycles.waiting_at_deposit(state, cycle),
	}


## Ligne d'un cycle de travail actif, ou {} s'il n'existe plus.
static func worker_row(state: GameState, building_id: String) -> Dictionary:
	var cycle: WorkCycles.Cycle = state.worker_cycles.get(building_id)
	if cycle == null or cycle.phase == WorkCycles.PHASE_IDLE:
		return {}
	return _worker_row(state, cycle)


## Ligne d'un manoeuvre qui tient encore ce chantier, ou {}.
static func manoeuvre_row(state: GameState, building_id: String) -> Dictionary:
	var building: Building = state.buildings.get(building_id)
	if building == null or not Manoeuvres.manned_site_ids(state).has(building_id):
		return {}
	return _manoeuvre_row(state, building)


static func _manoeuvre_rows(state: GameState) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var manned := Manoeuvres.manned_site_ids(state)
	for building in Manoeuvres.construction_sites(state):
		if not manned.has(building.id):
			continue
		rows.append(_manoeuvre_row(state, building))
	return rows


static func _manoeuvre_row(state: GameState, building: Building) -> Dictionary:
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	return {
		"role": "manoeuvre",
		"id": building.id,
		"type": building.type,
		"name": str(definition.get("display_name", building.type)),
		"x": building.x,
		"y": building.y,
		"load": SiteMaterials.load_kind(state, building),
		"travel": building.travel_ticks_left > 0,
		"waiting": SiteMaterials.waiting(state, building),
	}


## Contenu de chaque batiment, dans l'ordre canonique des cases. La decision
## de dotation est calculee une seule fois pour tous les batiments.
static func buildings(state: GameState) -> Array[Dictionary]:
	var decision := Jobs.staffing_decision(state)
	var chest := Heating.house_chest_capacity(state)
	var rows: Array[Dictionary] = []
	for id in state.buildings:
		var building: Building = state.buildings[id]
		rows.append(_building_row(state, building, decision, chest))
	rows.sort_custom(_row_before)
	return rows


static func _building_row(
	state: GameState, building: Building, decision: Jobs.Decision, chest: int
) -> Dictionary:
	var residence := building.type == "residence"
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	return {
		"id": building.id,
		"type": building.type,
		"name": str(definition.get("display_name", building.type)),
		"x": building.x,
		"y": building.y,
		"status": building.status,
		"active": building.active,
		"activity": Activity.building_activity(state, building, decision),
		"level": building.level,
		"beds": Residence.housing_of(building) if residence else 0,
		"chest_wood": building.wood if residence else 0,
		"chest_capacity": chest if residence else 0,
		"lit": Campfire.is_lit(building) if building.type == "campfire" else false,
		"healer_ready": Healer.is_ready(state) if building.type == "healer" else false,
	}


static func _row_before(a: Dictionary, b: Dictionary) -> bool:
	return Cells.compare_cells_with_id(
		Vector2i(int(a["x"]), int(a["y"])), str(a["id"]),
		Vector2i(int(b["x"]), int(b["y"])), str(b["id"])
	) < 0
