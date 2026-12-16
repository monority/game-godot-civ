class_name Manoeuvres
extends RefCounted
## Les manoeuvres des chantiers — portage de `src/domain/jobs/manoeuvres.ts`.
## Les mains que ni les postes ni les porteurs ne prennent forment un pool
## borne : un chantier tient par un manoeuvre (cadence doublee), les premiers
## dans l'ordre des identifiants.

const MANOEUVRE_POOL_MAX := 4


## Chantiers en cours, dans l'ordre des identifiants.
static func construction_sites(state: GameState) -> Array[Building]:
	var sites: Array[Building] = []
	for building: Building in state.buildings.values():
		if building.status == "underConstruction":
			sites.append(building)
	sites.sort_custom(func(a: Building, b: Building) -> bool: return a.id < b.id)
	return sites


## Mains libres : population - postes dotes - porteurs.
static func free_hands(state: GameState) -> int:
	var staffed := 0
	for building: Building in state.buildings.values():
		if building.staffed:
			var definition: Dictionary = BuildingContent.DEFINITIONS[building.type]
			staffed += int(definition["job_capacity"])
	return maxi(0, state.population - staffed - Heating.carrier_count(state))


## Pool de manoeuvres du tick : mains libres, bornes par les chantiers et le
## plafond.
static func manoeuvre_count(state: GameState) -> int:
	var sites := construction_sites(state).size()
	if sites == 0:
		return 0
	return mini(free_hands(state), mini(sites, MANOEUVRE_POOL_MAX))


## Identifiants des chantiers tenus par un manoeuvre ce tick.
static func manned_site_ids(state: GameState) -> Dictionary:
	var count := manoeuvre_count(state)
	var manned := {}
	var sites := construction_sites(state)
	for index in range(mini(count, sites.size())):
		manned[sites[index].id] = true
	return manned
