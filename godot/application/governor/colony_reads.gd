class_name ColonyReads
extends RefCounted
## Lectures du gouverneur, age 1 : une question, une fonction pure. Aucune
## regle nouvelle : chaque chiffre vient du domaine ou du catalogue.

## Batiments d'un type, chantiers compris (ce que la colonie a decide).
static func count_type(state: GameState, building_type: String) -> int:
	var count := 0
	for building: Building in state.buildings.values():
		if building.type == building_type:
			count += 1
	return count


## Batiments operationnels et actifs d'un type.
static func count_active(state: GameState, building_type: String) -> int:
	return Building.count_active_of_type(state.buildings, building_type)


## Lits reels de la colonie (maisons actives et operationnelles).
static func beds(state: GameState) -> int:
	return Population.housing_capacity(state)


## Lits vises : chaque maison decidee (chantier compris) au palier courant.
static func planned_beds(state: GameState) -> int:
	var level := Residence.residence_level_for_age(state.age)
	var definition: Variant = ResidenceContent.level_definition(level)
	var per_house := 0
	if definition != null:
		per_house = int((definition as Dictionary)["housing"])
	return count_type(state, "residence") * per_house


## Nourriture nominale par tick : postes actifs au debit du mode courant,
## plus le filet du Centre.
static func food_per_tick(state: GameState) -> int:
	var total := 0
	for building: Building in state.buildings.values():
		if not building.is_active():
			continue
		if FoodGrounds.post_profile(building.type) != null:
			total += WorkStock.rate_per_tick(state, building.type)
		elif building.type == "colonyCenter":
			total += Production.FOOD_PER_COLONY_CENTER_PER_TICK
	return total


## Nourriture mobilisable par tick : chaque poste qui peut produire (en chantier
## ou au travail) dans la limite de sa recolte nominale et de la terre non
## deja prise par un poste precedent, moins la part d'herbes rares, plus le
## filet du Centre. Une terre partagee par deux postes n'est comptee qu'une
## fois. Un poste operationnel inactif ou non dote ne compte plus.
static func food_supply_per_tick(state: GameState) -> int:
	var reserved := {}
	var total := 0
	for building in _food_supply_posts(state):
		var profile := FoodGrounds.post_profile(building.type)
		var units := _take_units(state, building, profile, reserved)
		total += Gathering.expected_food(units, state.gather_rare_rate)
	for building: Building in state.buildings.values():
		if building.type == "colonyCenter":
			total += Production.FOOD_PER_COLONY_CENTER_PER_TICK
	return total


## Postes de nourriture qui comptent pour la recolte du tick, dans l'ordre
## canonique des cases (meme ordre que `Gathering._post_take_plans`).
static func _food_supply_posts(state: GameState) -> Array[Building]:
	var posts: Array[Building] = []
	for building: Building in state.buildings.values():
		if FoodGrounds.post_profile(building.type) == null:
			continue
		if not _counts_for_supply(state, building):
			continue
		posts.append(building)
	posts.sort_custom(func(a: Building, b: Building) -> bool:
		return Cells.compare_cell_coords(Vector2i(a.x, a.y), Vector2i(b.x, b.y)) < 0
	)
	return posts


## Un chantier decide compte comme prevu ; un poste operationnel ne compte que
## s'il travaille (actif et dote) et ne se repose pas faute d'outil.
static func _counts_for_supply(state: GameState, building: Building) -> bool:
	if building.status != "operational":
		return true
	return building.is_working() and not Tools.is_resting_for_tools(state, building)


## Unites que ce poste peut encore prendre a sa portee, nettes de la terre
## deja prise par les postes precedents (plus proche d'abord, plafonnees au
## debit du poste dans le mode courant).
static func _take_units(
	state: GameState,
	building: Building,
	profile: FoodGrounds.Profile,
	reserved: Dictionary,
) -> int:
	var units := 0
	var budget := WorkStock.rate_per_tick(state, building.type)
	for cell in FoodGrounds.post_reach_cells(building.x, building.y, profile.reach):
		if units >= budget:
			break
		var key := Cells.cell_key(cell.x, cell.y)
		var deposit: Deposit = state.food_deposits.get(key)
		if deposit == null or FoodGrounds.ground_kind(deposit) != profile.kind:
			continue
		var available := deposit.remaining - int(reserved.get(key, 0))
		if available <= 0:
			continue
		var take := mini(available, budget - units)
		reserved[key] = int(reserved.get(key, 0)) + take
		units += take
	return units


## Unites de terre ou de gibier encore atteignables par les postes de
## nourriture decides (chantiers compris), toutes natures confondues : c'est
## le stock que ces postes ont encore sous la main. Une terre partagee par
## deux postes n'est comptee qu'une fois.
static func food_ground_left(state: GameState) -> int:
	var seen := {}
	var total := 0
	for building: Building in state.buildings.values():
		var profile := FoodGrounds.post_profile(building.type)
		if profile == null:
			continue
		for cell in FoodGrounds.post_reach_cells(building.x, building.y, profile.reach):
			var key := Cells.cell_key(cell.x, cell.y)
			if seen.has(key):
				continue
			var deposit: Deposit = state.food_deposits.get(key)
			if deposit == null or FoodGrounds.ground_kind(deposit) != profile.kind:
				continue
			seen[key] = true
			total += deposit.remaining
	return total


## Bois mobilisable par tick : chaque camp de bucherons qui atteint encore un
## gisement de bois voisin et qui peut produire (en chantier ou au travail)
## donne son rendement nominal (2). Un camp dont les voisins sont epuises ne
## compte plus : le gouverneur en pose un autre.
static func wood_per_tick(state: GameState) -> int:
	var total := 0
	for building: Building in state.buildings.values():
		if not wood_camp_has_wood(state, building):
			continue
		if not _counts_for_supply(state, building):
			continue
		total += Extraction.WOOD_PER_LUMBER_CAMP_PER_TICK
	return total


## Vrai si ce camp de bucherons atteint encore un gisement de bois voisin.
static func wood_camp_has_wood(state: GameState, building: Building) -> bool:
	if building.type != "lumberCamp":
		return false
	for cell in Cells.diamond_cells(building.x, building.y, Extraction.LUMBER_CAMP_REACH):
		var deposit: Deposit = state.wood_deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit != null and deposit.remaining > 0:
			return true
	return false


## Eau reelle par tick : puits ou sources actifs au debit du mode courant.
static func water_per_tick(state: GameState) -> int:
	return _water_post_count(state, true) * WorkStock.water_rate_per_tick(state)


## Eau visee par tick : chaque puits ou source decide (chantier compris).
static func planned_water_per_tick(state: GameState) -> int:
	return _water_post_count(state, false) * WorkStock.water_rate_per_tick(state)


static func _water_post_count(state: GameState, active_only: bool) -> int:
	var count := 0
	for building: Building in state.buildings.values():
		if not Production.is_water_post(building.type):
			continue
		if active_only and not building.is_active():
			continue
		count += 1
	return count
