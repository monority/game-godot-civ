class_name Extraction
extends RefCounted
## Extraction physique — portage de `src/domain/production/extraction.ts`.
## Un camp dote draine les gisements de bois voisins (les quatre voisines
## orthogonales), une carriere ceux de pierre ; le Centre prend une buche par
## tick, sans main. Le rendement d'un chantier passe par la logistique.

const WOOD_PER_LUMBER_CAMP_PER_TICK := 2
const STONE_PER_QUARRY_PER_TICK := 2
const WOOD_PER_COLONY_CENTER_PER_TICK := 1
const LUMBER_CAMP_REACH := 1


## Rendement d'une carriere, technologie comprise.
static func stone_per_quarry(state: GameState) -> int:
	return STONE_PER_QUARRY_PER_TICK + Progression.tech_level(state.researched_techs, "quarryStone")


## Borne haute (pure) de ce qu'un chantier pourrait prendre : part logistique
## du rendement nominal, plafonnee par les gisements qu'il atteint.
static func projected_extraction(
	state: GameState,
	building: Building,
	deposits: Dictionary,
	nominal: int,
	map: Logistics.Map = null,
) -> int:
	var share := Logistics.apply_logistics(state, building, nominal, map)
	if share <= 0:
		return 0
	var within := 0
	for cell in Cells.diamond_cells(building.x, building.y, LUMBER_CAMP_REACH):
		var deposit: Deposit = deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit != null:
			within += deposit.remaining
	return mini(share, within)


## Phase 3 : le bois (camps dotes + Centre, chacun a sa part logistique).
static func produce_wood(state: GameState) -> void:
	var map := Logistics.build_map(state)
	var sources: Array = []
	for building: Building in state.buildings.values():
		if not building.is_active():
			continue
		if (
			building.type == "lumberCamp"
			and not state.work_cycles_take_stock
			and building.staffed
			and not Tools.is_resting_for_tools(state, building)
		):
			var source := Deposits.Source.new()
			source.x = building.x
			source.y = building.y
			source.share = Logistics.apply_logistics(
				state, building, WOOD_PER_LUMBER_CAMP_PER_TICK, map
			)
			sources.append(source)
		if building.type == "colonyCenter":
			var center_source := Deposits.Source.new()
			center_source.x = building.x
			center_source.y = building.y
			center_source.share = WOOD_PER_COLONY_CENTER_PER_TICK
			sources.append(center_source)
	sources.sort_custom(func(a: Deposits.Source, b: Deposits.Source) -> bool:
		return Cells.compare_cell_coords(Vector2i(a.x, a.y), Vector2i(b.x, b.y)) < 0
	)
	var extracted := Deposits.extract_from_sources(state.wood_deposits, sources)
	state.resources.add_wood(extracted)


## Phase 3 : la pierre (carrieres dotees seulement).
static func produce_stone(state: GameState) -> void:
	if state.work_cycles_take_stock:
		return
	var map := Logistics.build_map(state)
	var sources: Array = []
	for building: Building in state.buildings.values():
		if (
			building.type == "quarry"
			and building.is_active()
			and building.staffed
			and not Tools.is_resting_for_tools(state, building)
		):
			var source := Deposits.Source.new()
			source.x = building.x
			source.y = building.y
			source.share = Logistics.apply_logistics(state, building, stone_per_quarry(state), map)
			sources.append(source)
	if sources.is_empty():
		return
	sources.sort_custom(func(a: Deposits.Source, b: Deposits.Source) -> bool:
		return Cells.compare_cell_coords(Vector2i(a.x, a.y), Vector2i(b.x, b.y)) < 0
	)
	var extracted := Deposits.extract_from_sources(state.stone_deposits, sources)
	state.resources.add_stone(extracted)
