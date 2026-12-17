extends "res://tests/test_case.gd"
## Gouverneur adaptatif, age 1 : il lit l'etat de depart (puits ou feu deja
## la, bois abondant, aucune main) et ne pose que ce qui manque vraiment.

func _fresh() -> GameState:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(center.x, center.y)


func test_governor_adapts_to_existing_well_and_campfire() -> void:
	var state := _fresh()
	var well_site := SiteFinder.find(state, "well")
	var fire_site := SiteFinder.find(state, "campfire")
	check(well_site != null and fire_site != null, "cases de depart trouvees")
	if well_site == null or fire_site == null:
		return
	Commands.place_building(state, "well", well_site.cell.x, well_site.cell.y)
	Commands.place_building(state, "campfire", fire_site.cell.x, fire_site.cell.y)
	var governor := Governor.new()
	for _turn in range(120):
		Simulation.step_simulation(state)
		governor.play_turn(state)
	equal(ColonyReads.count_type(state, "well"), 1, "un puits deja pose : pas de second")
	equal(ColonyReads.count_type(state, "waterSource"), 0, "le puits existant couvre l'eau")
	equal(ColonyReads.count_type(state, "campfire"), 1, "un feu deja pose : pas de second")
	equal(ColonyReads.count_type(state, "lumberCamp"), 2, "deux camps de bucherons")
	equal(ColonyReads.count_type(state, "quarry"), 1, "une carriere")
	equal(state.population, 8, "population tenue")
	check(GameAudit.check(state).is_empty(), "etat sain")


func test_governor_waits_for_low_wood_before_quarry_and_camp() -> void:
	var state := _fresh()
	state.resources.wood = 60
	var governor := Governor.new()
	var first := governor.play_turn(state)
	equal(str(first["action"]), "food", "premier manque : nourriture")
	var second := governor.play_turn(state)
	equal(str(second["action"]), "water", "second manque : eau")
	var third := governor.play_turn(state)
	equal(str(third["action"]), "housing", "troisieme manque : toit")
	var fourth := governor.play_turn(state)
	equal(str(fourth["action"]), "housing", "second toit")
	var fifth := governor.play_turn(state)
	equal(str(fifth["type"]), "campfire", "bois abondant : le feu avant la carriere")
	equal(ColonyReads.count_type(state, "quarry"), 0, "pas de carriere prematuree")
	equal(ColonyReads.count_type(state, "lumberCamp"), 0, "pas de camp premature")
	for _turn in range(120):
		Simulation.step_simulation(state)
		governor.play_turn(state)
	check(ColonyReads.count_type(state, "quarry") == 1, "carriere posee quand le bois baisse")
	equal(ColonyReads.count_type(state, "lumberCamp"), 2, "deux camps poses quand le bois baisse")
	check(GameAudit.check(state).is_empty(), "etat sain")


func test_governor_does_not_place_workplace_without_hands() -> void:
	var state := _fresh()
	state.population = 0
	var result := Governor.new().play_turn(state)
	check(bool(result["ok"]), "tour accepte")
	equal(str(result["type"]), "residence", "sans main : seul un toit (sans emploi) est pose")
	equal(ColonyReads.count_type(state, "gatheringHut"), 0, "aucun poste sans main")
	equal(ColonyReads.count_type(state, "waterSource"), 0, "aucune source d'eau sans main")
	equal(ColonyReads.count_type(state, "well"), 0, "aucun puits sans main")


func test_governor_abandons_dead_hut_and_seeks_fresh_food() -> void:
	var state := _fresh()
	var hut_site := SiteFinder.find(state, "gatheringHut")
	check(hut_site != null, "case de cueillette")
	if hut_site == null:
		return
	Commands.place_building(state, "gatheringHut", hut_site.cell.x, hut_site.cell.y)
	var hut: Building = state.buildings["building-1"]
	hut.status = "operational"
	for cell in FoodGrounds.post_reach_cells(hut.x, hut.y, FoodGrounds.FOOD_HUT_REACH):
		var deposit: Deposit = state.food_deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit != null and FoodGrounds.ground_kind(deposit) == "forage":
			deposit.remaining = 0
	state.resources.food = 0
	var governor := Governor.new()
	var abandon := governor.play_turn(state)
	check(bool(abandon["ok"]), "abandon accepte")
	equal(str(abandon["action"]), "abandon", "poste mort abandonne")
	equal(ColonyReads.count_type(state, "gatheringHut"), 0, "hutte epuisee retiree")
	equal(
		ActionCopy.governor_action_line(abandon),
		"Gouverneur abandonne : Hutte de cueillette (%d,%d)." % [hut_site.cell.x, hut_site.cell.y],
		"ligne d'abandon",
	)
	var rebuilt := governor.play_turn(state)
	check(bool(rebuilt["ok"]), "nouvelle pose acceptee")
	equal(str(rebuilt["action"]), "food", "nouvelle nourriture cherchee")
	equal(ColonyReads.count_type(state, "gatheringHut"), 1, "nouvelle hutte posee")
	check(rebuilt["cell"] != hut_site.cell, "autre case que la hutte morte")
	check(ColonyReads.food_ground_left(state) > 0, "terre fraiche atteignable")


func test_governor_abandons_dead_lumber_camp_and_seeks_wood() -> void:
	var state := _fresh()
	var hut_site := SiteFinder.find(state, "gatheringHut")
	var well_site := SiteFinder.find(state, "well")
	check(hut_site != null and well_site != null, "cases de base")
	if hut_site == null or well_site == null:
		return
	Commands.place_building(state, "gatheringHut", hut_site.cell.x, hut_site.cell.y)
	Commands.place_building(state, "well", well_site.cell.x, well_site.cell.y)
	state.resources.stone = 10
	var camp_site := SiteFinder.find(state, "lumberCamp")
	check(camp_site != null, "case de camp")
	if camp_site == null:
		return
	var placed := Commands.place_building(state, "lumberCamp", camp_site.cell.x, camp_site.cell.y)
	check(bool(placed["ok"]), "camp pose : %s" % str(placed.get("reason", "")))
	var camp: Building = null
	for building: Building in state.buildings.values():
		if building.type == "lumberCamp":
			camp = building
	check(camp != null, "camp present")
	if camp == null:
		return
	camp.status = "operational"
	for cell in Cells.diamond_cells(camp.x, camp.y, Extraction.LUMBER_CAMP_REACH):
		var deposit: Deposit = state.wood_deposits.get(Cells.cell_key(cell.x, cell.y))
		if deposit != null:
			deposit.remaining = 0
	state.resources.wood = 10
	var governor := Governor.new()
	var abandon := governor.play_turn(state)
	equal(str(abandon["action"]), "abandon", "camp mort abandonne")
	equal(ColonyReads.count_type(state, "lumberCamp"), 0, "camp epuise retire")
	var rebuilt := governor.play_turn(state)
	check(bool(rebuilt["ok"]), "nouveau camp accepte")
	equal(str(rebuilt["action"]), "wood", "nouvelle source de bois cherchee")
	equal(ColonyReads.count_type(state, "lumberCamp"), 1, "nouveau camp pose")
	check(rebuilt["cell"] != camp_site.cell, "autre case que le camp mort")
	equal(ColonyReads.wood_per_tick(state), 2, "bois de nouveau mobilisable")

func test_governor_sustains_food_and_wood_over_long_run() -> void:
	var state := _fresh()
	var governor := Governor.new()
	var broken := 0
	var hungry := 0
	var abandoned := 0
	for turn in range(900):
		Simulation.step_simulation(state)
		var result := governor.play_turn(state)
		if not GameAudit.check(state).is_empty():
			broken += 1
		if turn >= 10 and state.resources.food <= 0:
			hungry += 1
		if str(result["action"]) == "abandon":
			abandoned += 1
	equal(broken, 0, "aucune violation sur 900 ticks")
	equal(hungry, 0, "jamais sans nourriture apres le demarrage")
	equal(state.population, 8, "village tenu a 8 habitants")
	check(abandoned >= 1, "postes epuises abandonnes (%d)" % abandoned)
	check(ColonyReads.food_supply_per_tick(state) >= 8, "nourriture couverte")


func test_governor_places_one_healer_after_fire() -> void:
	var state := _fresh()
	var governor := Governor.new()
	var saw_healer_action := false
	var duplicates := 0
	for _turn in range(200):
		Simulation.step_simulation(state)
		var result := governor.play_turn(state)
		if str(result["action"]) == "healer":
			saw_healer_action = true
		if ColonyReads.count_type(state, "healer") > 1:
			duplicates += 1
	check(saw_healer_action, "le gouverneur pose un guerisseur")
	equal(ColonyReads.count_type(state, "healer"), 1, "une seule cabane de guerisseur")
	equal(duplicates, 0, "jamais deux guerisseurs")
	check(ColonyReads.count_active(state, "healer") >= 1, "guerisseur operationnel")
	check(GameAudit.check(state).is_empty(), "etat sain")


func test_governor_keeps_gathering_when_food_stock_is_high() -> void:
	var state := _fresh()
	var hut_site := SiteFinder.find(state, "gatheringHut")
	check(hut_site != null, "case de cueillette")
	if hut_site == null:
		return
	Commands.place_building(state, "gatheringHut", hut_site.cell.x, hut_site.cell.y)
	var reachable: Array[String] = []
	for cell in FoodGrounds.post_reach_cells(hut_site.cell.x, hut_site.cell.y, FoodGrounds.FOOD_HUT_REACH):
		var key := Cells.cell_key(cell.x, cell.y)
		var deposit: Deposit = state.food_deposits.get(key)
		if deposit != null and FoodGrounds.ground_kind(deposit) == "forage":
			deposit.remaining = 0
			reachable.append(key)
	if not reachable.is_empty():
		(state.food_deposits[reachable[0]] as Deposit).remaining = 40
	state.resources.food = 100
	var result := Governor.new().play_turn(state)
	equal(str(result["action"]), "water", "stock haut : pas de nouvelle cueillette")
