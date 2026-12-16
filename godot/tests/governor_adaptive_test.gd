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
	equal(ColonyReads.count_type(state, "campfire"), 1, "un feu deja pose : pas de second")
	equal(ColonyReads.count_type(state, "lumberCamp"), 1, "un camp de bucherons")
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
	check(ColonyReads.count_type(state, "lumberCamp") == 1, "camp pose quand le bois baisse")
	check(GameAudit.check(state).is_empty(), "etat sain")


func test_governor_does_not_place_workplace_without_hands() -> void:
	var state := _fresh()
	state.population = 0
	var result := Governor.new().play_turn(state)
	check(bool(result["ok"]), "tour accepte")
	equal(str(result["type"]), "residence", "sans main : seul un toit (sans emploi) est pose")
	equal(ColonyReads.count_type(state, "gatheringHut"), 0, "aucun poste sans main")
	equal(ColonyReads.count_type(state, "well"), 0, "aucun puits sans main")
