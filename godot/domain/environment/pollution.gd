class_name Pollution
extends RefCounted
## Pollution et qualite de l'air — portage de la phase de
## `src/domain/environment/environment.ts` (nom `Pollution` : `Environment`
## est deja un type natif de Godot).
## Pollution globale 0-100 : un atelier et une carriere actifs emettent 1/tick
## (meme sans main), un parc actif en absorbe 2 et repousse le bois adjacent.
## Qualite = 100 - pollution ; sous 25, plus d'admission (sauf village vide).

const POLLUTION_MAX := 100
const MIN_QUALITY_FOR_ADMISSION := 25
const ABSORPTION_PER_PARK_PER_TICK := 2


static func environmental_quality(state: GameState) -> int:
	return POLLUTION_MAX - state.pollution


## Contribution d'un type de batiment a la pollution par tick.
static func pollution_contribution_per_tick(building_type: String) -> int:
	if building_type == "workshop" or building_type == "quarry":
		return 1
	if building_type == "park":
		return -ABSORPTION_PER_PARK_PER_TICK
	return 0


## Flux du tick (pur) : emissions et absorption des batiments actifs.
static func pollution_flows(state: GameState) -> Dictionary:
	var emissions := 0
	var absorption := 0
	for building: Building in state.buildings.values():
		if not building.is_active():
			continue
		var contribution := pollution_contribution_per_tick(building.type)
		if contribution > 0:
			emissions += contribution
		elif contribution < 0:
			absorption -= contribution
	return {"emissions": emissions, "absorption": absorption, "net": emissions - absorption}


## Phase de tick : pollution bornee, puis repousse du bois par les parcs actifs.
static func update_environment(state: GameState) -> int:
	var net := int(pollution_flows(state)["net"])
	state.pollution = mini(POLLUTION_MAX, maxi(0, state.pollution + net))
	for building: Building in state.buildings.values():
		if not building.is_active() or building.type != "park":
			continue
		Deposits.regrow_adjacent(
			state.wood_deposits,
			building.x,
			building.y,
			ForestContent.WOOD_REGROWTH_PER_PARK_PER_TICK,
		)
	return state.pollution
