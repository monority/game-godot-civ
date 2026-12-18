extends "res://tests/test_case.gd"
## Gouverneur de base, age 1 : audit de sante de la partie, lectures, choix
## des cases, ordre des manques et village pousse sans violation.

const GOVERNOR_TURNS := 400


func _fresh() -> GameState:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(center.x, center.y)


func _free_cell(state: GameState, type: String) -> Vector2i:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	for radius in range(1, 5):
		for cell in Cells.diamond_cells(center.x, center.y, radius):
			if bool(Placement.validate_placement(state, type, cell.x, cell.y)["ok"]):
				return cell
	return CellPicker.NO_CELL


func _lists(state: GameState, needle: String) -> bool:
	for problem in GameAudit.check(state):
		if problem.contains(needle):
			return true
	return false


func test_audit_accepts_healthy_state_and_catches_corruption() -> void:
	check(GameAudit.check(_fresh()).is_empty(), "partie neuve saine")
	var stock := _fresh()
	stock.resources.food = -3
	check(_lists(stock, "stock negatif"), "stock negatif signale")
	var people := _fresh()
	people.population = -1
	check(_lists(people, "population negative"), "population negative signalee")
	var stacked := _fresh()
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var extra := Building.create_building("extra", "residence", center.x, center.y)
	stacked.buildings[extra.id] = extra
	check(_lists(stacked, "deux batiments"), "double batiment signale")
	var roaded := _fresh()
	var cell := _free_cell(roaded, "residence")
	var road_cells: Array[String] = [Cells.cell_key(cell.x, cell.y)]
	roaded.roads["road-x"] = Road.create("road-x", road_cells)
	var on_road := Building.create_building("on-road", "residence", cell.x, cell.y)
	roaded.buildings[on_road.id] = on_road
	check(_lists(roaded, "batiment sur une route"), "batiment sur route signale")
	var mined := _fresh()
	var key: String = mined.wood_deposits.keys()[0]
	var deposit_cell := Cells.parse_cell_key(key)
	var on_deposit := Building.create_building(
		"on-deposit", "residence", deposit_cell.x, deposit_cell.y
	)
	mined.buildings[on_deposit.id] = on_deposit
	check(_lists(mined, "batiment sur un gisement"), "batiment sur gisement signale")


func test_reads_follow_the_colony() -> void:
	var state := _fresh()
	equal(ColonyReads.beds(state), 0, "aucun lit au depart")
	equal(ColonyReads.food_per_tick(state), 1, "le Centre donne 1 nourriture")
	equal(ColonyReads.food_supply_per_tick(state), 1, "aucune terre au depart")
	equal(ColonyReads.food_ground_left(state), 0, "aucune terre a portee au depart")
	equal(ColonyReads.water_per_tick(state), 0, "aucun puits au depart")
	var hut := SiteFinder.find(state, "gatheringHut")
	check(hut != null, "case de cueillette pour la lecture")
	if hut != null:
		Commands.place_building(state, "gatheringHut", hut.cell.x, hut.cell.y)
		equal(
			ColonyReads.food_supply_per_tick(state), 5,
			"hutte neuve : 4 nourriture (24 % d'herbes) + le Centre",
		)
		check(ColonyReads.food_ground_left(state) >= 8, "terre atteignable comptee")
	var well_cell := _free_cell(state, "waterSource")
	var well_ok := bool(Commands.place_building(state, "waterSource", well_cell.x, well_cell.y)["ok"])
	check(well_ok, "source d'eau posee")
	var house_cell := _free_cell(state, "residence")
	var house_ok := bool(
		Commands.place_building(state, "residence", house_cell.x, house_cell.y)["ok"]
	)
	check(house_ok, "maison posee")
	equal(ColonyReads.count_type(state, "waterSource"), 1, "source comptee chantier compris")
	equal(ColonyReads.count_active(state, "waterSource"), 0, "source pas encore active")
	equal(ColonyReads.planned_water_per_tick(state), 9, "eau visee par puits")
	equal(ColonyReads.planned_beds(state), 4, "lits vises par maison")
	Simulation.step_ticks(state, 10)
	equal(ColonyReads.count_active(state, "waterSource"), 1, "source operationnelle")
	equal(ColonyReads.water_per_tick(state), 9, "source active donne 9 eau")
	equal(ColonyReads.beds(state), 4, "maison active donne 4 lits")


func _ground_remaining(state: GameState, kind: String, cell: Vector2i) -> int:
	var total := 0
	for reach_cell in FoodGrounds.post_reach_cells(cell.x, cell.y, FoodGrounds.FOOD_HUT_REACH):
		var deposit: Deposit = state.food_deposits.get(
			Cells.cell_key(reach_cell.x, reach_cell.y)
		)
		if deposit != null and FoodGrounds.ground_kind(deposit) == kind:
			total += deposit.remaining
	return total


func _adjacent_deposit(deposits: Dictionary, cell: Vector2i) -> int:
	var total := 0
	for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
		var deposit: Deposit = deposits.get(Cells.cell_key(neighbor.x, neighbor.y))
		if deposit != null and deposit.remaining > 0:
			total += deposit.remaining
	return total


func test_site_finder_picks_reachable_deterministic_sites() -> void:
	var state := _fresh()
	state.resources.stone = 10
	var hut := SiteFinder.find(state, "gatheringHut")
	check(hut != null, "case de cueillette trouvee")
	if hut != null:
		var valid := bool(
			Placement.validate_placement(state, "gatheringHut", hut.cell.x, hut.cell.y)["ok"]
		)
		check(valid, "case de cueillette valide")
		check(_ground_remaining(state, "forage", hut.cell) > 0, "cueillette a portee")
		check(hut.road_cells.is_empty(), "cueillette pres du Centre sans route")
	var again := SiteFinder.find(state, "gatheringHut")
	check(again != null and hut != null and again.cell == hut.cell, "choix deterministe")
	var camp := SiteFinder.find(state, "huntingCamp")
	check(camp != null, "case de chasse trouvee")
	if camp != null:
		check(_ground_remaining(state, "game", camp.cell) > 0, "chasse a portee du gibier")
	var quarry := SiteFinder.find(state, "quarry")
	check(quarry != null, "case de carriere trouvee")
	if quarry != null:
		check(_adjacent_deposit(state.stone_deposits, quarry.cell) > 0, "carriere pres de la pierre")
		check(not quarry.road_cells.is_empty(), "carriere lointaine : route d'acces")
		var roads: Array[String] = []
		for cell in quarry.road_cells:
			roads.append(Cells.cell_key(cell.x, cell.y))
		check(bool(Placement.validate_roads(state, roads)["ok"]), "route d'acces valide")
		check(bool(Commands.place_roads(state, roads)["ok"]), "route d'acces posee")
		var access := JobsAccess.village_access_cells(state)
		var linked := Network.is_adjacent_to_cells(access, quarry.cell.x, quarry.cell.y)
		check(linked, "carriere reliee au reseau d'acces")
	var lumber := SiteFinder.find(state, "lumberCamp")
	check(lumber != null, "case de camp de bucherons trouvee")
	if lumber != null:
		check(_adjacent_deposit(state.wood_deposits, lumber.cell) > 0, "camp pres du bois")


func test_governor_builds_food_then_water() -> void:
	var state := _fresh()
	var governor := Governor.new()
	var first := governor.play_turn(state)
	check(bool(first["ok"]), "premier tour accepte")
	equal(str(first["action"]), "food", "premier manque : nourriture")
	equal(str(first["type"]), "gatheringHut", "premier batiment : hutte")
	equal(ColonyReads.count_type(state, "gatheringHut"), 1, "hutte posee")
	equal(state.resources.wood, 30, "materiaux de la hutte pas encore debites")
	var second := governor.play_turn(state)
	check(bool(second["ok"]), "second tour accepte")
	equal(str(second["action"]), "water", "second manque : eau")
	equal(str(second["type"]), "waterSource", "second batiment : source d'eau")
	equal(ColonyReads.count_type(state, "waterSource"), 1, "source d'eau posee")
	equal(ColonyReads.count_type(state, "well"), 0, "aucun puits pose")
	var twin := _fresh()
	var twin_result := Governor.new().play_turn(twin)
	equal(twin_result["cell"], first["cell"], "meme case sur partie neuve")
	equal(twin_result["type"], first["type"], "meme type sur partie neuve")


func test_governor_renews_food_before_ground_runs_out() -> void:
	var state := _fresh()
	var hut := SiteFinder.find(state, "gatheringHut")
	check(hut != null, "case de cueillette")
	if hut == null:
		return
	Commands.place_building(state, "gatheringHut", hut.cell.x, hut.cell.y)
	var reachable: Array[String] = []
	for cell in FoodGrounds.post_reach_cells(hut.cell.x, hut.cell.y, FoodGrounds.FOOD_HUT_REACH):
		var key := Cells.cell_key(cell.x, cell.y)
		var deposit: Deposit = state.food_deposits.get(key)
		if deposit != null and FoodGrounds.ground_kind(deposit) == "forage":
			reachable.append(key)
	for key in reachable:
		(state.food_deposits[key] as Deposit).remaining = 0
	(state.food_deposits[reachable[0]] as Deposit).remaining = 40
	check(ColonyReads.food_supply_per_tick(state) >= 5, "recolte du mode courant encore la")
	check(ColonyReads.food_ground_left(state) < state.population * 10, "reserve entamee")
	var result := Governor.new().play_turn(state)
	check(bool(result["ok"]), "tour accepte")
	equal(str(result["action"]), "food", "nouveau poste avant epuisement")
	equal(ColonyReads.count_type(state, "gatheringHut"), 2, "seconde hutte posee")
	check(result["cell"] != hut.cell, "autre case que la hutte existante")
	check(ColonyReads.food_ground_left(state) > 40, "nouvelle terre atteignable")


func test_governor_refuses_a_broken_state() -> void:
	var state := _fresh()
	state.resources.wood = -2
	var before := state.buildings.size()
	var result := Governor.new().play_turn(state)
	check(not bool(result["ok"]), "etat malade refuse")
	equal(str(result["action"]), "audit", "action audit")
	check(str(result["reason"]).contains("stock negatif"), "raison dite")
	equal(state.buildings.size(), before, "aucune pose sur etat malade")
	var runner := GovernorRunner.new()
	var line := runner.toggle(state)
	check(not runner.enabled, "gouverneur reste eteint sur etat malade")
	check(line.begins_with("Gouverneur arrete : "), "ligne d'arret d'audit")


func test_runner_stops_when_state_breaks_during_play() -> void:
	var state := _fresh()
	var runner := GovernorRunner.new()
	runner.toggle(state)
	check(runner.enabled, "gouverneur allume")
	state.resources.wood = -1
	var line := runner.step(state)
	check(not runner.enabled, "etat casse : gouverneur eteint")
	check(line.begins_with("Gouverneur arrete : "), "raison dite a l'ecran")
	equal(ColonyReads.count_type(state, "gatheringHut"), 0, "aucune pose sur etat casse")


func test_governor_action_copy_lines() -> void:
	equal(
		ActionCopy.governor_on_line(),
		"Gouverneur actif : il pose pour la colonie.",
		"ligne d'allumage",
	)
	equal(ActionCopy.governor_off_line(), "Gouverneur arrete.", "ligne d'arret")
	var result := {"type": "residence", "cell": Vector2i(3, 4)}
	equal(
		ActionCopy.governor_action_line(result),
		"Gouverneur pose : Maison (3,4).",
		"ligne d'action",
	)
	equal(
		ActionCopy.governor_audit_line("stock negatif"),
		"Gouverneur arrete : stock negatif.",
		"ligne d'audit",
	)


func test_governor_plays_a_healthy_growing_village() -> void:
	var state := _fresh()
	var governor := Governor.new()
	var broken := 0
	var first_broken := ""
	for _turn in range(GOVERNOR_TURNS):
		Simulation.step_simulation(state)
		governor.play_turn(state)
		var problems := GameAudit.check(state)
		if not problems.is_empty():
			broken += 1
			if first_broken == "":
				first_broken = problems[0]
	equal(broken, 0, "aucune violation en %d ticks : %s" % [GOVERNOR_TURNS, first_broken])
	equal(state.population, 8, "huit habitants : deux maisons de quatre lits, sans depasser 10")
	equal(ColonyReads.count_active(state, "residence"), 2, "deux maisons")
	equal(ColonyReads.count_type(state, "waterSource"), 1, "une seule source d'eau pour la porte de l'age 1")
	equal(ColonyReads.count_type(state, "well"), 0, "aucun puits pose par le gouverneur")
	# Vers 400 ticks, le village renouvelle ses deux camps epuises : ils peuvent
	# etre des chantiers ce tick-la, puis operationnels apres le trajet.
	check(ColonyReads.count_type(state, "lumberCamp") >= 1, "des camps de bucherons")
	check(ColonyReads.count_active(state, "quarry") >= 1, "au moins une carriere")
	check(ColonyReads.count_active(state, "campfire") >= 1, "un feu de camp")
	check(ColonyReads.count_active(state, "healer") >= 1, "une cabane de guerisseur")
	check(ColonyReads.food_supply_per_tick(state) >= state.population, "nourriture couverte")
	check(state.resources.food > 0, "le grenier reste garni (%d)" % state.resources.food)
	check(state.resources.water > 0, "le puits suffit (%d eau)" % state.resources.water)
	check(state.satisfaction >= 50, "satisfaction tenue (%d)" % state.satisfaction)
	Simulation.step_ticks(state, 15)
	check(ColonyReads.count_active(state, "lumberCamp") >= 1, "camp operationnel apres le trajet")
