extends "res://tests/test_case.gd"
## Source d'eau naturelle, age 1 (mecanique Godot) : elle remplace le puits
## dans les outils du joueur et les choix du gouverneur, tout en gardant le
## puits TS lisible pour les oracles et les anciennes parties.

func _base_state(seed: String = "source") -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": seed, "width": 8, "height": 8, "blocked_cells": []})
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _water(state: GameState, id: String, type: String, x: int, y: int) -> Building:
	var post := Building.create_building(id, type, x, y)
	post.status = "operational"
	post.staffed = true
	state.buildings[post.id] = post
	return post


func test_catalog_replaces_well_with_water_source() -> void:
	var tools := Toolbar.building_tools()
	equal(tools.size(), 9, "toujours neuf outils")
	equal(tools[3], "waterSource", "la source d'eau prend la place du puits")
	check(not tools.has("well"), "le puits n'est plus un outil du joueur")
	check(BuildingCatalog.has_type("well"), "le puits TS reste connu du catalogue")
	var definition: Dictionary = BuildingCatalog.definition("waterSource")
	equal(definition["display_name"], "Source d'eau", "nom affiche")
	equal(definition["wood_cost"], 2, "cout en bois")
	equal(definition["stone_cost"], 0, "aucune pierre")
	equal(definition["construction_ticks"], 1, "un tick de chantier")
	equal(definition["job_capacity"], 1, "un emploi")
	same_check(
		PriceContent.building_material_cost("waterSource", 1),
		{"wood": 2, "planks": 0},
		"prix en materiaux a l'age 1",
	)
	equal(PriceContent.building_stone_cost("waterSource", 1), 0, "prix en pierre nul")
	equal(ActionCopy.price_label("waterSource"), "2 bois", "etiquette de prix")
	equal(ActionCopy.placed_line("waterSource"), "Pose reussie : Source d'eau.", "ligne de pose")
	check(ActionCopy.tool_line("waterSource").contains("Source d'eau"), "aide avec le nom")


func test_water_source_placement_produces_water() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	var cell := CellPicker.NO_CELL
	for radius in range(1, 4):
		for candidate in Cells.diamond_cells(center.x, center.y, radius):
			if cell == CellPicker.NO_CELL:
				var valid := bool(
					Placement.validate_placement(state, "waterSource", candidate.x, candidate.y)["ok"]
				)
				if valid:
					cell = candidate
	check(cell != CellPicker.NO_CELL, "case libre pour une source d'eau")
	if cell == CellPicker.NO_CELL:
		return
	var placed := Commands.place_building(state, "waterSource", cell.x, cell.y)
	check(bool(placed["ok"]), "source posee : %s" % str(placed.get("reason", "")))
	equal(state.resources.wood, 30, "materiaux pas encore debites a la pose")
	var source: Building = state.buildings.get("building-1")
	check(source != null and source.type == "waterSource", "batiment source cree")
	if source == null:
		return
	check(source.status == "underConstruction", "la source commence en chantier")
	equal(source.construction_ticks_left, 2, "un tick de chantier plus le portage")
	equal(InfoCopy.building_title(source), "Source d'eau — en chantier", "titre en chantier")
	Simulation.step_ticks(state, 8)
	equal(state.resources.wood, 28, "prix de la source debite a la prise")
	equal(source.status, "operational", "source operationnelle")
	check(source.staffed, "source dotee")
	equal(InfoCopy.building_title(source), "Source d'eau — opérationnel", "titre operationnel")
	check(state.resources.water > 0, "la source produit de l'eau")
	equal(ColonyReads.count_type(state, "waterSource"), 1, "source comptee")
	equal(ColonyReads.planned_water_per_tick(state), 10, "eau visee par source")
	equal(ColonyReads.water_per_tick(state), 10, "source active : 10 eau par tick")


func test_water_source_and_legacy_well_both_produce() -> void:
	var state := _base_state("source-mix")
	var source := _water(state, "source-1", "waterSource", 5, 4)
	var well := _water(state, "well-1", "well", 3, 4)
	equal(Production.is_water_post(source.type), true, "source reconnue comme poste d'eau")
	equal(Production.is_water_post(well.type), true, "puits reconnu comme poste d'eau")
	equal(Production.water_production_per_tick(state), 20, "deux postes : 20 eau attendue")
	Production.produce_water(state)
	equal(state.resources.water, 20, "source et puits livrent chacun 10 eau")
	equal(state.shipments.size(), 0, "postes voisins : livraison directe")
	equal(ColonyReads.planned_water_per_tick(state), 20, "lecture des deux postes")
	equal(ColonyReads.water_per_tick(state), 20, "eau reelle des deux postes")


func test_water_source_is_staffed_before_other_jobs_and_under_reserve() -> void:
	var state := _base_state("source-jobs")
	state.population = 1
	var free: Array[Vector2i] = []
	for cell in Cells.orthogonal_neighbors(4, 4):
		if not state.world.is_blocked(cell.x, cell.y):
			free.append(cell)
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Cells.compare_cell_coords(a, b) < 0
	)
	check(free.size() >= 2, "deux voisines libres du Centre")
	if free.size() < 2:
		return
	# Le guerisseur est avant la source dans l'ordre canonique : sans priorite
	# de l'eau, il prendrait la seule main.
	var healer := Building.create_building("healer-1", "healer", free[0].x, free[0].y)
	healer.status = "operational"
	state.buildings[healer.id] = healer
	var source := Building.create_building("source-1", "waterSource", free[1].x, free[1].y)
	source.status = "operational"
	state.buildings[source.id] = source
	var decision := Jobs.staffing_decision(state)
	check(decision.assigned.has(source.id), "une main : la source passe avant le guerisseur")
	check(not decision.assigned.has(healer.id), "guerisseur sans main")
	equal(str(decision.rejected.get(healer.id, "")), "no-workers", "raison du refus")
	state.population = 8
	state.water_pressure = 100
	Jobs.update_water_reserve_latch(state)
	check(state.water_reserve_latched, "reserve hydrique engagee en pression grave")
	var reserved := Jobs.staffing_decision(state)
	check(reserved.assigned.has(source.id), "la reserve hydrique dote la source d'eau")
	state.water_pressure = 0
	Jobs.update_water_reserve_latch(state)
	check(not state.water_reserve_latched, "reserve relachee quand l'eau couvre")
