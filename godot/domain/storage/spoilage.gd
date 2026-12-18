class_name Spoilage
extends RefCounted
## Conservation de la nourriture — portage de la phase 5a de
## `src/domain/storage/spoilage.ts`. Perte proportionnelle du grenier chaque
## tick (0,2 %, plus 0,2 % en saison maigre), la fraction non entiere est
## portee par `food_spoil_carry`. Sans habitants, le grenier ne se degrade pas.

const FOOD_SPOILAGE_RATE_PER_TICK := ConservationContent.FOOD_SPOILAGE_RATE_PER_TICK
const LEAN_SEASON_SPOILAGE_SURCHARGE := ConservationContent.LEAN_SEASON_SPOILAGE_SURCHARGE


static func lean_season_spoilage_rate() -> float:
	return FOOD_SPOILAGE_RATE_PER_TICK + LEAN_SEASON_SPOILAGE_SURCHARGE


## Taux applique ce tick (surcharge de saison maigre comprise).
static func food_spoilage_rate(tick: int) -> float:
	if Season.is_lean_season(tick):
		return lean_season_spoilage_rate()
	return FOOD_SPOILAGE_RATE_PER_TICK


## Perte d'un stock : unites entieres perdues et fraction reportee.
static func spoil_food(stock: int, carry: float, rate: float) -> Dictionary:
	var loss := maxf(0.0, float(stock)) * rate + carry
	var whole := maxi(0, floori(loss))
	return {
		"spoiled": mini(whole, maxi(0, stock)),
		"carry": loss - float(whole),
	}


## Phase 5a, apres la recolte et avant la consommation. Rend les unites perdues.
static func apply_food_spoilage(state: GameState) -> int:
	if state.population <= 0:
		return 0
	var result := spoil_food(
		state.resources.food,
		state.food_spoil_carry,
		food_spoilage_rate(state.tick),
	)
	var spoiled := int(result["spoiled"])
	state.resources.food = maxi(0, state.resources.food - spoiled)
	state.food_spoil_carry = float(result["carry"])
	return spoiled
