class_name Jobs
extends RefCounted
## Dotation des postes — portage de `src/domain/jobs/jobs.ts`.
## Les colons remplissent les postes eligibles dans l'ordre de `JobsAccess`
## (nourriture, puits, puis cases), avec la reserve hydrique quand la pression
## est grave et la loi W1 pour les ateliers (budget de bois). La dotation
## ecrite a la fin du tick sert a la production du tick suivant.

## Lot de bois d'un atelier (loi W1) ; les ateliers n'existent qu'a l'age 2.
const _WOOD_PER_PLANK_BATCH := 2


## Le verdict d'un tick : postes dotes et motifs de refus.
class Decision:
	extends RefCounted

	var assigned := {}
	var rejected := {}


## Postes d'eau (puits ou source) que l'ordre ordinaire dote, sans la reserve.
static func _ordinary_well_staffing(state: GameState) -> int:
	var remaining := state.population
	var wells := 0
	for workplace in JobsAccess.staffing_order(state):
		if remaining <= 0:
			break
		var capacity := int(BuildingCatalog.definition(workplace.type)["job_capacity"])
		remaining -= capacity
		if Production.is_water_post(workplace.type):
			wells += capacity
	return wells


## Eau que l'ordre ordinaire seul peut produire, bornee par la population.
static func _ordinary_water_capacity(state: GameState) -> int:
	return mini(
		_ordinary_well_staffing(state) * WorkStock.water_rate_per_tick(state),
		state.population,
	)


## Le verrou de la reserve hydrique : s'engage en bande grave, ne se relache
## que quand l'ordre ordinaire sert au moins 75 % de la colonie.
static func update_water_reserve_latch(state: GameState) -> void:
	if Water.is_grave_pressure(state.water_pressure, state.rules):
		state.water_reserve_latched = true
		return
	if not state.water_reserve_latched:
		return
	if not Water.is_severe_shortage(_ordinary_water_capacity(state), state.population):
		state.water_reserve_latched = false


## Puits que la reserve peut prendre en premier, bornage par le besoin.
static func _water_worker_reserve(state: GameState) -> int:
	if not state.water_reserve_latched:
		return 0
	return ceili(
		float(state.population) / float(maxi(1, WorkStock.water_rate_per_tick(state)))
	)


## Premier passage : la reserve hydrique prend les puits qu'elle couvre.
static func _staff_hydric_reserve(
	state: GameState,
	ordered: Array[Building],
	remaining: int,
	assigned: Dictionary,
) -> int:
	var well_posts := 0
	for building in ordered:
		if Production.is_water_post(building.type):
			well_posts += int(BuildingCatalog.definition(building.type)["job_capacity"])
	var reserve := mini(_water_worker_reserve(state), mini(remaining, well_posts))
	var reserved := 0
	for well in ordered:
		if not Production.is_water_post(well.type):
			continue
		var capacity := int(BuildingCatalog.definition(well.type)["job_capacity"])
		if reserved + capacity > reserve:
			break
		assigned[well.id] = true
		reserved += capacity
		remaining -= capacity
	return remaining


static func _projected_camp_wood(
	state: GameState,
	camp: Building,
	map: Logistics.Map,
) -> int:
	return Extraction.projected_extraction(
		state, camp, state.wood_deposits, Extraction.WOOD_PER_LUMBER_CAMP_PER_TICK, map
	)


## Qui travaille au tick suivant, et pourquoi les autres non (pur, sans
## ecriture sur les batiments).
static func staffing_decision(state: GameState) -> Decision:
	var decision := Decision.new()
	var ordered := JobsAccess.staffing_order(state)
	var remaining := maxi(
		0,
		state.population - Heating.carrier_count(state) - FireSupply.carrier_count(state),
	)
	remaining = _staff_hydric_reserve(state, ordered, remaining, decision.assigned)
	var map := Logistics.build_map(state)
	var wood_budget := state.resources.wood
	for workplace in ordered:
		if decision.assigned.has(workplace.id):
			continue
		if remaining <= 0:
			decision.rejected[workplace.id] = "no-workers"
			continue
		var capacity := int(BuildingCatalog.definition(workplace.type)["job_capacity"])
		if workplace.type == "workshop":
			if wood_budget < _WOOD_PER_PLANK_BATCH:
				decision.rejected[workplace.id] = "no-input"
				continue
			wood_budget -= _WOOD_PER_PLANK_BATCH
		decision.assigned[workplace.id] = true
		remaining -= capacity
		if workplace.type == "lumberCamp":
			wood_budget += _projected_camp_wood(state, workplace, map)
	return decision


## Phase de dotation : ecrit `staffed` sur chaque batiment.
static func assign_jobs(state: GameState) -> void:
	var decision := staffing_decision(state)
	for building: Building in state.buildings.values():
		building.staffed = decision.assigned.has(building.id)
