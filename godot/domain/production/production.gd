class_name Production
extends RefCounted
## Nourriture et eau — portage de la partie age 1 de
## `src/domain/production/production.ts`. Un puits dote donne 10 eau/tick
## (deux maisons) ; une hutte dote donne 8 nourriture/tick (voir `Gathering`) ;
## le Centre donne 1 nourriture/tick. Chaque colon mange et boit 1/tick.
## Les evenements sont coupes a l'age 1 (bac a sable) : aucune secheresse.

const FOOD_PER_FARM_PER_TICK := 12
const WATER_PER_WELL_PER_TICK := 10
const FOOD_PER_COLONIST_PER_TICK := 1
const WATER_PER_SERVED_COLONIST_PER_TICK := 1
const FOOD_PER_COLONY_CENTER_PER_TICK := 1


## Rendement d'une ferme, technologie comprise.
static func food_per_farm(state: GameState) -> int:
	return FOOD_PER_FARM_PER_TICK + Progression.tech_level(state.researched_techs, "farmFood")


## Fermes qui travaillent ce tick : en saison maigre, la colonie en repose une
## part selon ce que le grenier peut payer.
static func working_farms(state: GameState) -> int:
	var farms := 0
	for building: Building in state.buildings.values():
		if (
			building.type == "farm"
			and building.is_working()
			and not Tools.is_resting_for_tools(state, building)
		):
			farms += 1
	if not Season.is_lean_season(state.tick) or farms == 0:
		return farms
	var needed := maxi(
		0,
		ceili(float(state.population - FOOD_PER_COLONY_CENTER_PER_TICK) / float(food_per_farm(state)))
	)
	var spare := maxi(0, farms - needed)
	var affordable := (
		float(Storage.food_capacity(state.rules, state.buildings))
		* SeasonContent.LEAN_SEASON_AFFORDABLE_STOCK_SHARE
	)
	var fullness := 0.0
	if affordable > 0.0:
		fullness = minf(1.0, maxf(0.0, float(state.resources.food) / affordable))
	var idle := mini(
		spare,
		floori(float(farms) * SeasonContent.LEAN_SEASON_IDLE_FARM_SHARE * fullness)
	)
	return farms - idle


## Ce que les fermes et le Centre apportent (sans la cueillette, phase a part).
static func _farm_and_center_harvest(state: GameState) -> int:
	var produced := working_farms(state) * food_per_farm(state)
	for building: Building in state.buildings.values():
		if building.type == "colonyCenter" and building.status == "operational":
			produced += FOOD_PER_COLONY_CENTER_PER_TICK
	return produced


## Phase 2 : la part fermes et Centre.
static func produce_food(state: GameState) -> void:
	state.resources.add_food(_farm_and_center_harvest(state))


## Vrai pour un poste qui tire de l'eau : le puits porte du TS et la source
## d'eau naturelle de l'age 1 (mecanique Godot).
static func is_water_post(type: String) -> bool:
	return type == "well" or type == "waterSource"


## Ce qu'un poste d'eau donne quand tout va bien, technologie comprise.
static func nominal_water_per_well(state: GameState) -> int:
	return WATER_PER_WELL_PER_TICK + Progression.tech_level(state.researched_techs, "wellWater")


## Ce qu'un puits donne ce tick.
static func water_per_well(state: GameState) -> int:
	return nominal_water_per_well(state)


## Eau attendue du tick : puits et sources d'eau actifs et dotes, pas au repos.
static func water_production_per_tick(state: GameState) -> int:
	var produced := 0
	for building: Building in state.buildings.values():
		if (
			is_water_post(building.type)
			and building.is_working()
			and not Tools.is_resting_for_tools(state, building)
		):
			produced += water_per_well(state)
	return produced


## Phase 2 : l'eau des puits et des sources. Chaque poste envoie sa production
## au stock central (directe s'il est voisin du Centre, sinon par colis).
## En mode economique (`work_cycles_take_stock`), le cycle du porteur d'eau
## remplace cette loi directe.
static func produce_water(state: GameState) -> void:
	if state.work_cycles_take_stock:
		return
	for building: Building in state.buildings.values():
		if (
			not is_water_post(building.type)
			or not building.is_working()
			or Tools.is_resting_for_tools(state, building)
		):
			continue
		GoodsDelivery.send(state, "water", water_per_well(state), building)


## Les colons mangent dans l'ordre : une partie de la colonie peut etre
## servie. Rend le nombre de colons vraiment nourris.
static func consume_food(state: GameState) -> int:
	var requirement := state.population * FOOD_PER_COLONIST_PER_TICK
	var eaten := mini(state.resources.food, requirement)
	state.resources.deduct_food(eaten)
	return floori(float(eaten) / float(FOOD_PER_COLONIST_PER_TICK))


## L'eau bue : 1 par colon servi, les autres attendent le tick suivant.
static func consume_water(state: GameState) -> int:
	var need := state.population * WATER_PER_SERVED_COLONIST_PER_TICK
	var served := mini(state.resources.water, need)
	state.resources.water -= served
	return served
