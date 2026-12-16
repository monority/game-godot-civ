class_name GovernorScore
extends RefCounted
## Choix adaptatif du gouverneur, age 1 : chaque tour, un score par batiment
## posable lu dans l'etat reel (manques, stock de bois, pierre, mains libres).
## Aucun scenario fixe, aucun tirage : le meilleur score gagne, egalite gardee
## par l'ordre du catalogue.

## Stock de bois sous lequel une source de bois devient urgente.
const WOOD_RESERVE := 18
## Terre a portee visee par personne (renouvellement d'une cueillette).
const FOOD_GROUND_PER_PERSON := 10
## Surplus de nourriture tolere avant de renouveler un poste de cueillette.
const FOOD_SURPLUS_SLACK := 4
## Action rendue au joueur pour chaque type pose.
const ACTIONS := {
	"gatheringHut": "food", "huntingCamp": "food", "well": "water",
	"residence": "housing", "quarry": "stone", "lumberCamp": "wood",
	"campfire": "fire",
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


## Ce que l'etat dit des manques a combler.
class Gaps:
	extends RefCounted

	var target := 0
	var food_gap := 0
	var water_gap := 0
	var bed_gap := 0
	var renew_food := false
	var no_wood_camp := false
	var wood_low := false
	var basics_ok := false
	var housing_room := false


## Meilleur batiment a poser, ou null si rien ne manque.
static func choose(state: GameState, max_population: int) -> Choice:
	var needs := _read_needs(state, max_population)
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
	needs.food_gap = maxi(0, needs.target - supply)
	needs.water_gap = maxi(0, needs.target - ColonyReads.planned_water_per_tick(state))
	needs.bed_gap = maxi(0, needs.target - ColonyReads.planned_beds(state))
	needs.renew_food = (
		ColonyReads.food_ground_left(state) < state.population * FOOD_GROUND_PER_PERSON
		and supply <= needs.target + FOOD_SURPLUS_SLACK
	)
	needs.no_wood_camp = ColonyReads.count_type(state, "lumberCamp") == 0
	needs.wood_low = needs.no_wood_camp and state.resources.wood < WOOD_RESERVE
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


## Vrai si un poste a emploi a une main libre (postes decides compris).
static func _has_hands(state: GameState, type: String) -> bool:
	var capacity := int(BuildingCatalog.definition(type)["job_capacity"])
	if capacity <= 0:
		return true
	var planned := 0
	for building: Building in state.buildings.values():
		planned += int(BuildingCatalog.definition(building.type)["job_capacity"])
	return planned + capacity <= state.population


static func _score(state: GameState, type: String, needs: Gaps) -> int:
	match type:
		"gatheringHut", "huntingCamp":
			return _food_score(type, needs)
		"well":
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
	return 0


static func _food_score(type: String, needs: Gaps) -> int:
	if needs.food_gap <= 0 and not needs.renew_food:
		return 0
	var profile := FoodGrounds.post_profile(type)
	var score := 300 + needs.food_gap * 15 + profile.yield_per_tick * 2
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
	if not needs.wood_low:
		return 0
	return 320 + (WOOD_RESERVE - state.resources.wood)


## Le feu attend que nourriture, eau et toit soient couverts et que le bois
## ne soit plus a sec.
static func _campfire_score(state: GameState, needs: Gaps) -> int:
	if not needs.basics_ok or needs.wood_low or state.resources.wood < 4:
		return 0
	if ColonyReads.count_type(state, "campfire") > 0:
		return 0
	return 100
