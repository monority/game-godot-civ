class_name Satisfaction
extends RefCounted
## Satisfaction et mecontentement — portage de la partie age 1 de
## `src/domain/population/satisfaction.ts`. La jauge glisse vers sa cible
## (baisse 1 point/tick, remonte 1 point/tick), avance la bande courante, et
## un colon s'en va apres 90 ticks consecutifs sous le seuil de mecontentement.
## Sans habitants ou sans Centre, la jauge ne bouge pas.


## Bande nommee sous le pourcentage, de la pire a la meilleure.
static func satisfaction_palier(percent: int, threshold: int) -> String:
	if percent >= 85:
		return "prospere"
	if percent >= 70:
		return "correct"
	if percent >= threshold:
		return "fragile"
	return "precaire"


static func _active_parks(state: GameState) -> int:
	var parks := 0
	for building: Building in state.buildings.values():
		if building.type == "park" and building.is_active():
			parks += 1
	return parks


static func _need_inputs(state: GameState, fed: int, served: int) -> Needs.Inputs:
	var inputs := Needs.Inputs.new()
	inputs.population = state.population
	inputs.fed = fed
	inputs.served = served
	inputs.beds = Population.housing_capacity(state)
	inputs.parks = _active_parks(state)
	inputs.air_ok = (
		Pollution.environmental_quality(state) >= Population.MIN_QUALITY_FOR_ADMISSION
	)
	inputs.age = state.age
	inputs.comfort_population_per_park = state.rules.needs.comfort_population_per_park
	inputs.warmth = Heating.heating_warmth(state)
	inputs.warmth_bonus = HeatingContent.HEATING_SATISFACTION_BONUS
	inputs.fire_bonus = Campfire.satisfaction_bonus(state)
	inputs.healer_bonus = Healer.satisfaction_bonus(state)
	return inputs


## Cible de la jauge pour ce tick (0-100).
static func satisfaction_percent(state: GameState, fed: int, served: int) -> int:
	return Needs.satisfaction_target(_need_inputs(state, fed, served))


## Pas de satisfaction du tick : glisse la jauge, ecrit la bande et son
## anciennete, puis applique au plus un depart. Rend le nombre de partants.
static func update_satisfaction(state: GameState, fed: int, served: int) -> int:
	var rules := state.rules.satisfaction
	var anchored := state.buildings.has(Building.COLONY_CENTER_ID)
	if state.population == 0 or not anchored:
		state.satisfaction_palier_ticks = 0
		state.mecontentement_ticks = 0
		return 0
	var previous := satisfaction_palier(state.satisfaction, rules.discontent_threshold)
	var target := satisfaction_percent(state, fed, served)
	if target < state.satisfaction:
		state.satisfaction = maxi(target, state.satisfaction - rules.decay_per_tick)
	else:
		state.satisfaction = mini(target, state.satisfaction + rules.recovery_per_tick)
	var palier := satisfaction_palier(state.satisfaction, rules.discontent_threshold)
	state.satisfaction_palier_ticks = (
		state.satisfaction_palier_ticks + 1 if palier == previous else 1
	)
	if state.satisfaction >= rules.discontent_threshold:
		state.mecontentement_ticks = 0
		return 0
	state.mecontentement_ticks = mini(
		rules.departure_ticks, state.mecontentement_ticks + 1
	)
	if state.mecontentement_ticks < rules.departure_ticks or state.population == 0:
		return 0
	state.population -= 1
	state.mecontentement_ticks = 0
	return 1
