extends "res://tests/test_case.gd"
## Ouvriers et porteurs visibles : un jeton par chantier tenu par un manoeuvre,
## un porteur par porteur de bois en automne, animation et mise a jour.

func _site_state(population: int = 1) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "workers", "width": 8, "height": 8, "blocked_cells": []})
	state.population = population
	for item in [["building-1", "residence", 2, 2], ["building-2", "well", 4, 4]]:
		var site := Building.create_building(item[0], item[1], item[2], item[3])
		site.status = "underConstruction"
		site.construction_ticks_left = 3
		state.buildings[site.id] = site
	return state


func _carrier_state(tick: int = 60) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "carriers", "width": 8, "height": 8, "blocked_cells": []})
	state.tick = tick
	state.population = 5
	state.resources.wood = 10
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var house := Building.create_building("building-1", "residence", 4, 6)
	house.status = "operational"
	house.active = true
	house.wood = 0
	state.buildings[house.id] = house
	return state


func test_worker_stays_on_manned_site_and_swings_hammer() -> void:
	var state := _site_state()
	var view := WorkerView.new()
	view.bind(state)
	equal(view.worker_tokens.size(), 1, "un ouvrier pour le premier chantier")
	equal(view.carrier_tokens.size(), 0, "aucun porteur sans automne")
	var token := view.worker_tokens[0]
	var offset := Vector2(token.position.x - 2.5, token.position.z - 2.5).length()
	check(absf(offset - 0.36) < 0.01, "ouvrier au bord de la case du chantier")
	check(token.get_node_or_null("Helmet") is MultiMeshInstance3D, "casque present")
	check(token.get_node_or_null("Hammer") is Node3D, "marteau present")
	var hammer := token.get_node_or_null("Hammer") as Node3D
	var first := hammer.rotation.x
	view.advance(0.1)
	var second := hammer.rotation.x
	check(absf(first - second) > 0.05, "le marteau bouge")
	equal(view.worker_tokens.size(), 1, "toujours un seul jeton")
	state.buildings.erase("building-1")
	view.advance(0.1)
	equal(view.worker_tokens.size(), 1, "l'ouvrier suit le chantier suivant")
	var moved := view.worker_tokens[0].position
	check(Vector2(moved.x - 4.5, moved.z - 4.5).length() < 0.5, "ouvrier sur la case (4,4)")
	state.population = 2
	state.buildings["building-1"] = Building.create_building("building-1", "residence", 2, 2)
	(state.buildings["building-1"] as Building).status = "underConstruction"
	(state.buildings["building-1"] as Building).construction_ticks_left = 3
	view.sync()
	equal(view.worker_tokens.size(), 2, "deux mains libres, deux ouvriers")
	state.buildings.clear()
	view.sync()
	equal(view.worker_tokens.size(), 0, "aucun chantier, aucun ouvrier")
	view.free()


func test_animation_scale_freezes_tokens_on_pause() -> void:
	var state := _carrier_state(60)
	var view := WorkerView.new()
	view.bind(state)
	var token := view.carrier_tokens[0]
	var start := token.position
	view.time_scale = 0.0
	view._process(1.0)
	equal(token.position, start, "pause : le porteur ne bouge plus")
	view.time_scale = 2.0
	view._process(0.5)
	check(token.position.distance_to(start) > 0.1, "2x : le porteur avance plus vite")
	view.free()


func test_carriers_walk_only_in_autumn_with_work() -> void:
	var state := _carrier_state(60)
	var view := WorkerView.new()
	view.bind(state)
	equal(Heating.carrier_count(state), 1, "un porteur en automne")
	equal(view.carrier_tokens.size(), 1, "un porteur visible")
	var token := view.carrier_tokens[0]
	check(token.get_node_or_null("Pack") is MultiMeshInstance3D, "sac de bois")
	check(token.get_node_or_null("Helmet") == null, "pas de casque")
	var start := token.position
	view.advance(0.5)
	var moved := token.position
	check(start.distance_to(moved) > 0.1, "le porteur marche")
	check(moved.x > 4.0 and moved.x < 5.0, "porteur sur l'axe du trajet")
	check(moved.z >= 4.2 and moved.z <= 6.4, "porteur entre le Centre et la maison")
	state.tick = 0
	view.sync()
	equal(view.carrier_tokens.size(), 0, "aucun porteur au printemps")
	state.tick = 60
	(state.buildings["building-1"] as Building).wood = Heating.house_chest_capacity(state)
	view.sync()
	equal(view.carrier_tokens.size(), 0, "aucun porteur quand les coffres sont pleins")
	view.free()


func test_villagers_walk_between_houses_and_center() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "villagers", "width": 8, "height": 8, "blocked_cells": []})
	state.population = 3
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var house := Building.create_building("building-1", "residence", 4, 6)
	house.status = "operational"
	house.active = true
	state.buildings[house.id] = house
	var view := WorkerView.new()
	view.bind(state)
	equal(view.villager_tokens.size(), 3, "trois habitants visibles")
	var token := view.villager_tokens[0]
	equal(str(token.get_meta("kind")), "villager", "nature habitant")
	check(token.get_node_or_null("Helmet") == null, "pas de casque")
	check(token.get_node_or_null("Pack") == null, "pas de sac")
	check(token.get_node_or_null("Body") is MultiMeshInstance3D, "corps present")
	var start := token.position
	view.advance(0.5)
	check(start.distance_to(token.position) > 0.1, "l'habitant marche")
	check(token.position.x >= 3.9 and token.position.x <= 5.3, "habitant sur l'axe du trajet")
	check(token.position.z >= 3.9 and token.position.z <= 6.6, "habitant entre maison et Centre")
	for _sample in range(12):
		view.advance(0.25)
		var under := Vector2i(floori(token.position.x), floori(token.position.z))
		check(under != Vector2i(4, 4) and under != Vector2i(4, 6), "habitant hors des batiments")
		check(state.world.in_bounds(under.x, under.y), "habitant dans la carte")
	state.population = 0
	view.sync()
	equal(view.villager_tokens.size(), 0, "aucun habitant sans population")
	state.population = 3
	var well := Building.create_building("building-2", "well", 5, 4)
	well.status = "operational"
	well.staffed = true
	state.buildings[well.id] = well
	view.sync()
	equal(view.villager_tokens.size(), 2, "le poste dote occupe un habitant")
	view.free()


func test_villagers_orbit_center_without_house() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "orbit", "width": 8, "height": 8, "blocked_cells": []})
	state.population = 5
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var view := WorkerView.new()
	view.bind(state)
	equal(view.villager_tokens.size(), WorkerView.MAX_VILLAGERS, "quatre habitants au plus")
	var token := view.villager_tokens[0]
	var offset := Vector2(token.position.x - 4.5, token.position.z - 4.5).length()
	check(offset > 0.7 and offset < 1.3, "habitant autour du Centre")
	var start := token.position
	view.advance(0.5)
	check(start.distance_to(token.position) > 0.05, "l'habitant tourne")
	view.free()


func test_main_scene_binds_worker_view() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	check(scene.worker_view is WorkerView, "WorkerView liee a la scene")
	var result := Commands.place_building(scene.state, "residence", 10, 10)
	check(bool(result["ok"]), "maison posee a cote du Centre")
	scene.worker_view.sync()
	equal(scene.worker_view.worker_tokens.size(), 1, "un ouvrier sur le chantier pose")
	scene.free()

func test_worker_walks_from_center_during_material_travel() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "travel-view", "width": 12, "height": 12, "blocked_cells": []})
	state.population = 1
	state.resources.wood = 30
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	var placed := Commands.place_building(state, "residence", 2, 6)
	check(bool(placed["ok"]), "maison posee : %s" % str(placed.get("reason", "")))
	if not bool(placed["ok"]):
		return
	var view := WorkerView.new()
	view.bind(state)
	equal(view.worker_tokens.size(), 1, "un ouvrier en route")
	var token := view.worker_tokens[0]
	var hammer := token.get_node_or_null("Hammer") as Node3D
	check(absf(token.position.x - 2.5) < 0.1 and absf(token.position.z - 2.5) < 0.1, "depart au Centre")
	equal(hammer.rotation.x, 0.0, "marteau au repos en route")
	var site: Building = state.buildings["building-1"]
	site.travel_ticks_left = 2
	view.advance(0.01)
	check(absf(token.position.z - 4.5) < 0.1, "a mi-trajet entre Centre et chantier")
	site.travel_ticks_left = 0
	view.advance(0.01)
	check(token.position.distance_to(Vector3(2.5, 0.0, 6.5)) < 0.5, "arrive au bord du chantier")
	check(absf(hammer.rotation.x) > 0.01, "le marteau reprend au chantier")
	view.free()

func test_goods_carrier_walks_to_far_well() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "goods-view", "width": 12, "height": 12, "blocked_cells": []})
	state.resources.wood = 30
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	var placed := Commands.place_building(state, "well", 2, 6)
	check(bool(placed["ok"]), "puits pose : %s" % str(placed.get("reason", "")))
	if not bool(placed["ok"]):
		return
	var well: Building = state.buildings["building-1"]
	well.status = "operational"
	well.staffed = true
	var view := WorkerView.new()
	view.bind(state)
	equal(view.carrier_tokens.size(), 0, "aucun porteur de bois au printemps")
	equal(view.goods_tokens.size(), 0, "aucun porteur sans colis en route")
	var shipment := GoodsShipment.new()
	shipment.kind = "water"
	shipment.amount = 10
	shipment.x = 2
	shipment.y = 6
	shipment.ticks_left = 2
	state.shipments.append(shipment)
	view.sync()
	view.advance(0.0)
	equal(view.goods_tokens.size(), 1, "un porteur pour un colis en route")
	var token := view.goods_tokens[0]
	check(token.get_node_or_null("Pack") is MultiMeshInstance3D, "sac d'eau")
	equal(str(token.get_meta("kind")), "water", "nature du porteur")
	var start := token.position
	view.advance(0.5)
	check(start.distance_to(token.position) > 0.1, "le porteur d'eau marche")
	state.shipments.clear()
	view.sync()
	equal(view.goods_tokens.size(), 0, "aucun porteur une fois le colis arrive")
	view.free()


func test_campfire_gathers_idle_villagers() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "fire-view", "width": 8, "height": 8, "blocked_cells": []})
	state.population = 3
	state.resources.wood = 5
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	var house := Building.create_building("building-1", "residence", 4, 6)
	house.status = "operational"
	state.buildings[house.id] = house
	var fire := Building.create_building("building-2", "campfire", 2, 4)
	fire.status = "operational"
	fire.wood = Campfire.RESERVE_CAPACITY
	state.buildings[fire.id] = fire
	var view := WorkerView.new()
	view.bind(state)
	equal(view.villager_tokens.size(), 3, "trois habitants")
	for token in view.villager_tokens:
		var offset := Vector2(token.position.x - 2.5, token.position.z - 4.5).length()
		check(offset > 0.6 and offset < 0.85, "habitant rassemble autour du feu")
	var before := view.villager_tokens[0].position
	view.advance(0.5)
	var after := view.villager_tokens[0].position
	check(Vector2(before.x - after.x, before.z - after.z).length() < 0.05, "il reste au feu")
	state.resources.wood = 0
	fire.wood = 0
	view.sync()
	view.advance(0.0)
	var token := view.villager_tokens[0]
	var offset := Vector2(token.position.x - 2.5, token.position.z - 4.5).length()
	check(offset > 1.0, "feu eteint : les habitants repartent marcher")
	view.free()
