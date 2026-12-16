class_name Storage
extends RefCounted
## Plafonds de stockage et ecremage — portage de
## `src/domain/storage/storage.ts`.
##
## L'etat est un dictionnaire aux cles snake_case : `rules` (lu sur
## `state["rules"]["storage"]`), `buildings` (identifiant -> batiment) et
## `resources` (food, water, wood, stone, planks). Seul l'etat passe en
## parametre ; `clamp_storage` ecrit les stocks ecretes et rend les pertes.


## Plafond commun aux trois materiaux (bois, pierre, planches).
static func material_capacity(state: Dictionary) -> int:
	var rules: Dictionary = state["rules"]["storage"]
	var buildings: Dictionary = state["buildings"]
	return (
		int(rules["material_base_capacity"])
		+ Building.count_active_of_type(buildings, "depot") * int(rules["material_per_depot"])
		+ Building.count_active_of_type(buildings, "largeDepot")
		* int(rules["material_per_large_depot"])
	)


## Plafond de la nourriture : base + entrepots operationnels et actifs.
static func food_capacity(state: Dictionary) -> int:
	var rules: Dictionary = state["rules"]["storage"]
	var warehouses := Building.count_active_of_type(state["buildings"], "warehouse")
	return int(rules["food_base_capacity"]) + warehouses * int(rules["food_per_warehouse"])


## Plafond de l'eau : base + entrepots operationnels et actifs.
static func water_capacity(state: Dictionary) -> int:
	var rules: Dictionary = state["rules"]["storage"]
	var warehouses := Building.count_active_of_type(state["buildings"], "warehouse")
	return int(rules["water_base_capacity"]) + warehouses * int(rules["water_per_warehouse"])


## Ecrete les cinq stocks au plafond de l'etat et rend le debordement perdu.
## Appele apres la consommation : seul le vrai surplus est perdu.
static func clamp_storage(state: Dictionary) -> Dictionary:
	var resources: Dictionary = state["resources"]
	var food_cap := food_capacity(state)
	var water_cap := water_capacity(state)
	var food_wasted := maxi(0, int(resources["food"]) - food_cap)
	var water_wasted := maxi(0, int(resources["water"]) - water_cap)
	if food_wasted > 0:
		resources["food"] = food_cap
	if water_wasted > 0:
		resources["water"] = water_cap
	var material_cap := material_capacity(state)
	var wood_wasted := maxi(0, int(resources["wood"]) - material_cap)
	var stone_wasted := maxi(0, int(resources["stone"]) - material_cap)
	var planks_wasted := maxi(0, int(resources["planks"]) - material_cap)
	if wood_wasted > 0:
		resources["wood"] = material_cap
	if stone_wasted > 0:
		resources["stone"] = material_cap
	if planks_wasted > 0:
		resources["planks"] = material_cap
	return {
		"food_wasted": food_wasted,
		"water_wasted": water_wasted,
		"wood_wasted": wood_wasted,
		"stone_wasted": stone_wasted,
		"planks_wasted": planks_wasted,
	}
