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


## Nourriture nominale par tick : postes actifs plus le filet du Centre.
static func food_per_tick(state: GameState) -> int:
	var total := 0
	for building: Building in state.buildings.values():
		if not building.is_active():
			continue
		var profile := FoodGrounds.post_profile(building.type)
		if profile != null:
			total += profile.yield_per_tick
		elif building.type == "colonyCenter":
			total += Production.FOOD_PER_COLONY_CENTER_PER_TICK
	return total


## Nourriture mobilisable par tick : chaque poste dans la limite de sa recolte
## nominale ET de ce qui reste a sa portee, moins la part d'herbes rares, plus
## le filet du Centre. Un poste dont la terre est vide ne compte plus.
static func food_supply_per_tick(state: GameState) -> int:
	var total := 0
	for building: Building in state.buildings.values():
		var profile := FoodGrounds.post_profile(building.type)
		if profile != null:
			var units := mini(profile.yield_per_tick, FoodGrounds.ground_in_reach(state, building))
			total += Gathering.expected_food(units, state.gather_rare_rate)
		elif building.type == "colonyCenter":
			total += Production.FOOD_PER_COLONY_CENTER_PER_TICK
	return total


## Unites de terre ou de gibier encore atteignables par les postes de
## nourriture decides (chantiers compris), toutes natures confondues : c'est
## le stock que ces postes ont encore sous la main.
static func food_ground_left(state: GameState) -> int:
	var total := 0
	for building: Building in state.buildings.values():
		if FoodGrounds.post_profile(building.type) == null:
			continue
		total += FoodGrounds.ground_in_reach(state, building)
	return total


## Bois reel par tick : chaque camp de bucherons qui atteint encore un
## gisement de bois voisin donne son rendement nominal (2). Un camp dont les
## voisins sont epuises ne compte plus : le gouverneur en pose un autre.
static func wood_per_tick(state: GameState) -> int:
	var total := 0
	for building: Building in state.buildings.values():
		if wood_camp_has_wood(state, building):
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


## Eau reelle par tick : puits ou sources actifs au nominal (10 par poste).
static func water_per_tick(state: GameState) -> int:
	return _water_post_count(state, true) * Production.nominal_water_per_well(state)


## Eau visee par tick : chaque puits ou source decide (chantier compris).
static func planned_water_per_tick(state: GameState) -> int:
	return _water_post_count(state, false) * Production.nominal_water_per_well(state)


static func _water_post_count(state: GameState, active_only: bool) -> int:
	var count := 0
	for building: Building in state.buildings.values():
		if not Production.is_water_post(building.type):
			continue
		if active_only and not building.is_active():
			continue
		count += 1
	return count
