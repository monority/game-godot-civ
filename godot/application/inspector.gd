class_name Inspector
extends RefCounted
## Selection sur la carte (age 1) : trouve le batiment pose sur une case, la
## cible d'une case (batiment, gisement, foret) ou vide, rend la case d'un
## batiment, revalide une cible quand l'etat change, et totalise le bois d'une
## foret. Lecture seule, aucune regle.

const NO_CELL := Vector2i(-1, -1)


static func building_at(state: GameState, cell: Vector2i) -> String:
	for id in state.buildings:
		var building: Building = state.buildings[id]
		if building.x == cell.x and building.y == cell.y:
			return str(id)
	return ""


static func cell_of(state: GameState, building_id: String) -> Vector2i:
	if building_id == "" or not state.buildings.has(building_id):
		return NO_CELL
	var building: Building = state.buildings[building_id]
	return Vector2i(building.x, building.y)


## Cible d'un clic sans outil sur une case : batiment, terrain de nourriture
## (gibier ou cueillette), pierre, bois, foret, ou {} si la case est vide.
static func target_at(state: GameState, cell: Vector2i) -> Dictionary:
	var building_id := building_at(state, cell)
	if building_id != "":
		return {"type": "building", "id": building_id, "cell": cell}
	if state.world == null or not state.world.in_bounds(cell.x, cell.y):
		return {}
	var key := Cells.cell_key(cell.x, cell.y)
	var food: Deposit = state.food_deposits.get(key)
	if food != null and food.remaining > 0:
		return {
			"type": "food",
			"cell": cell,
			"home": food.home if food.home != "" else key,
		}
	var stone: Deposit = state.stone_deposits.get(key)
	if stone != null and stone.remaining > 0:
		return {"type": "stone", "cell": cell}
	var wood: Deposit = state.wood_deposits.get(key)
	if wood != null and wood.remaining > 0:
		return {"type": "wood", "cell": cell}
	var zone := forest_zone_at(cell)
	if zone >= 0:
		return {"type": "forest", "cell": cell, "zone": zone}
	return {}


## Revalide une cible apres un tick : un troupeau deplace sa case (meme aire
## d'origine), un gisement epuise ou un batiment retire la cible. Les
## habitants sont valides par les jetons (`TokenPicker`).
static func refresh_target(state: GameState, target: Dictionary) -> Dictionary:
	var target_type := str(target.get("type", ""))
	if target_type == "" or target_type == "villager":
		return target
	if target_type == "building":
		return _refresh_building(state, target)
	if target_type == "food":
		return _refresh_food(state, target)
	if target_type == "stone" or target_type == "wood":
		var deposit := _deposit_of(state, target_type, target.get("cell", NO_CELL))
		return target if deposit != null and deposit.remaining > 0 else {}
	if target_type == "forest":
		var zone := forest_zone_at(target.get("cell", NO_CELL))
		return target if zone >= 0 else {}
	return target


## Case portee par une cible (batiment, gisement, foret), ou `NO_CELL`.
static func target_cell(target: Dictionary) -> Vector2i:
	return target.get("cell", NO_CELL)


## Index de la zone de foret qui contient le centre de la case, ou -1.
static func forest_zone_at(cell: Vector2i) -> int:
	var zones: Array = WorldContent.WORLD_CONFIG["forests"]
	var point := Vector2(cell.x + 0.5, cell.y + 0.5)
	for index in zones.size():
		var zone: Dictionary = zones[index]
		var dx := (point.x - float(zone["x"])) / float(zone["radius_x"])
		var dy := (point.y - float(zone["y"])) / float(zone["radius_y"])
		if dx * dx + dy * dy <= 1.0:
			return index
	return -1


## Bois restant, plafond et nombre de cases de gisement d'une foret.
static func forest_totals(state: GameState, zone_index: int) -> Dictionary:
	var totals := {"remaining": 0, "capacity": 0, "cells": 0}
	var zones: Array = WorldContent.WORLD_CONFIG["forests"]
	if zone_index < 0 or zone_index >= zones.size():
		return totals
	for key in state.wood_deposits:
		var deposit: Deposit = state.wood_deposits[key]
		if forest_zone_at(Cells.parse_cell_key(str(key))) != zone_index:
			continue
		totals["remaining"] = int(totals["remaining"]) + deposit.remaining
		totals["capacity"] = int(totals["capacity"]) + deposit.capacity
		totals["cells"] = int(totals["cells"]) + 1
	return totals


static func _refresh_building(state: GameState, target: Dictionary) -> Dictionary:
	var building_id := str(target.get("id", ""))
	if not state.buildings.has(building_id):
		return {}
	var building: Building = state.buildings[building_id]
	var next := target.duplicate()
	next["cell"] = Vector2i(building.x, building.y)
	return next


static func _refresh_food(state: GameState, target: Dictionary) -> Dictionary:
	var cell: Vector2i = target.get("cell", NO_CELL)
	var key := Cells.cell_key(cell.x, cell.y)
	var deposit: Deposit = state.food_deposits.get(key)
	if deposit != null and deposit.remaining > 0:
		return target
	var home := str(target.get("home", ""))
	if home == "":
		return {}
	for other_key in state.food_deposits:
		var other: Deposit = state.food_deposits[other_key]
		if other.kind == "game" and other.remaining > 0 and other.home == home:
			var next := target.duplicate()
			next["cell"] = Cells.parse_cell_key(str(other_key))
			return next
	return {}


static func _deposit_of(state: GameState, target_type: String, cell: Vector2i) -> Deposit:
	if cell == NO_CELL:
		return null
	var key := Cells.cell_key(cell.x, cell.y)
	if target_type == "stone":
		return state.stone_deposits.get(key)
	if target_type == "wood":
		return state.wood_deposits.get(key)
	return null
