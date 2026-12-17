extends "res://tests/test_case.gd"
## Selection des elements de la carte (age 1) : cibles d'une case et
## revalidation, textes, jetons (habitants, ouvriers, porteurs), controleur
## et branchement de la scene.

const VIEW := Vector2(1280.0, 800.0)


func _cell_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "pick", "width": 8, "height": 8, "blocked_cells": []})
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 3, 3)
	center.status = "operational"
	state.buildings[center.id] = center
	_add_deposit(state.food_deposits, Vector2i(4, 3), 500, 800, "game")
	_add_deposit(state.food_deposits, Vector2i(5, 3), 300, 2000, "")
	_add_deposit(state.stone_deposits, Vector2i(2, 3), 100, 300, "")
	_add_deposit(state.wood_deposits, Vector2i(1, 3), 200, 400, "")
	_add_deposit(state.wood_deposits, Vector2i(4, 2), 400, 400, "")
	_add_deposit(state.wood_deposits, Vector2i(5, 2), 400, 400, "")
	return state


func _add_deposit(
	deposits: Dictionary,
	cell: Vector2i,
	remaining: int,
	capacity: int,
	kind: String,
) -> void:
	var deposit := Deposit.new()
	deposit.remaining = remaining
	deposit.capacity = capacity
	deposit.kind = kind
	var key := Cells.cell_key(cell.x, cell.y)
	if kind == "game":
		deposit.home = key
	deposits[key] = deposit


func test_inspector_targets_cell_elements_and_refresh() -> void:
	var state := _cell_state()
	var center := Inspector.target_at(state, Vector2i(3, 3))
	equal(str(center["type"]), "building", "batiment sur sa case")
	equal(str(center["id"]), Building.COLONY_CENTER_ID, "identifiant du Centre")
	var deer := Inspector.target_at(state, Vector2i(4, 3))
	equal(str(deer["type"]), "food", "gibier")
	equal(str(deer["home"]), "4,3", "aire d'origine du troupeau")
	equal(str((Inspector.target_at(state, Vector2i(5, 3)) as Dictionary)["type"]), "food", "cueillette")
	equal(str((Inspector.target_at(state, Vector2i(2, 3)) as Dictionary)["type"]), "stone", "pierre")
	equal(str((Inspector.target_at(state, Vector2i(1, 3)) as Dictionary)["type"]), "wood", "bois")
	var forest := Inspector.target_at(state, Vector2i(5, 4))
	equal(str(forest["type"]), "forest", "foret")
	equal(int(forest["zone"]), 0, "zone de foret")
	check(Inspector.target_at(state, Vector2i(0, 0)).is_empty(), "case vide : aucune cible")
	var moved := Deposit.new()
	moved.remaining = 400
	moved.capacity = 800
	moved.kind = "game"
	moved.home = "4,3"
	state.food_deposits.erase("4,3")
	state.food_deposits["4,4"] = moved
	var refreshed := Inspector.refresh_target(state, deer)
	equal(Inspector.target_cell(refreshed), Vector2i(4, 4), "troupeau suivi sur sa nouvelle case")
	moved.remaining = 0
	check(Inspector.refresh_target(state, refreshed).is_empty(), "troupeau epuise : cible retiree")
	var stone := Inspector.target_at(state, Vector2i(2, 3))
	(state.stone_deposits["2,3"] as Deposit).remaining = 0
	check(Inspector.refresh_target(state, stone).is_empty(), "pierre epuisee : cible retiree")
	var building := Inspector.target_at(state, Vector2i(3, 3))
	state.buildings.erase(Building.COLONY_CENTER_ID)
	check(Inspector.refresh_target(state, building).is_empty(), "batiment retire : cible retiree")


func test_forest_totals_and_copy_texts() -> void:
	var state := _cell_state()
	var totals := Inspector.forest_totals(state, 0)
	equal(int(totals["cells"]), 2, "deux cases de bois dans la foret")
	equal(int(totals["remaining"]), 800, "bois restant de la foret")
	equal(int(totals["capacity"]), 800, "plafond de la foret")
	var deer := Inspector.target_at(state, Vector2i(4, 3))
	equal(SelectionCopy.title(state, deer), "Troupeau de cerfs (4,3)", "titre gibier")
	equal(
		SelectionCopy.line(state, deer),
		"Gibier : 500/800 · troupeau mobile dans un rayon de 2 autour de (4,3).",
		"ligne gibier",
	)
	var bush := Inspector.target_at(state, Vector2i(5, 3))
	equal(SelectionCopy.title(state, bush), "Buisson à baies (5,3)", "titre cueillette")
	equal(SelectionCopy.line(state, bush), "Cueillette : 300/2000 · repousse sur place.", "ligne cueillette")
	var stone := Inspector.target_at(state, Vector2i(2, 3))
	equal(SelectionCopy.title(state, stone), "Gisement de pierre (2,3)", "titre pierre")
	equal(
		SelectionCopy.line(state, stone),
		"Pierre : 100/300 · extrait par les carrières voisines.",
		"ligne pierre",
	)
	var wood := Inspector.target_at(state, Vector2i(1, 3))
	equal(SelectionCopy.title(state, wood), "Gisement de bois (1,3)", "titre bois")
	equal(
		SelectionCopy.line(state, wood),
		"Bois : 200/400 · extrait par les camps voisins.",
		"ligne bois",
	)
	var forest := Inspector.target_at(state, Vector2i(5, 4))
	equal(SelectionCopy.title(state, forest), "Forêt (5,4)", "titre foret")
	equal(SelectionCopy.line(state, forest), "Bois : 800/800 sur 2 cases.", "ligne foret")
	equal(SelectionCopy.title(state, {}), "", "cible vide : pas de titre")
	equal(SelectionCopy.line(state, {}), "", "cible vide : pas de ligne")
	var center := Inspector.target_at(state, Vector2i(3, 3))
	var building: Building = state.buildings[Building.COLONY_CENTER_ID]
	equal(
		SelectionCopy.line(state, center),
		InfoCopy.activity_line(state, building, Activity.building_activity(state, building)),
		"ligne batiment identique au panneau",
	)


func test_info_panel_accepts_any_target() -> void:
	var state := _cell_state()
	var panel := InfoPanel.new()
	panel.setup()
	panel.set_target(state, Inspector.target_at(state, Vector2i(4, 3)))
	equal(panel.building_title.text, "Troupeau de cerfs (4,3)", "titre gibier dans le panneau")
	equal(
		panel.building_line.text,
		"Gibier : 500/800 · troupeau mobile dans un rayon de 2 autour de (4,3).",
		"ligne gibier dans le panneau",
	)
	panel.set_target(state, {})
	equal(panel.building_title.text, InfoCopy.NO_BUILDING, "cible vide : invite")
	equal(panel.building_line.text, InfoCopy.SELECT_HINT, "cible vide : aide")
	panel.free()


func test_scene_selects_deer_and_clears() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	var deer_cell := Vector2i(3, 4)
	var deer := Inspector.target_at(scene.state, deer_cell)
	scene._selection.choose(scene.state, deer, scene.selection, scene.worker_view)
	scene._refresh_info()
	check(scene.selection.is_shown(), "repere affiche pour le cerf")
	equal(scene.selection.visible_cell, deer_cell, "case du cerf marquee")
	check(
		scene.toolbar.info_panel.building_title.text.begins_with("Troupeau de cerfs"),
		"titre cerf dans le panneau",
	)
	equal(scene._selection.selected_building, "", "aucun batiment pour P")
	scene._select_building("")
	check(not scene.selection.is_shown(), "selection videe")
	equal(scene.toolbar.info_panel.building_title.text, InfoCopy.NO_BUILDING, "panneau remis a l'invite")
	scene.free()
