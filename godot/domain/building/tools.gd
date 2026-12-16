class_name Tools
extends RefCounted
## Usure des outils — portage reduit de `src/domain/building/tools.ts`.
## La facture ne commence qu'a l'age 3 (`WEAR_START_AGE`) : a l'age 1 aucun
## poste ne se repose faute d'outil. La loi garde sa forme complete pour que
## l'age 1 ne produise jamais d'autre reponse que « personne au repos ».

const WEAR_INTERVAL_TICKS := 20
const WEAR_START_AGE := 3


static func wear_active(state: GameState) -> bool:
	return state.wear_enabled and state.age >= WEAR_START_AGE


## Vrai quand ce poste se repose faute d'outil ce tick.
static func is_resting_for_tools(state: GameState, building: Building) -> bool:
	return state.resting_workplaces.get(building.id, false)


## Phase de tick, avant toute production : paie la facture d'outils et publie
## les postes au repos. Rend le nombre de postes impayes.
static func maintain_workplaces(state: GameState) -> int:
	state.resting_workplaces = {}
	if not wear_active(state):
		return 0
	if state.tick % WEAR_INTERVAL_TICKS != 0:
		return 0
	var workplaces: Array[Building] = []
	for building: Building in state.buildings.values():
		if not building.is_working():
			continue
		var definition: Dictionary = BuildingContent.DEFINITIONS[building.type]
		if int(definition["job_capacity"]) > 0:
			workplaces.append(building)
	workplaces.sort_custom(func(a: Building, b: Building) -> bool:
		return Cells.compare_cells_with_id(
			Vector2i(a.x, a.y), a.id, Vector2i(b.x, b.y), b.id
		) < 0
	)
	var unpaid := 0
	for workplace in workplaces:
		if state.resources.deduct_tools(1) == 0:
			state.resting_workplaces[workplace.id] = true
			unpaid += 1
	return unpaid
