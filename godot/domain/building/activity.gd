class_name Activity
extends RefCounted
## Pourquoi ce batiment produit-il, ou non — portage de
## `src/domain/building/activity.ts`. Une seule reponse, lue par le panneau,
## tiree de la decision de dotation (`Jobs.staffing_decision`) et de la borne
## haute de l'extraction : aucune seconde regle d'interface.

const OPERATIONAL := "operational"
const NO_WORKERS := "no_workers"
const INSUFFICIENT_INPUT := "insufficient_input"
const DISCONNECTED := "disconnected"
const INACTIVE := "inactive"
const UNDER_CONSTRUCTION := "under_construction"
const NO_TOOLS := "no_tools"


## Verdict du tick pour un batiment. `decision` peut etre passee pour partager
## la meme dotation entre plusieurs lectures.
static func building_activity(
	state: GameState,
	building: Building,
	decision: Jobs.Decision = null,
) -> String:
	if building.status != "operational":
		return UNDER_CONSTRUCTION
	if not building.active:
		return INACTIVE
	var access := JobsAccess.village_access_cells(state)
	if not Network.is_adjacent_to_cells(access, building.x, building.y):
		return DISCONNECTED
	var resolved := decision if decision != null else Jobs.staffing_decision(state)
	if str(resolved.rejected.get(building.id, "")) == "no-input":
		return INSUFFICIENT_INPUT
	if not resolved.assigned.has(building.id):
		return NO_WORKERS
	if Tools.is_resting_for_tools(state, building):
		return NO_TOOLS
	if FoodGrounds.post_profile(building.type) != null and FoodGrounds.ground_in_reach(state, building) <= 0:
		return INSUFFICIENT_INPUT
	if building.type == "lumberCamp" or building.type == "quarry":
		if _projected_remaining(state, building) <= 0:
			return INSUFFICIENT_INPUT
	return OPERATIONAL


## Borne haute de l'extraction d'un camp ou d'une carriere, zero si le
## gisement atteint est vide.
static func _projected_remaining(state: GameState, building: Building) -> int:
	var map := Logistics.build_map(state)
	if building.type == "lumberCamp":
		return Extraction.projected_extraction(
			state,
			building,
			state.wood_deposits,
			Extraction.WOOD_PER_LUMBER_CAMP_PER_TICK,
			map,
		)
	return Extraction.projected_extraction(
		state,
		building,
		state.stone_deposits,
		Extraction.stone_per_quarry(state),
		map,
	)
