class_name Heating
extends RefCounted
## Le chauffage au bois, par habitant dans un coffre par maison — portage de
## `src/domain/building/heating.ts`. Une loi pure qui ne cree pas de champ
## d'etat : le coffre vit dans le batiment (`Building.wood`).

## Ce que le feu a demande, pris et couvert ce tick.
class HeatingBurn:
	extends RefCounted

	var houses := 0
	var demand := 0
	var burned := 0
	## Part des demandes couvertes, ou `null` hors saison de chauffe.
	var warmth: Variant = null


## Ce que la livraison a deplace ce tick.
class DeliveryRun:
	extends RefCounted

	var carriers := 0
	var delivered := 0
	var houses := 0


## Les maisons actives, dans l'ordre des identifiants.
static func _active_houses(state: GameState) -> Array[Building]:
	var houses: Array[Building] = []
	for building: Building in state.buildings.values():
		if building.type == "residence" and building.is_active():
			houses.append(building)
	houses.sort_custom(func(a: Building, b: Building) -> bool: return a.id < b.id)
	return houses


## Taille du coffre d'une maison a l'age courant (table bornee aux extremites).
static func house_chest_capacity(state: GameState) -> int:
	var table: Array = HeatingContent.HOUSE_CHEST_WOOD_BY_AGE
	if table.is_empty():
		return 0
	var index := clampi(state.age - 1, 0, table.size() - 1)
	return int(table[index])


## Bûches que la saison a le droit de bruler CE tick : bûches entieres dues,
## la fraction attend le tick suivant (arrondi a 1e-6 comme l'ancien code).
static func _whole_logs_due(tick: int, per_tick: float) -> int:
	var scaled := roundf(per_tick * 1000000.0) / 1000000.0
	if scaled <= 0.0:
		return 0
	return floori(float(tick) * scaled) - floori(float(tick - 1) * scaled)


## Bûches que la saison reclame ce tick : un quart par lit, en hiver.
static func heating_demand(state: GameState) -> int:
	var season := Season.current_season(state.tick)
	var rate := float(season["heating_wood_per_bed_per_tick"])
	if rate <= 0.0:
		return 0
	return _whole_logs_due(state.tick, float(_active_beds(state)) * rate)


## Lits des maisons actives : ce que la saison a reellement a chauffer.
static func _active_beds(state: GameState) -> int:
	var beds := 0
	for house in _active_houses(state):
		beds += Residence.housing_of(house)
	return beds


## Mains que les postes du village peuvent employer : capacite des postes
## actifs relies a une route d'acces (borne du portage).
static func posted_hands(state: GameState) -> int:
	var road_cells := JobsAccess.village_access_cells(state)
	var hands := 0
	for building: Building in state.buildings.values():
		if not building.is_active():
			continue
		var definition: Dictionary = BuildingCatalog.definition(building.type)
		var capacity := int(definition["job_capacity"])
		if capacity > 0 and Network.is_adjacent_to_cells(road_cells, building.x, building.y):
			hands += capacity
	return hands


## Mains que les postes relies au reseau d'acces ne prennent pas.
static func free_hands(state: GameState) -> int:
	return maxi(0, state.population - posted_hands(state))


## Nombre de porteurs detaches : borne par le bati (un pour quatre maisons),
## les mains libres, et un sixieme de la population au plus.
static func carrier_count(state: GameState) -> int:
	var houses := _active_houses(state)
	if houses.is_empty():
		return 0
	if not _has_delivery_work(state, houses):
		return 0
	var free := free_hands(state)
	if free == 0:
		return 0
	var want := ceili(float(houses.size()) / float(HeatingContent.HOUSES_PER_CARRIER))
	var share := maxi(1, floori(float(state.population) / float(HeatingContent.POPULATION_PER_CARRIER)))
	return maxi(0, mini(want, mini(free, share)))


## Saison du portage : l'automne seulement.
static func _hauling_season(state: GameState) -> bool:
	return str(Season.current_season(state.tick)["id"]) == "autumn"


## Y a-t-il une bûche a rentrer quelque part, et de quoi la prendre ?
static func _has_delivery_work(state: GameState, houses: Array[Building]) -> bool:
	if not _hauling_season(state):
		return false
	if floori(float(state.resources.wood)) < 1:
		return false
	var capacity := house_chest_capacity(state)
	for house in houses:
		if house.wood < capacity:
			return true
	return false


## Les maisons qu'un porteur peut atteindre : celles que le reseau d'acces
## du village touche.
static func _reachable_houses(state: GameState, houses: Array[Building]) -> Array[Building]:
	var road_cells := JobsAccess.village_access_cells(state)
	var reached: Array[Building] = []
	for house in houses:
		if Network.is_adjacent_to_cells(road_cells, house.x, house.y):
			reached.append(house)
	return reached


## Maisons que la livraison vise ce tick : atteignables et coffre non plein,
## la plus vide d'abord (a egalite, identifiant).
static func delivery_targets(state: GameState) -> Array[Building]:
	var capacity := house_chest_capacity(state)
	var targets: Array[Building] = []
	for house in _reachable_houses(state, _active_houses(state)):
		if house.wood < capacity:
			targets.append(house)
	targets.sort_custom(func(a: Building, b: Building) -> bool:
		if a.wood != b.wood:
			return a.wood < b.wood
		return a.id < b.id
	)
	return targets


## Livraison : les porteurs versent la pile dans les coffres, la maison la
## plus vide d'abord (a egalite, identifiant). Ne cree ni ne detruit du bois.
static func deliver_wood(state: GameState) -> DeliveryRun:
	var run := DeliveryRun.new()
	run.carriers = carrier_count(state)
	if run.carriers == 0:
		return run
	var capacity := house_chest_capacity(state)
	var targets := delivery_targets(state)
	var budget := run.carriers * HeatingContent.WOOD_PER_CARRIER_PER_TICK
	for house in targets:
		var take := mini(
			capacity - house.wood,
			mini(budget, floori(float(state.resources.wood))),
		)
		if take <= 0:
			break
		house.wood += take
		state.resources.wood -= take
		budget -= take
		run.delivered += take
		run.houses += 1
	return run


## Preleve le bois du chauffage, maison par maison, dans SON coffre. Rotation
## deterministe : le tour de depart glisse d'un tick a l'autre.
static func burn_heating_wood(state: GameState) -> HeatingBurn:
	var burn := HeatingBurn.new()
	var houses := _active_houses(state)
	burn.houses = houses.size()
	var demand := heating_demand(state)
	if demand == 0 or houses.is_empty():
		return burn
	burn.demand = demand
	for index in range(demand):
		var house: Building = houses[(state.tick + index) % houses.size()]
		if house.wood < 1:
			continue
		house.wood -= 1
		burn.burned += 1
	burn.warmth = float(burn.burned) / float(demand)
	return burn


## Part des maisons actives qui ont au moins une bûche dans leur coffre, ou
## `null` quand la saison ne chauffe pas ou sans maison.
static func heating_warmth(state: GameState) -> Variant:
	var season := Season.current_season(state.tick)
	if float(season["heating_wood_per_bed_per_tick"]) == 0.0:
		return null
	var houses := _active_houses(state)
	if houses.is_empty():
		return null
	var warm := 0
	for house in houses:
		if house.wood >= 1:
			warm += 1
	return float(warm) / float(houses.size())
