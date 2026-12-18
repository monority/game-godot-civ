class_name Commands
extends RefCounted
## Commandes du joueur, age 1 — portage de `placeBuilding` et `placeRoads`
## de `src/domain/simulation/commands.ts`. Une validation precede toujours la
## mutation : un refus ne modifie rien. Le prix est celui de l'age courant.


## Pose un batiment : valide, pose le Centre (gratuit, avec son depot) ou
## debite le prix puis cree `building-N` (chantier, ou operationnel si le
## catalogue ne donne aucun tick de chantier).
static func place_building(state: GameState, type: String, x: int, y: int) -> Dictionary:
	var validation := Placement.validate_placement(state, type, x, y)
	if not validation["ok"]:
		return validation
	if type == "colonyCenter":
		Opening.place_colony_center(state, x, y)
		return Placement.accepted()
	var definition: Dictionary = BuildingCatalog.definition(type)
	var material := PriceContent.building_material_cost(type, state.age)
	state.resources.deduct_money(int(definition["money_cost"]))
	state.resources.deduct_water(int(definition["water_cost"]))
	if not state.site_materials_carried:
		state.resources.deduct_wood(int(material["wood"]))
		state.resources.deduct_planks(int(material["planks"]))
		state.resources.deduct_stone(PriceContent.building_stone_cost(type, state.age))
	var id := "building-%d" % state.building_counter
	state.building_counter += 1
	var building := Building.create_building(id, type, x, y)
	building.materials_taken = not state.site_materials_carried
	var travel := ConstructionTravel.travel_ticks(state, x, y)
	if building.status == "underConstruction":
		building.travel_ticks_left = travel
	building.goods_delay_ticks = maxi(0, travel - 1)
	state.buildings[id] = building
	return Placement.accepted()


## Pose une route : valide, garde les cases uniques en ordre canonique, paie
## le prix par case de l'age courant puis cree `road-N`.
static func place_roads(state: GameState, cells: Array[String]) -> Dictionary:
	var validation := Placement.validate_roads(state, cells)
	if not validation["ok"]:
		return validation
	var unique := _unique_sorted(cells)
	state.resources.deduct_money(unique.size() * RoadContent.money_cost_per_cell(state.age))
	var id := "road-%d" % state.road_counter
	state.road_counter += 1
	state.roads[id] = Road.create(id, unique)
	return Placement.accepted()


## Bascule la priorite d'un chantier : il passe en tete de la file, ou
## revient a l'ordre des identifiants. Refus si le batiment n'existe pas ou
## n'est pas un chantier ; un refus ne modifie rien.
static func toggle_priority(state: GameState, building_id: String) -> Dictionary:
	if not state.buildings.has(building_id):
		return Placement.refused("unknownBuilding")
	var building: Building = state.buildings[building_id]
	if building.status != "underConstruction":
		return Placement.refused("notUnderConstruction")
	building.priority = not building.priority
	return {"ok": true, "reason": "", "priority": building.priority}


static func _unique_sorted(cells: Array[String]) -> Array[String]:
	var seen := {}
	var unique: Array[String] = []
	for key in cells:
		if seen.has(key):
			continue
		seen[key] = true
		unique.append(key)
	return Cells.sorted_cell_keys(unique)
