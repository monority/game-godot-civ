extends "res://tests/test_case.gd"
## Matériaux des chantiers portés par un manœuvre (Godot seul) : la pose ne
## débite plus, le manœuvre prend au Centre au départ, livre à l'arrivée ;
## sans le drapeau, la pose débite comme avant.

const TURNS := 400


func _state(flag: bool = true, population: int = 1) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "site-materials", "width": 10, "height": 10, "blocked_cells": []})
	state.site_materials_carried = flag
	state.population = population
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _free_cells(state: GameState, count: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(0, 10):
		for x in range(0, 10):
			if found.size() >= count:
				return found
			if state.world.is_blocked(x, y):
				continue
			var taken := false
			for building: Building in state.buildings.values():
				if building.x == x and building.y == y:
					taken = true
			if not taken:
				found.append(Vector2i(x, y))
	return found


func test_carried_materials_are_not_paid_at_placement_and_count_as_pending() -> void:
	var state := _state(true)
	state.resources.wood = 5
	state.resources.stone = 1
	var cells := _free_cells(state, 4)
	var first := Commands.place_building(state, "residence", cells[0].x, cells[0].y)
	check(bool(first["ok"]), "premiere maison posee : %s" % str(first.get("reason", "")))
	equal(state.resources.wood, 5, "bois non debite a la pose")
	var house: Building = state.buildings.get("building-1")
	check(house != null and not house.materials_taken, "materiaux pas encore pris")
	var second := Commands.place_building(state, "residence", cells[1].x, cells[1].y)
	equal(str(second["reason"]), "insufficientWood", "materiaux promis comptes")
	var camp := Commands.place_building(state, "huntingCamp", cells[2].x, cells[2].y)
	check(bool(camp["ok"]), "camp de chasseurs pose : %s" % str(camp.get("reason", "")))
	state.resources.wood = 10
	var other := Commands.place_building(state, "huntingCamp", cells[3].x, cells[3].y)
	equal(str(other["reason"]), "insufficientStone", "pierre promise comptee")
	var pending := SiteMaterials.pending_cost(state)
	equal(int(pending["wood"]), 5, "bois promis")
	equal(int(pending["stone"]), 1, "pierre promise")


func test_flag_off_keeps_payment_at_placement() -> void:
	var state := _state(false, 5)
	state.resources.wood = 30
	state.resources.stone = 5
	var placed := Commands.place_building(state, "residence", 2, 6)
	check(bool(placed["ok"]), "maison posee sans drapeau")
	equal(state.resources.wood, 27, "debit a la pose inchange")
	equal(SiteMaterials.pending_cost(state), {"wood": 0, "planks": 0, "stone": 0}, "rien de promis")
	var house: Building = state.buildings["building-1"]
	check(house.materials_taken, "paye a la pose")
	Simulation.step_ticks(state, 4)
	equal(state.resources.wood, 27, "aucun second debit")


func test_manoeuvre_takes_materials_at_departure_and_builds() -> void:
	var state := _state(true)
	state.resources.wood = 30
	var placed := Commands.place_building(state, "residence", 2, 6)
	check(bool(placed["ok"]), "maison posee avec drapeau")
	var site: Building = state.buildings["building-1"]
	equal(site.travel_ticks_left, 4, "quatre ticks de trajet")
	Simulation.step_simulation(state)
	equal(state.resources.wood, 27, "prise au depart du manoeuvre")
	equal(site.travel_ticks_left, 3, "premier tick de trajet")
	check(site.materials_taken, "materiaux pris")
	Simulation.step_ticks(state, 2)
	equal(site.travel_ticks_left, 1, "encore un tick de trajet")
	Simulation.step_simulation(state)
	equal(site.travel_ticks_left, 0, "arrive au quatrieme tick")
	equal(site.construction_ticks_left, 2, "le tick d'arrivee porte les materiaux")
	equal(state.resources.wood, 27, "bois debite une seule fois")
	Simulation.step_simulation(state)
	equal(site.status, "operational", "chantier fini au tick suivant")
	equal(state.resources.wood, 27, "bois inchange apres la pose")


func test_site_waits_without_hands_or_stock_then_leaves() -> void:
	var state := _state(true, 0)
	state.resources.wood = 3
	Commands.place_building(state, "residence", 2, 6)
	var site: Building = state.buildings["building-1"]
	Simulation.step_ticks(state, 2)
	equal(site.travel_ticks_left, 4, "sans manoeuvre : le chantier attend")
	equal(state.resources.wood, 3, "sans manoeuvre : rien n'est pris")
	state.population = 1
	state.resources.wood = 0
	Simulation.step_ticks(state, 2)
	equal(site.travel_ticks_left, 4, "stock vide : le manoeuvre attend au Centre")
	check(not site.materials_taken, "stock vide : pas de prise")
	equal(
		InfoCopy.activity_line(state, site, Activity.UNDER_CONSTRUCTION),
		"En attente de matériaux",
		"panneau : attente de materiaux",
	)
	state.resources.wood = 3
	Simulation.step_simulation(state)
	equal(state.resources.wood, 0, "prise des que le stock revient")
	equal(site.travel_ticks_left, 3, "depart au tick suivant")
	Simulation.step_ticks(state, 4)
	equal(site.status, "operational", "chantier fini une fois le stock revenu")


func test_loaded_worker_shows_pack_and_hammer_during_travel() -> void:
	var state := _state(true)
	state.resources.wood = 30
	Commands.place_building(state, "residence", 2, 6)
	var view := WorkerView.new()
	view.bind(state)
	var site: Building = state.buildings["building-1"]
	equal(
		InfoCopy.activity_line(state, site, Activity.UNDER_CONSTRUCTION),
		"Matériaux en route (4 ticks restants)",
		"panneau : materiaux en route",
	)
	equal(view.worker_tokens.size(), 1, "un ouvrier pret a partir")
	check(view.worker_tokens[0].get_node_or_null("Pack") == null, "pas encore charge")
	Simulation.step_simulation(state)
	view.sync()
	view.advance(0.01)
	var token := view.worker_tokens[0]
	equal(str(token.get_meta("kind")), "worker:wood", "ouvrier charge de bois")
	check(token.get_node_or_null("Pack") is MultiMeshInstance3D, "sac de bois visible")
	check(token.get_node_or_null("Hammer") is Node3D, "marteau toujours la")
	check(token.position.z > 2.6 and token.position.z < 6.4, "en route vers le chantier")
	Simulation.step_ticks(state, 3)
	view.sync()
	view.advance(0.01)
	var arrived := view.worker_tokens[0]
	equal(str(arrived.get_meta("kind")), "worker", "ouvrier sans sac a l'arrivee")
	check(arrived.get_node_or_null("Pack") == null, "sac retire a la livraison")
	view.free()


func test_real_opening_with_governor_carries_materials_safely() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	check(state.site_materials_carried, "drapeau vrai dans l'ouverture reelle")
	var governor := Governor.new()
	var broken := ""
	var carried := false
	for _turn in range(TURNS):
		Simulation.step_simulation(state)
		governor.play_turn(state)
		var problems := GameAudit.check(state)
		if not problems.is_empty() and broken == "":
			broken = problems[0]
		for building: Building in state.buildings.values():
			if building.type != "colonyCenter" and building.materials_taken:
				carried = true
	equal(broken, "", "audit sain sur %d ticks" % TURNS)
	check(carried, "des materiaux ont ete pris au Centre")
	check(state.resources.wood >= 0, "bois jamais negatif (%d)" % state.resources.wood)
	check(state.resources.stone >= 0, "pierre jamais negative (%d)" % state.resources.stone)
	check(state.resources.planks >= 0, "planches jamais negatives (%d)" % state.resources.planks)
	check(state.population >= 8, "population tenue (%d)" % state.population)
	check(state.satisfaction >= 50, "satisfaction tenue (%d)" % state.satisfaction)
