class_name FoodGrounds
extends RefCounted
## Les terrains de nourriture — portage de `src/domain/production/foodGrounds.ts`.
## La hutte cueille la terre (`forage`), le camp de chasseurs chasse le gibier
## (`game`) : meme portee de deux cases, memes poids, sols separes.

const FOOD_PER_GATHERING_HUT_PER_TICK := 8
const FOOD_HUT_REACH := 2
const FOOD_HUT_FAR_EFFICIENCY := 0.75


## Ce qu'un poste de nourriture travaille, et a quel rythme.
class Profile:
	extends RefCounted

	var kind := "forage"
	var yield_per_tick := 0
	var reach := 0
	var far_efficiency := 0.0


## Une case atteignable par un poste et sa distance de Manhattan.
class ReachCell:
	extends RefCounted

	var x := 0
	var y := 0
	var distance := 0


## Profil d'un poste, ou `null` si le batiment ne mange pas la terre.
static func post_profile(building_type: String) -> Profile:
	if building_type != "gatheringHut" and building_type != "huntingCamp":
		return null
	var profile := Profile.new()
	profile.kind = "forage" if building_type == "gatheringHut" else "game"
	profile.yield_per_tick = (
		FOOD_PER_GATHERING_HUT_PER_TICK
		if building_type == "gatheringHut"
		else GatheringContent.FOOD_PER_HUNTING_CAMP_PER_TICK
	)
	profile.reach = FOOD_HUT_REACH
	profile.far_efficiency = FOOD_HUT_FAR_EFFICIENCY
	return profile


## Nature d'un terrain ; l'absence vaut cueillette.
static func ground_kind(deposit: Deposit) -> String:
	if deposit.kind == "":
		return "forage"
	return deposit.kind


## Cases atteignables par un poste : les plus proches d'abord, ordre canonique
## dans un meme anneau.
static func post_reach_cells(x: int, y: int, reach: int) -> Array[ReachCell]:
	var cells: Array[ReachCell] = []
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var distance: int = absi(dx) + absi(dy)
			if distance == 0 or distance > reach:
				continue
			var cell := ReachCell.new()
			cell.x = x + dx
			cell.y = y + dy
			cell.distance = distance
			cells.append(cell)
	cells.sort_custom(func(a: ReachCell, b: ReachCell) -> bool:
		if a.distance != b.distance:
			return a.distance < b.distance
		return Cells.compare_cell_coords(Vector2i(a.x, a.y), Vector2i(b.x, b.y)) < 0
	)
	return cells


## Unites encore au sol dans la portee du poste, meme nature que lui.
static func ground_in_reach(state: GameState, building: Building) -> int:
	var profile := post_profile(building.type)
	if profile == null:
		return 0
	var total := 0
	for cell in post_reach_cells(building.x, building.y, profile.reach):
		var deposit: Deposit = state.food_deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit == null or ground_kind(deposit) != profile.kind:
			continue
		total += deposit.remaining
	return total
