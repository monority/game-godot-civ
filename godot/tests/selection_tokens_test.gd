extends "res://tests/test_case.gd"
## Selection des jetons visibles (age 1) : choix a l'ecran, textes des
## habitants, manoeuvres et porteurs, controleur de repere.

const VIEW := Vector2(1280.0, 800.0)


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


func _camera(state: GameState) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = 45.0
	CameraRig.for_world(state.world).apply(camera)
	return camera


func test_token_picker_selects_worker_and_copies_line() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "pick-cycle", "width": 10, "height": 10, "blocked_cells": []})
	state.population = 1
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	var camp := Building.create_building("building-1", "lumberCamp", 3, 3)
	camp.status = "operational"
	camp.staffed = true
	camp.active = true
	state.buildings[camp.id] = camp
	_add_deposit(state.wood_deposits, Vector2i(4, 3), 100, 100, "")
	for _step in 20:
		WorkCycles.advance(state)
		var cycle: WorkCycles.Cycle = state.worker_cycles.get("building-1")
		if cycle != null and cycle.phase == WorkCycles.PHASE_HARVEST and cycle.load >= 2:
			break
	var workers := WorkerView.new()
	workers.bind(state)
	equal(workers.work_cycles.worker_tokens.size(), 1, "un jeton de travail")
	var token := workers.work_cycles.worker_tokens[0]
	var target: Dictionary = token.get_meta("target")
	equal(str(target["role"]), "worker", "cible du jeton : travailleur")
	equal(str(target["key"]), "worker:building-1", "cle stable")
	var camera := _camera(state)
	var head := token.position + Vector3(0.0, TokenPicker.AIM_HEIGHT, 0.0)
	var screen := CellPicker.project_point(camera, head, VIEW)
	var picked := TokenPicker.pick_target(workers, camera, screen, VIEW)
	equal(str(picked.get("role", "")), "worker", "clic sur le jeton : travailleur")
	check(
		TokenPicker.pick_target(workers, camera, Vector2(2.0, 2.0), VIEW).is_empty(),
		"clic loin des jetons : rien",
	)
	check(
		TokenPicker.token_position(workers, "worker:building-1").is_equal_approx(token.position),
		"position du jeton retrouvee",
	)
	check(TokenPicker.token_position(workers, "absent") == TokenPicker.NO_POINT, "cle inconnue")
	equal(SelectionCopy.title(state, picked), "Habitant — Bûcheron", "titre du bucheron")
	var row := ColonyInventory.worker_row(state, "building-1")
	equal(SelectionCopy.line(state, picked), InventoryCopy.villager_line(row), "ligne du bucheron")
	camera.free()
	workers.free()


func test_token_targets_for_manoeuvre_heating_and_goods() -> void:
	var site := GameState.new()
	site.world = World.create({"seed": "pick-site", "width": 10, "height": 10, "blocked_cells": []})
	site.population = 1
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	site.buildings[center.id] = center
	var building := Building.create_building("building-1", "residence", 2, 6)
	building.status = "underConstruction"
	building.construction_ticks_left = 3
	site.buildings[building.id] = building
	var view := WorkerView.new()
	view.bind(site)
	equal(view.worker_tokens.size(), 1, "un manoeuvre visible")
	var manoeuvre: Dictionary = view.worker_tokens[0].get_meta("target")
	equal(str(manoeuvre["role"]), "manoeuvre", "role manoeuvre")
	equal(SelectionCopy.title(site, manoeuvre), "Habitant — Manœuvre", "titre manoeuvre")
	check(SelectionCopy.line(site, manoeuvre).begins_with("Manœuvre — "), "ligne manoeuvre")
	view.free()
	var autumn := GameState.new()
	autumn.world = World.create({"seed": "pick-heat", "width": 10, "height": 10, "blocked_cells": []})
	autumn.tick = 60
	autumn.population = 5
	autumn.resources.wood = 10
	var town := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	town.status = "operational"
	autumn.buildings[town.id] = town
	var house := Building.create_building("building-1", "residence", 4, 6)
	house.status = "operational"
	house.active = true
	house.wood = 0
	autumn.buildings[house.id] = house
	var shipment := GoodsShipment.new()
	shipment.kind = "water"
	shipment.amount = 10
	shipment.x = 4
	shipment.y = 6
	shipment.ticks_left = 2
	autumn.shipments.append(shipment)
	view = WorkerView.new()
	view.bind(autumn)
	equal(view.carrier_tokens.size(), 1, "un porteur de chauffage")
	var heating: Dictionary = view.carrier_tokens[0].get_meta("target")
	equal(str(heating["role"]), "heating", "role chauffage")
	equal(SelectionCopy.title(autumn, heating), "Habitant — Porteur de chauffage", "titre chauffage")
	equal(SelectionCopy.line(autumn, heating), "Porte du bois vers Maison (4,6).", "ligne chauffage")
	equal(view.goods_tokens.size(), 1, "un porteur de colis")
	var goods: Dictionary = view.goods_tokens[0].get_meta("target")
	equal(str(goods["role"]), "goods", "role colis")
	equal(SelectionCopy.title(autumn, goods), "Habitant — Porteur", "titre porteur")
	equal(SelectionCopy.line(autumn, goods), "Porte 10 eau vers le Centre (4,6).", "ligne porteur")
	view.free()


func test_idle_villager_lines() -> void:
	var orbit := GameState.new()
	orbit.world = World.create({"seed": "pick-orbit", "width": 10, "height": 10, "blocked_cells": []})
	orbit.population = 2
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	orbit.buildings[center.id] = center
	var view := WorkerView.new()
	view.bind(orbit)
	equal(view.villager_tokens.size(), 2, "deux habitants sans poste")
	var target: Dictionary = view.villager_tokens[0].get_meta("target")
	equal(SelectionCopy.title(orbit, target), "Habitant — Sans poste", "titre habitant")
	equal(SelectionCopy.line(orbit, target), "Tourne autour du Centre (4,4).", "ligne orbite")
	view.free()
	var home := Building.create_building("building-1", "residence", 4, 6)
	home.status = "operational"
	home.active = true
	orbit.buildings[home.id] = home
	view = WorkerView.new()
	view.bind(orbit)
	target = view.villager_tokens[0].get_meta("target")
	equal(
		SelectionCopy.line(orbit, target),
		"Marche entre Maison (4,6) et le Centre (4,4).",
		"ligne trajet",
	)
	view.free()
	var fire := Building.create_building("building-2", "campfire", 3, 4)
	fire.status = "operational"
	fire.active = true
	fire.wood = Campfire.RESERVE_CAPACITY
	orbit.buildings[fire.id] = fire
	view = WorkerView.new()
	view.bind(orbit)
	target = view.villager_tokens[0].get_meta("target")
	equal(
		SelectionCopy.line(orbit, target),
		"Se rassemble autour du feu de camp (3,4).",
		"ligne feu",
	)
	view.free()


func test_selection_controller_tracks_tokens_and_cells() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "pick-control", "width": 10, "height": 10, "blocked_cells": []})
	state.population = 2
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	_add_deposit(state.food_deposits, Vector2i(7, 7), 500, 800, "game")
	var workers := WorkerView.new()
	workers.bind(state)
	var marker := SelectionView.new()
	var controller := SelectionController.new()
	controller.choose(state, Inspector.target_at(state, Vector2i(2, 2)), marker, workers)
	equal(marker.visible_cell, Vector2i(2, 2), "repere sur le batiment")
	equal(controller.selected_building, Building.COLONY_CENTER_ID, "batiment retenu pour P")
	controller.choose(state, Inspector.target_at(state, Vector2i(7, 7)), marker, workers)
	equal(marker.visible_cell, Vector2i(7, 7), "repere sur le cerf")
	equal(controller.selected_building, "", "plus de batiment retenu")
	var camera := _camera(state)
	var screen := CellPicker.project_point(camera, Vector3(7.5, 0.0, 7.5), VIEW)
	controller.choose_at(state, screen, Vector2i(7, 7), camera, VIEW, marker, workers)
	equal(str(controller.target.get("type", "")), "food", "clic au sol : gibier")
	var token := workers.villager_tokens[0]
	var head := token.position + Vector3(0.0, TokenPicker.AIM_HEIGHT, 0.0)
	var token_screen := CellPicker.project_point(camera, head, VIEW)
	var cell := CellPicker.pick_cell(camera, token_screen, VIEW, state.world)
	controller.choose_at(state, token_screen, cell, camera, VIEW, marker, workers)
	equal(str(controller.target.get("role", "")), "idle", "clic sur un habitant : jeton prioritaire")
	check(marker.is_shown(), "repere sur l'habitant")
	var node := marker.get_node("Marker") as Node3D
	var start := node.position
	workers.advance(0.5)
	controller.refresh(state, marker, workers)
	check(node.position.distance_to(start) > 0.001, "repere suit l'habitant")
	state.population = 0
	workers.sync()
	controller.refresh(state, marker, workers)
	check(controller.target.is_empty(), "habitant disparu : selection videe")
	check(not marker.is_shown(), "repere efface")
	camera.free()
	marker.free()
	workers.free()
