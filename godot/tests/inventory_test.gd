extends "res://tests/test_case.gd"
## Panneau Inventaire (age 1) : lecture seule du stock, des habitants actifs
## et du contenu des batiments, textes, panneau, bascule et scene reelle.


func _base_state(population: int = 4) -> GameState:
	var state := GameState.new()
	state.world = World.create({
		"seed": "inventory", "width": 8, "height": 8, "blocked_cells": [],
	})
	state.population = population
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 3, 3)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _add(state: GameState, building_id: String, type: String, x: int, y: int) -> Building:
	var building := Building.create_building(building_id, type, x, y)
	building.status = "operational"
	state.buildings[building.id] = building
	return building


func _key(code: Key, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


func test_stock_and_summary_lines() -> void:
	var state := _base_state(4)
	state.resources.food = 12
	state.resources.water = 7
	state.resources.wood = 40
	state.resources.stone = 3
	state.herbs = 5
	_add(state, Building.STARTING_DEPOT_ID, "depot", 3, 4)
	_add(state, "building-1", "residence", 2, 3)
	var source := _add(state, "building-2", "waterSource", 4, 3)
	source.staffed = true
	var stock := ColonyInventory.stock(state)
	equal(int(stock["food"]), 12, "nourriture")
	equal(int(stock["food_capacity"]), 600, "plafond nourriture de base")
	equal(int(stock["water"]), 7, "eau")
	equal(int(stock["water_capacity"]), 600, "plafond eau de base")
	equal(int(stock["wood"]), 40, "bois")
	equal(int(stock["stone"]), 3, "pierre")
	equal(int(stock["material_capacity"]), 300, "plafond materiaux avec un depot")
	equal(int(stock["herbs"]), 5, "herbes")
	equal(
		InventoryCopy.stock_line(state),
		"Stock : nourriture 12/600 · eau 7/600 · bois 40/300 · pierre 3/300 · herbes 5",
		"ligne de stock",
	)
	var summary := ColonyInventory.summary(state)
	equal(int(summary["population"]), 4, "population")
	equal(int(summary["beds"]), 4, "lits de la maison")
	equal(int(summary["workers"]), 1, "poste tenu de la source")
	equal(int(summary["manoeuvres"]), 0, "aucun chantier")
	equal(int(summary["heating_carriers"]), 0, "aucun porteur de chauffage")
	equal(
		InventoryCopy.summary_line(state),
		"Habitants : 4 · lits : 4 · postes tenus : 1 · manœuvres : 0 · chauffage : 0",
		"ligne de resume",
	)


func _cycle(id: String, job: String, kind: String, phase: String, load: int) -> WorkCycles.Cycle:
	var cycle := WorkCycles.Cycle.new()
	cycle.building_id = id
	cycle.job_type = job
	cycle.kind = kind
	cycle.phase = phase
	cycle.load = load
	cycle.capacity = 20
	return cycle


func test_villager_lines_show_loads_and_roles() -> void:
	var state := _base_state(4)
	var food := _cycle("a-hut", "gatheringHut", "food", WorkCycles.PHASE_HARVEST, 3)
	food.carry_food = 2
	food.carry_herbs = 1
	state.worker_cycles[food.building_id] = food
	var wood := _cycle("b-camp", "lumberCamp", "wood", WorkCycles.PHASE_TO_WORK, 0)
	state.worker_cycles[wood.building_id] = wood
	var water := _cycle("c-source", "waterSource", "water", WorkCycles.PHASE_RETURN, 20)
	water.delivery = true
	state.worker_cycles[water.building_id] = water
	state.site_materials_carried = true
	state.resources.wood = 0
	var carried := Building.create_building("building-1", "residence", 4, 4)
	carried.status = "underConstruction"
	carried.materials_taken = true
	carried.travel_ticks_left = 2
	state.buildings[carried.id] = carried
	var waiting := Building.create_building("building-2", "residence", 2, 4)
	waiting.status = "underConstruction"
	state.buildings[waiting.id] = waiting
	var rows := ColonyInventory.villagers(state)
	var lines: Array[String] = []
	for row in rows:
		lines.append(InventoryCopy.villager_line(row))
	same_check(
		lines.slice(0, 3),
		[
			"Cueilleur — récolte · 2 nourriture + 1 herbe",
			"Bûcheron — va au gisement · sac vide",
			"Porteur d'eau — rentre au Centre · 20/20 eau",
		] as Array[String],
		"une ligne par cycle, charge lisible",
	)
	check(
		lines.has("Manœuvre — porte une charge de bois vers Maison (4,4)"),
		"manoeuvre qui porte : %s" % str(lines),
	)
	check(
		lines.has("Manœuvre — attend des matériaux pour Maison (2,4)"),
		"manoeuvre qui attend",
	)


func test_villager_lines_show_heating_and_shipments() -> void:
	var state := _base_state(4)
	var house := _add(state, "building-3", "residence", 2, 3)
	house.wood = 0
	state.tick = 60
	state.resources.wood = 10
	var shipment := GoodsShipment.new()
	shipment.kind = "water"
	shipment.amount = 10
	shipment.x = 4
	shipment.y = 3
	shipment.ticks_left = 2
	state.shipments.append(shipment)
	var lines: Array[String] = []
	for row in ColonyInventory.villagers(state):
		lines.append(InventoryCopy.villager_line(row))
	check(lines.has("Chauffage : 1 porteur de bois vers les maisons"), "chauffage")
	check(
		lines.has("Colis (4,3) — 10 eau vers le Centre (2 ticks restants)"),
		"colis en route",
	)


func test_building_lines_show_contents_and_status() -> void:
	var state := _base_state(5)
	state.resources.wood = 5
	state.herbs = 1
	var house := _add(state, "building-1", "residence", 2, 3)
	house.wood = 3
	_add(state, Building.STARTING_DEPOT_ID, "depot", 4, 3)
	var fire := _add(state, "building-2", "campfire", 3, 2)
	fire.wood = 5
	_add(state, "building-3", "healer", 2, 2)
	var site := Building.create_building("building-4", "residence", 5, 3)
	site.status = "underConstruction"
	site.construction_ticks_left = 2
	state.buildings[site.id] = site
	var rows := ColonyInventory.buildings(state)
	var ids: Array[String] = []
	for row in rows:
		ids.append(str(row["id"]))
	same_check(
		ids,
		["building-3", "building-2", "building-1", Building.COLONY_CENTER_ID,
			Building.STARTING_DEPOT_ID, "building-4"] as Array[String],
		"ordre canonique des cases",
	)
	var lines: Array[String] = []
	for row in rows:
		lines.append(InventoryCopy.building_line(state, row))
	same_check(
		lines,
		[
			"Cabane de guérisseur (2,2) — soigne avec 1 herbe (+6)",
			"Feu de camp (3,2) — allumé",
			"Maison (2,3) — palier 1 · 4 lits · coffre 3/32 bois",
			"Centre de colonie (3,3) — opérationnel",
			"Dépôt (4,3) — opérationnel",
			"Maison (5,3) — En construction (2 ticks restants)",
		] as Array[String],
		"lignes des batiments",
	)
	state.resources.wood = 0
	fire.wood = 0
	state.herbs = 0
	house.active = false
	rows = ColonyInventory.buildings(state)
	var changed: Array[String] = []
	for row in rows:
		changed.append(InventoryCopy.building_line(state, row))
	check(changed.has("Feu de camp (3,2) — éteint"), "feu eteint sans bois")
	check(changed.has("Cabane de guérisseur (2,2) — attend des herbes"), "guerisseur")
	check(
		changed.has("Maison (2,3) — arrêté · palier 1 · 4 lits · coffre 3/32 bois"),
		"maison arretee",
	)


func test_inventory_panel_fills_and_toggles() -> void:
	var state := _base_state(2)
	_add(state, "building-1", "residence", 2, 3)
	var shipment := GoodsShipment.new()
	shipment.kind = "food"
	shipment.amount = 4
	shipment.x = 4
	shipment.y = 3
	shipment.ticks_left = 1
	state.shipments.append(shipment)
	var panel := InventoryPanel.new()
	panel.setup()
	panel.set_state(state)
	check(panel.stock_label.text.begins_with("Stock : "), "ligne de stock remplie")
	check(panel.summary_label.text.begins_with("Habitants : 2"), "resume rempli")
	equal(panel.villager_lines.size(), 1, "une ligne d'habitant")
	equal(panel.building_lines.size(), 2, "deux batiments")
	equal(panel.villager_section.get_child_count(), 1, "un libelle habitant")
	equal(panel.building_section.get_child_count(), 2, "deux libelles batiment")
	panel.set_state(GameState.new())
	same_check(
		panel.villager_lines,
		[InventoryCopy.EMPTY_VILLAGERS] as Array[String],
		"etat vide : invite habitants",
	)
	same_check(
		panel.building_lines,
		[InventoryCopy.EMPTY_BUILDINGS] as Array[String],
		"etat vide : invite batiments",
	)
	panel.free()
	var toolbar := Toolbar.new()
	toolbar.setup()
	toolbar.set_resources(state)
	check(toolbar.inventory_button != null, "bouton inventaire present")
	check(not toolbar.inventory_open, "inventaire ferme au depart")
	check(not toolbar.inventory_panel.visible, "panneau cache au depart")
	var key := _key(KEY_I)
	check(Toolbar.is_inventory_key(key), "touche I reconnue")
	check(not Toolbar.is_inventory_key(_key(KEY_P)), "touche P non reconnue")
	check(not Toolbar.is_inventory_key(_key(KEY_I, true, true)), "repetition refusee")
	check(not Toolbar.is_inventory_key(_key(KEY_I, false)), "relachement refuse")
	toolbar._unhandled_key_input(key)
	check(toolbar.inventory_open, "touche I ouvre l'inventaire")
	check(toolbar.inventory_panel.visible, "panneau visible apres I")
	check(toolbar.inventory_button.button_pressed, "bouton allume apres I")
	equal(toolbar.inventory_panel.building_lines.size(), 2, "lignes remplies a l'ouverture")
	toolbar._unhandled_key_input(key)
	check(not toolbar.inventory_open, "seconde touche I ferme")
	check(not toolbar.inventory_panel.visible, "panneau cache apres I")
	toolbar.inventory_button.pressed.emit()
	check(toolbar.inventory_open, "le bouton ouvre l'inventaire")
	equal(toolbar.inventory_panel.villager_lines.size(), 1, "lignes remplie par le bouton")
	toolbar.free()


func test_scene_inventory_shows_opening_villagers_and_buildings() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	check(scene.toolbar.inventory_panel != null, "panneau inventaire dans la scene")
	scene._handle_key(_key(KEY_G))
	scene.clock.set_speed(4)
	scene._advance_time(10.0)
	scene.toolbar.toggle_inventory()
	scene._refresh_info()
	check(scene.toolbar.inventory_open, "inventaire ouvert dans la scene")
	check(scene.toolbar.inventory_panel.visible, "panneau visible dans la scene")
	var panel: InventoryPanel = scene.toolbar.inventory_panel
	check(panel.stock_label.text.begins_with("Stock : "), "stock affiche")
	var population := "Habitants : %d" % scene.state.population
	check(panel.summary_label.text.begins_with(population), "population affichee")
	check(panel.villager_lines.size() >= 1, "habitants actifs listes")
	var has_carrier := not (
		panel.villager_lines.size() == 1 and panel.villager_lines[0] == InventoryCopy.EMPTY_VILLAGERS
	)
	check(has_carrier, "au moins un porteur actif apres 20 ticks")
	var buildings := "\n".join(panel.building_lines)
	check(buildings.contains("Centre de colonie"), "Centre liste")
	check(buildings.contains("Dépôt"), "depot liste")
	scene.toolbar.toggle_inventory()
	check(not scene.toolbar.inventory_panel.visible, "panneau referme")
	scene.free()
