class_name WorkStock
extends RefCounted
## Part economique des cycles de travail (Godot seul) : quand
## `GameState.work_cycles_take_stock` est vrai, le cycle debite le gisement
## a chaque recolte, credite le stock du poste et remplit sa charge jusqu'au
## retour. Le rendement par recolte compense le trajet (meme debit utile
## qu'avant sur un voyage complet). Les oracles TS gardent le drapeau a faux.
## Les debits par poste vivent ici (`rate_per_tick`) : le cycle et les
## lectures du gouverneur lisent la meme valeur. Un gisement fini (bois,
## pierre) n'est jamais preleve au-dela de la place libre du stock.

## Charge d'un cycle en mode affichage (sans effet sur les stocks).
const DISPLAY_CAPACITY := 3
## Nombre de recoltes avant de rentrer au poste (mode economique).
const HARVEST_TICKS_PER_TRIP := 8
## Premier voyage d'eau quand la reserve est vide : deux recoltes, pour que
## l'eau arrive vite sans casser le debit des voyages pleins.
const URGENT_HARVEST_TICKS := 2
## Part du nominal gardee en mode economique (Godot seul) : la nourriture
## baisse a 75 % (cueillette 6, chasse 9 par tick ; deux huttes couvrent un
## village de 8 habitants) et l'eau a 90 % (9 par tick ; une seule source
## garde le village de 8 habitants). Bois et pierre restent a 100 %.
const FOOD_RATE_PERCENT := 75
const WATER_RATE_PERCENT := 90


## Charge du cycle : un voyage = `HARVEST_TICKS_PER_TRIP` recoltes.
static func capacity(state: GameState, building: Building, cycle: WorkCycles.Cycle) -> int:
	if not state.work_cycles_take_stock:
		return DISPLAY_CAPACITY
	var harvests := HARVEST_TICKS_PER_TRIP
	if cycle.kind == "water" and state.resources.water <= 0:
		harvests = URGENT_HARVEST_TICKS
	return harvest_yield(state, building, cycle) * harvests


## Unites prelevees par recolte, avec la part de trajet du poste a la cible
## pour garder le debit d'avant sur un voyage complet.
static func harvest_yield(state: GameState, building: Building, cycle: WorkCycles.Cycle) -> int:
	var base := rate_per_tick(state, building.type)
	var origin := cycle.home if cycle.home.x >= 0 else cycle.workplace
	var distance := absi(cycle.target.x - origin.x) + absi(cycle.target.y - origin.y)
	var trip := HARVEST_TICKS_PER_TRIP + 2 * distance
	return maxi(1, ceili(float(base * trip) / float(HARVEST_TICKS_PER_TRIP)))


## Debit d'un poste par tick, mode economique compris : nourriture et eau
## suivent leurs parts quand le cycle debite les stocks ; bois, pierre et mode
## affichage (oracles TS) gardent le nominal.
static func rate_per_tick(state: GameState, building_type: String) -> int:
	var base := _nominal_rate_per_tick(state, building_type)
	if not state.work_cycles_take_stock:
		return base
	match building_type:
		"gatheringHut", "huntingCamp":
			return maxi(1, base * FOOD_RATE_PERCENT / 100)
		"well", "waterSource":
			return maxi(1, base * WATER_RATE_PERCENT / 100)
	return base


## Debit d'un poste d'eau (puits ou source) par tick, mode economique compris.
static func water_rate_per_tick(state: GameState) -> int:
	return rate_per_tick(state, "waterSource")


static func _nominal_rate_per_tick(state: GameState, building_type: String) -> int:
	match building_type:
		"gatheringHut":
			return FoodGrounds.FOOD_PER_GATHERING_HUT_PER_TICK
		"huntingCamp":
			return GatheringContent.FOOD_PER_HUNTING_CAMP_PER_TICK
		"lumberCamp":
			return Extraction.WOOD_PER_LUMBER_CAMP_PER_TICK
		"quarry":
			return Extraction.stone_per_quarry(state)
		"well", "waterSource":
			return Production.water_per_well(state)
	return 0


## Place libre du stock materiaux pour ce que le cycle preleve (bois ou
## pierre) : stock plein, le gisement reste intact.
static func _material_room(state: GameState, kind: String) -> int:
	var cap := Storage.material_capacity(state.rules, state.buildings)
	var stock := state.resources.wood if kind == "wood" else state.resources.stone
	return maxi(0, cap - stock)


## Preleve une recolte sur `deposit` : le gisement perd les unites, la charge
## grandit et le stock du poste recoit sa part (nourriture et herbes rares
## avec la meme loi deterministe que `Gathering`).
static func harvest(state: GameState, building: Building, cycle: WorkCycles.Cycle, deposit: Deposit) -> void:
	var amount := mini(harvest_yield(state, building, cycle), deposit.remaining)
	if cycle.kind == "wood" or cycle.kind == "stone":
		amount = mini(amount, _material_room(state, cycle.kind))
	if amount <= 0:
		return
	var food := 0
	var herbs := 0
	if cycle.kind == "food":
		for unit in range(amount):
			if Gathering.roll_rare(state, cycle.target.x, cycle.target.y, cycle.unit_offset + unit):
				herbs += 1
			else:
				food += 1
		cycle.unit_offset += amount
		cycle.carry_food += food
		cycle.carry_herbs += herbs
	deposit.remaining -= amount
	cycle.load += amount
	_credit(state, cycle.kind, amount, food, herbs)


static func _credit(state: GameState, kind: String, amount: int, food: int, herbs: int) -> void:
	if kind == "wood":
		var cap := Storage.material_capacity(state.rules, state.buildings)
		state.resources.wood = mini(state.resources.wood + amount, cap)
	elif kind == "stone":
		var cap := Storage.material_capacity(state.rules, state.buildings)
		state.resources.stone = mini(state.resources.stone + amount, cap)
	else:
		var cap := Storage.food_capacity(state.rules, state.buildings)
		state.resources.food = mini(state.resources.food + food, cap)
		state.herbs += herbs


## Recolte d'eau : la charge grandit, le stock n'est credite qu'a l'arrivee
## au Centre.
static func harvest_water(state: GameState, building: Building, cycle: WorkCycles.Cycle) -> void:
	cycle.load += harvest_yield(state, building, cycle)


## Arrivee au Centre : l'eau de la charge entre dans le stock (plafonne) et
## la charge se vide.
static func deliver_water(state: GameState, cycle: WorkCycles.Cycle) -> void:
	var cap := Storage.water_capacity(state.rules, state.buildings)
	state.resources.water = mini(state.resources.water + cycle.load, cap)
	unload(state, cycle)


## Retour au poste : la charge est videe (le stock a ete credite aux recoltes).
static func unload(state: GameState, cycle: WorkCycles.Cycle) -> void:
	cycle.load = 0
	cycle.carry_food = 0
	cycle.carry_herbs = 0
