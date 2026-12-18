class_name Population
extends RefCounted
## Population — portage de `src/domain/population/population.ts`.
## Admission seule : un colon arrive s'il a un lit libre, une satisfaction
## au-dessus du seuil de mecontentement, et un air respirable (sauf pour
## repeupler un village vide). Un besoin non servi ne tue plus : il fait
## baisser la jauge.

const MIN_QUALITY_FOR_ADMISSION := 25


## Couchages des batiments actifs et operationnels.
static func housing_capacity(state: GameState) -> int:
	var capacity := 0
	for building: Building in state.buildings.values():
		if building.is_active():
			capacity += Residence.housing_of(building)
	return capacity


static func _can_admit(state: GameState) -> bool:
	return (
		state.population < housing_capacity(state)
		and state.satisfaction >= state.rules.satisfaction.discontent_threshold
		and (
			state.population == 0
			or Pollution.environmental_quality(state) >= MIN_QUALITY_FOR_ADMISSION
		)
	)


## Admet au plus un colon. Rend vrai si un colon est arrive.
static func update_population(state: GameState) -> bool:
	if not _can_admit(state):
		return false
	state.population += 1
	return true
