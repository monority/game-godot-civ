class_name Storage
extends RefCounted
## Plafonds de stockage et ecremage — portage adapte de
## `src/domain/storage/storage.ts`.
##
## Chaque fonction recoit ce qu'elle lit, en parametres types : les regles
## (`Rules`), les batiments (identifiant -> `Building`) et les stocks
## (`ResourceStock`). Aucun objet d'etat non type.

## Ce qui est perdu quand un stock depasse son plafond.
class Waste:
	extends RefCounted

	var food := 0
	var water := 0
	var wood := 0
	var stone := 0
	var planks := 0

	func is_empty() -> bool:
		return food == 0 and water == 0 and wood == 0 and stone == 0 and planks == 0


## Plafond de la nourriture : base + entrepots operationnels et actifs.
static func food_capacity(rules: Rules, buildings: Dictionary) -> int:
	var store := rules.storage
	var warehouses := Building.count_active_of_type(buildings, "warehouse")
	return store.food_base_capacity + warehouses * store.food_per_warehouse


## Plafond de l'eau : base + entrepots operationnels et actifs.
static func water_capacity(rules: Rules, buildings: Dictionary) -> int:
	var store := rules.storage
	var warehouses := Building.count_active_of_type(buildings, "warehouse")
	return store.water_base_capacity + warehouses * store.water_per_warehouse


## Plafond commun aux trois materiaux (bois, pierre, planches).
static func material_capacity(rules: Rules, buildings: Dictionary) -> int:
	var store := rules.storage
	return (
		store.material_base_capacity
		+ Building.count_active_of_type(buildings, "depot") * store.material_per_depot
		+ Building.count_active_of_type(buildings, "largeDepot") * store.material_per_large_depot
	)


## Ecrete les cinq stocks au plafond et rend ce qui est perdu.
## Appele apres la consommation : seul le vrai surplus est perdu.
static func clamp_stocks(rules: Rules, resources: ResourceStock, buildings: Dictionary) -> Waste:
	var waste := Waste.new()
	var food_cap := food_capacity(rules, buildings)
	var water_cap := water_capacity(rules, buildings)
	waste.food = maxi(0, resources.food - food_cap)
	waste.water = maxi(0, resources.water - water_cap)
	if waste.food > 0:
		resources.food = food_cap
	if waste.water > 0:
		resources.water = water_cap
	var material_cap := material_capacity(rules, buildings)
	waste.wood = maxi(0, resources.wood - material_cap)
	waste.stone = maxi(0, resources.stone - material_cap)
	waste.planks = maxi(0, resources.planks - material_cap)
	if waste.wood > 0:
		resources.wood = material_cap
	if waste.stone > 0:
		resources.stone = material_cap
	if waste.planks > 0:
		resources.planks = material_cap
	return waste
