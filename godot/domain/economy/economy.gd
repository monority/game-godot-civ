class_name Economy
extends RefCounted
## Modele d'argent de la colonie — portage adapte de
## `src/domain/economy/economy.ts` et de la partie sans eau de
## `economy.bills.ts`.
##
## Impots = 1 par habitant + 1 par niveau de maison au-dessus du premier.
## Commerce = 2 par atelier relie a une route (a partir de 8 habitants) + 1
## par planche produite ; la technologie `tradeRoutes` ajoute 1 par atelier,
## et une fermeture du commerce divise le plancher des ateliers par deux
## (arrondi au dessus). Entretien = 1 par batiment operationnel non exempte,
## a partir de l'age 3. Entassement = 1 par tranche de 5 habitants au-dessus
## de 10, a partir de l'age 2. Facture d'eau d'urgence = 1 par coloniste non
## servi a partir de la bande grave (loi de l'eau, `Water`). L'age 1 n'a pas
## d'argent.
##
## Chaque fonction recoit ce qu'elle lit en parametres types : l'age, la
## population, les batiments, les cases de route (ensemble "x,y" -> true),
## les technologies recherchees, la fermeture du commerce et les planches du
## tick.

## L'argent n'existe pas a l'age de pierre : il nait avec l'age 2.
const MONEY_START_AGE := 2
const TAX_PER_INHABITANT_PER_TICK := 1
const COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK := 2
const COMMERCE_PER_PLANK_PRODUCED_PER_TICK := 1
## Le plancher des ateliers s'ouvre a 8 habitants ; le bonus des planches est
## toujours actif.
const MIN_POP_FOR_COMMERCE := 8
const MAINTENANCE_PER_OPERATIONAL_BUILDING_PER_TICK := 1
const TAX_PER_RESIDENCE_LEVEL_ABOVE_FIRST_PER_TICK := 1
## L'entretien commence a l'age 3 : l'age 2 decouvre le commerce et ne peut
## pas payer une dette le premier jour.
const _MAINTENANCE_START_AGE := 3
## Entassement : rien jusqu'a 10 habitants, puis 1 argent par 5 au-dessus.
const _CROWDING_FREE_POPULATION := 10
const _CROWDING_POPULATION_PER_MONEY := 5

## Ce que la colonie encaisse sur un tick.
class Revenue:
	extends RefCounted

	var taxes := 0
	var commerce := 0


## Vrai a partir de l'age ou l'argent existe.
static func money_exists(age: int) -> bool:
	return age >= MONEY_START_AGE


## Impots : 1 argent par habitant et par tick, plus l'impot de qualite des
## maisons. Zero a l'age de pierre.
static func taxes_per_tick(age: int, population: int, buildings: Dictionary) -> int:
	if not money_exists(age):
		return 0
	return population * TAX_PER_INHABITANT_PER_TICK + _residence_tax_per_tick(buildings)


## Part de qualite de l'impot : seules les maisons operationnelles et actives
## paient, 1 par niveau gagne au-dessus du premier.
static func _residence_tax_per_tick(buildings: Dictionary) -> int:
	var quality := 0
	for building: Building in buildings.values():
		if building.type != "residence" or not building.is_active():
			continue
		var gained := maxi(0, building.level - 1)
		quality += gained * TAX_PER_RESIDENCE_LEVEL_ABOVE_FIRST_PER_TICK
	return quality


## Ce qu'un atelier relie encaisse par tick avant la baisse de fermeture :
## la base plus 1 par niveau de la technologie `tradeRoutes`.
static func commerce_per_workshop(researched_techs: Array[String]) -> int:
	return (
		COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK
		+ Progression.tech_level(researched_techs, "workshopCommerce")
	)


## Ateliers operationnels et actifs dont une case voisine est une route.
static func connected_workshops(buildings: Dictionary, road_cells: Dictionary) -> int:
	return Building.count_active_of_type(
		buildings,
		"workshop",
		func(building: Building) -> bool:
			return Network.is_adjacent_to_cells(road_cells, building.x, building.y)
	)


## Commerce du tick : plancher des ateliers relies (sous le seuil de
## population, aucun plancher) + 1 par planche produite. Les routes fermees
## divisent le plancher par deux, arrondi au dessus ; le bonus des planches
## reste toujours actif.
static func commerce_per_tick(
	age: int,
	population: int,
	buildings: Dictionary,
	road_cells: Dictionary,
	researched_techs: Array[String],
	trade_closed: bool,
	planks_produced: int = 0,
) -> int:
	if not money_exists(age):
		return 0
	var per_workshop := commerce_per_workshop(researched_techs)
	var floor_per_workshop := per_workshop
	if trade_closed:
		floor_per_workshop = ceili(float(per_workshop) / 2.0)
	var base := 0
	if population >= MIN_POP_FOR_COMMERCE:
		base = connected_workshops(buildings, road_cells) * floor_per_workshop
	return base + planks_produced * COMMERCE_PER_PLANK_PRODUCED_PER_TICK


## Entretien du tick : 1 par batiment operationnel non exempte. Zero avant
## l'age 3.
static func maintenance_per_tick(age: int, buildings: Dictionary) -> int:
	if age < _MAINTENANCE_START_AGE:
		return 0
	return operational_building_count(buildings) * MAINTENANCE_PER_OPERATIONAL_BUILDING_PER_TICK


## Batiments operationnels et actifs qui paient l'entretien : ni le Centre
## (ancrage) ni les maisons (infrastructure) ne paient.
static func operational_building_count(buildings: Dictionary) -> int:
	var count := 0
	for building: Building in buildings.values():
		if not building.is_active() or _is_maintenance_exempt(building.type):
			continue
		count += 1
	return count


static func _is_maintenance_exempt(building_type: String) -> bool:
	return building_type == "colonyCenter" or building_type == "residence"


## Encaisse impots et commerce sur `resources.money` et rend le detail.
static func collect_revenue(
	age: int,
	population: int,
	buildings: Dictionary,
	road_cells: Dictionary,
	researched_techs: Array[String],
	trade_closed: bool,
	resources: ResourceStock,
	planks_produced: int = 0,
) -> Revenue:
	var revenue := Revenue.new()
	revenue.taxes = taxes_per_tick(age, population, buildings)
	revenue.commerce = commerce_per_tick(
		age, population, buildings, road_cells, researched_techs, trade_closed, planks_produced
	)
	resources.add_money(revenue.taxes + revenue.commerce)
	return revenue


## Factures — ce que la colonie preleve et ce qu'elle a reellement pris.

## Entassement : a partir de l'age 2, 1 argent par tranche de 5 habitants
## au-dessus de 10 (0 jusqu'a 10). L'age 1 ne paie rien.
static func crowding_cost_per_tick(age: int, population: int) -> int:
	if not money_exists(age):
		return 0
	var above := population - _CROWDING_FREE_POPULATION
	if above <= 0:
		return 0
	return floori(float(above) / _CROWDING_POPULATION_PER_MONEY)


## Paie l'entretien du tick ; l'argent est borne a 0 (paiement partiel) et la
## somme due est rendue.
static func pay_maintenance(age: int, buildings: Dictionary, resources: ResourceStock) -> int:
	var owed := maintenance_per_tick(age, buildings)
	resources.add_money(-owed)
	return owed


## Paie l'entassement du tick ; l'argent est borne a 0 et la somme due rendue.
static func pay_crowding(age: int, population: int, resources: ResourceStock) -> int:
	var owed := crowding_cost_per_tick(age, population)
	resources.add_money(-owed)
	return owed


## Facture d'eau d'urgence, projection : ce que le tick suivant facturera.
## Les colons servis viennent de la loi de l'eau (stock + production du tick) ;
## 1 argent par coloniste non servi a partir de la bande grave.
static func water_emergency_cost_per_tick(
	pressure: int,
	water_stock: int,
	water_production: int,
	population: int,
	rules: Rules,
) -> int:
	var served := Water.served(water_stock, water_production, population)
	return Water.emergency_cost(pressure, population - served, rules)


## Paie la facture d'eau d'urgence du tick ; l'argent est borne a 0 et la
## somme due rendue.
static func pay_water_emergency(
	pressure: int,
	unserved: int,
	rules: Rules,
	resources: ResourceStock,
) -> int:
	var owed := Water.emergency_cost(pressure, unserved, rules)
	resources.add_money(-owed)
	return owed
