extends RefCounted
## Socle de test sans addon : une suite par fichier, des methodes `test_*`,
## des assertions qui notent l'echec sans arreter le test.
## Les aides d'oracle sont partagees ici : lecture d'un JSON de
## `tests/fixtures/`, comparaison en profondeur.

var failures: Array[String] = []
var test_name := ""
var _oracles: Dictionary = {}


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append("%s : %s" % [test_name, message])


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (attendu %s, obtenu %s)" % [message, str(expected), str(actual)])


## Charge l'oracle `tests/fixtures/<name>_oracle.json` (une seule fois par suite).
func oracle(name: String) -> Dictionary:
	if not _oracles.has(name):
		var path := "res://tests/fixtures/%s_oracle.json" % name
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		check(parsed is Dictionary, "oracle %s illisible" % name)
		_oracles[name] = parsed if parsed is Dictionary else {}
	return _oracles[name]


## Compare en profondeur. Le JSON de Godot relit les nombres en flottants :
## `1 == 1.0` est accepte, un nombre a la place d'un texte ou un champ manquant
## ne l'est pas.
func same(actual: Variant, expected: Variant) -> bool:
	if actual is Dictionary and expected is Dictionary:
		if actual.size() != expected.size():
			return false
		for key in expected:
			if not actual.has(key) or not same(actual[key], expected[key]):
				return false
		return true
	if actual is Array and expected is Array:
		if actual.size() != expected.size():
			return false
		for index in actual.size():
			if not same(actual[index], expected[index]):
				return false
		return true
	return actual == expected


func same_check(actual: Variant, expected: Variant, message: String) -> void:
	check(same(actual, expected), "%s (oracle %s, obtenu %s)" % [message, str(expected), str(actual)])


## Transforme une liste de cles de cases en ensemble ("x,y" -> true).
func cell_set(keys: Array) -> Dictionary:
	var cells := {}
	for key in keys:
		cells[key] = true
	return cells


## Construit les routes d'un cas d'oracle (`[{id, cells}, ...]`).
func roads_from(items: Array) -> Dictionary:
	var roads := {}
	for item in items:
		var cells: Array[String] = []
		cells.assign(item["cells"])
		var road := Road.create(item["id"], cells)
		roads[road.id] = road
	return roads


## Construit un dictionnaire de gisements depuis `{cle: {remaining, ...}}`.
func deposits_from(items: Dictionary) -> Dictionary:
	var deposits := {}
	for key in items:
		var item: Dictionary = items[key]
		var deposit := Deposit.new()
		deposit.remaining = int(item["remaining"])
		deposit.capacity = int(item["capacity"])
		deposit.kind = str(item.get("kind", ""))
		deposit.home = str(item.get("home", ""))
		deposits[key] = deposit
	return deposits


## Forme comparable a l'oracle d'un dictionnaire de gisements.
func deposits_to_dict(deposits: Dictionary) -> Dictionary:
	var data := {}
	for key in deposits:
		data[key] = (deposits[key] as Deposit).to_dict()
	return data


## Etat d'un cas d'oracle de pose : monde et gisements depuis `config`,
## kit de depart, age, Centre (absent si `center` vaut null), stocks forces,
## routes semees (`seed-road-N`).
func state_from_case(case: Dictionary) -> GameState:
	var config: Dictionary = case["config"]
	var state := GameState.new()
	state.world = World.create({
		"seed": config["seed"],
		"width": config["width"],
		"height": config["height"],
		"blocked_cells": config.get("blocked_cells", []),
	})
	state.wood_deposits = Deposits.normalize(config.get("wood_deposits", []))
	state.stone_deposits = Deposits.normalize(config.get("stone_deposits", []))
	state.food_deposits = Deposits.normalize(config.get("food_deposits", []))
	Opening.grant_start_kit(state)
	state.age = int(case.get("age", 1))
	var center: Variant = case.get("center")
	if center is Dictionary:
		Opening.place_colony_center(state, int(center["x"]), int(center["y"]))
	var resources: Dictionary = case.get("resources", {})
	for field in ["food", "water", "money", "wood", "stone", "planks"]:
		if resources.has(field):
			state.resources.set(field, int(resources[field]))
	var roads: Array = case.get("roads", [])
	for index in roads.size():
		var road_id := "seed-road-%d" % index
		var cells: Array[String] = [str(roads[index])]
		state.roads[road_id] = Road.create(road_id, cells)
	return state


## Forme comparable a l'oracle d'un etat apres commande.
func state_snapshot(state: GameState) -> Dictionary:
	var resources := {}
	for field in ["food", "water", "money", "wood", "stone", "planks"]:
		resources[field] = state.resources.get(field)
	var buildings := {}
	for id in state.buildings:
		var building: Building = state.buildings[id]
		buildings[id] = {
			"type": building.type,
			"x": building.x,
			"y": building.y,
			"status": building.status,
			"construction_ticks_left": building.construction_ticks_left,
		}
	var roads := {}
	for id in state.roads:
		var road: Road = state.roads[id]
		roads[id] = {"cells": road.cells}
	return {
		"age": state.age,
		"resources": resources,
		"buildings": buildings,
		"roads": roads,
		"building_counter": state.building_counter,
		"road_counter": state.road_counter,
	}


## Etat d'un cas d'oracle de batiment : monde, tick, age, population, stocks
## (dont outils), routes et batiments complets (statut, actif, dote, palier,
## coffre).
func building_state_from(case: Dictionary) -> GameState:
	var config: Dictionary = case["config"]
	var state := GameState.new()
	state.world = World.create({
		"seed": config["seed"],
		"width": config["width"],
		"height": config["height"],
		"blocked_cells": config.get("blocked_cells", []),
	})
	state.tick = int(case.get("tick", 0))
	state.age = int(case.get("age", 1))
	state.population = int(case.get("population", 0))
	for field in ["food", "water", "money", "wood", "stone", "planks", "tools"]:
		state.resources.set(field, 0)
	var resources: Dictionary = case.get("resources", {})
	for field in resources:
		state.resources.set(field, int(resources[field]))
	for item in case.get("roads", []):
		var road_cells: Array[String] = []
		road_cells.assign(item["cells"])
		var road := Road.create(str(item["id"]), road_cells)
		state.roads[road.id] = road
	for item in case.get("buildings", []):
		var building := Building.create_building(
			str(item["id"]), str(item["type"]), int(item["x"]), int(item["y"])
		)
		building.status = str(item.get("status", "operational"))
		building.active = bool(item.get("active", true))
		building.staffed = bool(item.get("staffed", false))
		building.level = int(item.get("level", 1))
		building.wood = int(item.get("wood", 0))
		state.buildings[building.id] = building
	return state


## Forme comparable a l'oracle d'un etat de batiment/chauffage.
func building_state_snapshot(state: GameState) -> Dictionary:
	var resources := {}
	for field in ["food", "water", "money", "wood", "stone", "planks", "tools"]:
		resources[field] = state.resources.get(field)
	var buildings := {}
	for id in state.buildings:
		var building: Building = state.buildings[id]
		buildings[id] = {
			"type": building.type,
			"x": building.x,
			"y": building.y,
			"status": building.status,
			"active": building.active,
			"staffed": building.staffed,
			"level": building.level,
			"wood": building.wood,
		}
	var roads := {}
	for id in state.roads:
		var road: Road = state.roads[id]
		roads[id] = {"cells": road.cells}
	return {
		"tick": state.tick,
		"age": state.age,
		"population": state.population,
		"resources": resources,
		"buildings": buildings,
		"roads": roads,
	}
