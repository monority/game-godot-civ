class_name Placement
extends RefCounted
## Validation de pose et de route — portage de la partie age 1 de
## `src/domain/building/placement.ts`. Une validation est pure : elle lit
## l'etat et rend `{ok, reason}` (raison vide quand la pose est acceptee).
## Les codes de refus sont ceux de l'ancien code.

const PLACEMENT_REFUSALS: Array[String] = [
	"unknownBuildingType",
	"outOfBounds",
	"blockedCell",
	"occupied",
	"depositBlocked",
	"colonyCenterExists",
	"ageLocked",
	"techLocked",
	"insufficientMoney",
	"insufficientWater",
	"insufficientWood",
	"insufficientPlanks",
	"insufficientStone",
]

const ROAD_REFUSALS: Array[String] = [
	"emptyPath",
	"outOfBounds",
	"blockedCell",
	"occupied",
	"insufficientMoney",
]


static func accepted() -> Dictionary:
	return {"ok": true, "reason": ""}


static func refused(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## Valide la pose d'un batiment sur une case. Ordre des refus identique au TS :
## type inconnu, Centre deja pose, age, technologie, sol, puis bourse.
static func validate_placement(state: GameState, type: String, x: int, y: int) -> Dictionary:
	if not BuildingCatalog.has_type(type):
		return refused("unknownBuildingType")
	var definition: Dictionary = BuildingCatalog.definition(type)
	if type == "colonyCenter" and _has_type(state, "colonyCenter"):
		return refused("colonyCenterExists")
	if int(definition["required_age"]) > state.age:
		return refused("ageLocked")
	var tech := str(definition["requires_tech"])
	if tech != "" and not Progression.has_tech(state.researched_techs, tech):
		return refused("techLocked")
	var site := _site_refusal(state, x, y)
	if site != "":
		return refused(site)
	var cost := _affordability_refusal(state, type, definition)
	if cost != "":
		return refused(cost)
	return accepted()


## Valide une liste de cases de route : bornes, obstacles, occupation, puis
## le prix des cases uniques a l'age courant (nul avant l'age 3).
static func validate_roads(state: GameState, cells: Array[String]) -> Dictionary:
	if cells.is_empty():
		return refused("emptyPath")
	var occupied_roads := Road.all_road_cells(state.roads)
	var seen := {}
	for key in cells:
		if seen.has(key):
			continue
		seen[key] = true
		var cell := Cells.parse_cell_key(key)
		if state.world == null or not state.world.in_bounds(cell.x, cell.y):
			return refused("outOfBounds")
		if state.world.is_blocked(cell.x, cell.y):
			return refused("blockedCell")
		if occupied_roads.has(key) or _has_building_at(state, cell.x, cell.y):
			return refused("occupied")
	if state.resources.money < seen.size() * RoadContent.money_cost_per_cell(state.age):
		return refused("insufficientMoney")
	return accepted()


## Le sol : bornes, case bloquee, gisement (avec du stock), batiment ou route.
static func _site_refusal(state: GameState, x: int, y: int) -> String:
	if state.world == null or not state.world.in_bounds(x, y):
		return "outOfBounds"
	if state.world.is_blocked(x, y):
		return "blockedCell"
	if (
		Deposits.has_deposit_at(state.wood_deposits, x, y)
		or Deposits.has_deposit_at(state.stone_deposits, x, y)
		or Deposits.has_deposit_at(state.food_deposits, x, y)
	):
		return "depositBlocked"
	if _has_building_at(state, x, y):
		return "occupied"
	if Road.all_road_cells(state.roads).has(Cells.cell_key(x, y)):
		return "occupied"
	return ""


## La bourse : argent, eau, puis bois, planches et pierre au prix de l'age.
static func _affordability_refusal(
	state: GameState,
	type: String,
	definition: Dictionary,
) -> String:
	if state.resources.money < int(definition["money_cost"]):
		return "insufficientMoney"
	if state.resources.water < int(definition["water_cost"]):
		return "insufficientWater"
	var material := PriceContent.building_material_cost(type, state.age)
	var pending := SiteMaterials.pending_cost(state)
	if state.resources.wood - int(pending["wood"]) < int(material["wood"]):
		return "insufficientWood"
	if state.resources.planks - int(pending["planks"]) < int(material["planks"]):
		return "insufficientPlanks"
	if state.resources.stone - int(pending["stone"]) < PriceContent.building_stone_cost(type, state.age):
		return "insufficientStone"
	return ""


static func _has_type(state: GameState, type: String) -> bool:
	for building: Building in state.buildings.values():
		if building.type == type:
			return true
	return false


static func _has_building_at(state: GameState, x: int, y: int) -> bool:
	for building: Building in state.buildings.values():
		if building.x == x and building.y == y:
			return true
	return false
