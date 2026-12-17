class_name GovernorScore
extends RefCounted
## Choix adaptatif du gouverneur, age 1 : chaque tour, un score par batiment
## posable lu dans l'etat reel (manques, stock de bois, pierre, mains libres).
## Aucun scenario fixe, aucun tirage : le meilleur score gagne, egalite gardee
## par l'ordre du catalogue.

## Stock de bois sous lequel une source de bois devient urgente.
const WOOD_RESERVE := 18
## Stock de bois sous lequel un second camp de bucherons devient utile.
const WOOD_SECOND_CAMP := 24
## Plafond de camps de bucherons decides par le gouverneur.
const MAX_LUMBER_CAMPS := 2
## Terre a portee visee par personne (renouvellement d'une cueillette).
const FOOD_GROUND_PER_PERSON := 10
## Surplus de nourriture tolere avant de renouveler un poste de cueillette.
const FOOD_SURPLUS_SLACK := 4
## Action rendue au joueur pour chaque type pose.
const ACTIONS := {
	"gatheringHut": "food", "huntingCamp": "food", "well": "water",
	"waterSource": "water", "residence": "housing", "quarry": "stone",
	"lumberCamp": "wood", "campfire": "fire", "healer": "healer",
}
## Types que le gouverneur ne pose pas (Centre, depot de depart).
const SKIPPED := ["colonyCenter", "depot"]


## Un choix : action, type, case et score.
class Choice:
	extends RefCounted

	var action := ""
	var type := ""
	var site: SiteFinder.Site
	var score := 0
	## Non vide pour abandonner un poste mort (gisement ou terre epuises).
	var abandon_id := ""
	var cell := Vector2i(-1, -1)


## Ce que l'etat dit des manques a combler.
class Gaps:
	extends RefCounted

	var target := 0
	## Population visee pour la nourriture : une tete d'avance, la part
	## d'herbes rares etant deja retiree par `Gathering.expected_food`.
	var food_target := 0
	var food_gap := 0
	var water_gap := 0
	var bed_gap := 0
	var renew_food := false
	var wood_low := false
	var basics_ok := false
	var housing_room := false


## Meilleur batiment a poser, ou null si rien ne manque.
static func choose(state: GameState, max_population: int) -> Choice:
	var needs := _read_needs(state, max_population)
	var cleanup := _cleanup(state, needs)
	if cleanup != null:
		return cleanup
	var best: Choice = null
	for type in BuildingCatalog.age_one_tools():
		if SKIPPED.has(type) or not _has_hands(state, type):
			continue
		var score := _score(state, type, needs)
		if score <= 0:
			continue
		var site := SiteFinder.find(state, type)
		if site == null:
			continue
		if best == null or score > best.score:
			best = Choice.new()
			best.action = str(ACTIONS.get(type, type))
			best.type = type
			best.site = site
			best.score = score
	return best


static func _read_needs(state: GameState, max_population: int) -> Gaps:
	var needs := Gaps.new()
	needs.target = maxi(state.population, mini(state.population + 1, max_population))
	var beds := ColonyReads.planned_beds(state)
	var per_house := _beds_per_house(state)
	needs.housing_room = beds + per_house <= max_population
	var next_beds := beds + (per_house if needs.housing_room else 0)
	if needs.target > next_beds:
		needs.target = state.population
	var supply := ColonyReads.food_supply_per_tick(state)
	needs.food_target = mini(state.population + 1, max_population)
	needs.food_gap = maxi(0, needs.food_target - supply)
	needs.water_gap = maxi(0, needs.target - ColonyReads.planned_water_per_tick(state))
	needs.bed_gap = maxi(0, needs.target - ColonyReads.planned_beds(state))
	needs.renew_food = (
		ColonyReads.food_ground_left(state) < state.population * FOOD_GROUND_PER_PERSON
		and state.resources.food < state.population
		and supply <= needs.food_target + FOOD_SURPLUS_SLACK
	)
	needs.wood_low = (
		state.resources.wood < WOOD_RESERVE and ColonyReads.wood_per_tick(state) <= 0
	)
	needs.basics_ok = (
		needs.food_gap == 0 and not needs.renew_food
		and needs.water_gap == 0 and needs.bed_gap == 0
	)
	return needs


static func _beds_per_house(state: GameState) -> int:
	var level := Residence.residence_level_for_age(state.age)
	var definition: Variant = ResidenceContent.level_definition(level)
	if definition == null:
		return 0
	return int((definition as Dictionary)["housing"])


## Vrai si un poste a emploi a une main libre (postes decides et porteurs de
## chauffage reserves toute l'annee compris).
static func _has_hands(state: GameState, type: String) -> bool:
	var capacity := int(BuildingCatalog.definition(type)["job_capacity"])
	if capacity <= 0:
		return true
	var planned := 0
	for building: Building in state.buildings.values():
		planned += int(BuildingCatalog.definition(building.type)["job_capacity"])
	var carriers := maxi(Heating.carrier_count(state), _carrier_reserve(state))
	return planned + capacity + carriers <= state.population


## Mains que le portage du chauffage prendra en automne : une par maison
## active (borne du bati), une part au plus de la population, comme
## `Heating.carrier_count`. Reserve toute l'annee pour ne pas remplir la
## derniere main avec un poste avant l'automne.
static func _carrier_reserve(state: GameState) -> int:
	if state.population <= 0:
		return 0
	var houses := 0
	for building: Building in state.buildings.values():
		if building.type == "residence" and building.is_active():
			houses += 1
	if houses == 0:
		return 0
	var want := ceili(float(houses) / float(HeatingContent.HOUSES_PER_CARRIER))
	var share := maxi(1, floori(float(state.population) / float(HeatingContent.POPULATION_PER_CARRIER)))
	return mini(want, share)


static func _score(state: GameState, type: String, needs: Gaps) -> int:
	match type:
		"gatheringHut", "huntingCamp":
			return _food_score(type, needs)
		"well", "waterSource":
			return 0 if needs.water_gap <= 0 else 250 + needs.water_gap * 15
		"residence":
			if needs.bed_gap <= 0 or not needs.housing_room:
				return 0
			return 200 + needs.bed_gap * 10
		"quarry":
			return _quarry_score(state, needs)
		"lumberCamp":
			return _lumber_score(state, needs)
		"campfire":
			return _campfire_score(state, needs)
		"healer":
			return _healer_score(state, needs)
	return 0


## Meme score pour la cueillette et la chasse : l'ordre du catalogue garde la
## cueillette d'abord (terre fixe et abondante) ; la chasse prend le relais
## quand plus aucune terre de cueillette n'est atteignable.
static func _food_score(type: String, needs: Gaps) -> int:
	if needs.food_gap <= 0 and not needs.renew_food:
		return 0
	var score := 300 + needs.food_gap * 15
	if needs.renew_food:
		score += 40
	return score


## La carriere n'est voulue que pour la pierre du camp de bucherons (2 pierre),
## quand le bois baisse et qu'aucun camp n'existe encore.
static func _quarry_score(state: GameState, needs: Gaps) -> int:
	if not needs.wood_low or ColonyReads.count_type(state, "quarry") > 0:
		return 0
	return 320 + (WOOD_RESERVE - state.resources.wood)


static func _lumber_score(state: GameState, needs: Gaps) -> int:
	var camps := ColonyReads.count_type(state, "lumberCamp")
	if camps >= MAX_LUMBER_CAMPS:
		return 0
	if camps == 0:
		if not needs.wood_low:
			return 0
		return 320 + (WOOD_RESERVE - state.resources.wood)
	if state.resources.wood >= WOOD_SECOND_CAMP:
		return 0
	var stone_cost := PriceContent.building_stone_cost("lumberCamp", state.age)
	if state.resources.stone < stone_cost:
		return 0
	return 60 + (WOOD_SECOND_CAMP - state.resources.wood)


## Le feu attend que nourriture, eau et toit soient couverts et que le bois
## ne soit plus a sec.
static func _campfire_score(state: GameState, needs: Gaps) -> int:
	if not needs.basics_ok or needs.wood_low or state.resources.wood < 4:
		return 0
	if ColonyReads.count_type(state, "campfire") > 0:
		return 0
	return 100


## Le guerisseur vient apres le feu : un seul, quand les besoins de base sont
## couverts, qu'une cueillette active existe et que la bourse peut payer.
static func _healer_score(state: GameState, needs: Gaps) -> int:
	if ColonyReads.count_type(state, "healer") > 0:
		return 0
	if ColonyReads.count_active(state, "gatheringHut") <= 0 or not needs.basics_ok:
		return 0
	var material := PriceContent.building_material_cost("healer", state.age)
	if state.resources.wood < int(material["wood"]):
		return 0
	if state.resources.stone < PriceContent.building_stone_cost("healer", state.age):
		return 0
	return 90


## Un poste de nourriture operationnel dont la terre ou le gibier a porte est
## epuise ne produit plus : il rend sa main avant d'en poser un autre.
static func _cleanup(state: GameState, needs: Gaps) -> Choice:
	if needs.food_gap > 0 or needs.renew_food:
		var dead := _dead_food_post(state)
		if dead != null:
			return _abandon(dead)
	if needs.wood_low:
		var dead_camp := _dead_lumber_camp(state)
		if dead_camp != null:
			return _abandon(dead_camp)
	return null


static func _dead_food_post(state: GameState) -> Building:
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var building: Building = state.buildings[id]
		if building.status != "operational":
			continue
		var profile := FoodGrounds.post_profile(building.type)
		if profile == null:
			continue
		# Un poste dont la portee garde moins d'une recolte du mode courant ne
		# peut plus alimenter le village : on le rend avant qu'il ne s'epuise.
		if FoodGrounds.ground_in_reach(state, building) <= WorkStock.rate_per_tick(state, building.type):
			return building
	return null


static func _dead_lumber_camp(state: GameState) -> Building:
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var building: Building = state.buildings[id]
		if building.status != "operational" or building.type != "lumberCamp":
			continue
		if not ColonyReads.wood_camp_has_wood(state, building):
			return building
	return null


static func _abandon(building: Building) -> Choice:
	var choice := Choice.new()
	choice.action = "abandon"
	choice.type = building.type
	choice.cell = Vector2i(building.x, building.y)
	choice.abandon_id = building.id
	choice.score = 1000
	return choice
