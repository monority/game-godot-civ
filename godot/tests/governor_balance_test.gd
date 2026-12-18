extends "res://tests/test_case.gd"
## Equilibre du gouverneur, age 1 : une main reste reservee au porteur de
## chauffage des qu'une maison est active, un second camp de bucherons ouvre
## quand une main libre, du bois bas et de la pierre existent, et le village
## reste stable sur 900 ticks.

func _fresh() -> GameState:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(center.x, center.y)


func _add_post(state: GameState, id: String, type: String, x: int, y: int) -> Building:
	var building := Building.create_building(id, type, x, y)
	state.buildings[building.id] = building
	return building


func _add_house(state: GameState, id: String, x: int, y: int) -> Building:
	var house := _add_post(state, id, "residence", x, y)
	house.status = "operational"
	house.active = true
	return house


func test_carrier_reserve_keeps_last_hand_year_round() -> void:
	var state := _fresh()
	state.population = 8
	state.resources.wood = 50
	_add_house(state, "house-0", 6, 4)
	_add_house(state, "house-1", 6, 5)
	var posts := [
		["waterSource", 5, 4], ["quarry", 3, 4], ["lumberCamp", 4, 5],
		["healer", 5, 5], ["gatheringHut", 3, 3], ["gatheringHut", 4, 3],
	]
	for index in posts.size():
		var item: Array = posts[index]
		_add_post(state, "post-%d" % index, str(item[0]), int(item[1]), int(item[2]))
	equal(GovernorScore._carrier_reserve(state), 1, "une main reservee pour le porteur")
	check(GovernorScore._has_hands(state, "gatheringHut"), "septieme emploi permis hors automne")
	state.tick = 60
	check(GovernorScore._has_hands(state, "gatheringHut"), "pas de double reserve en automne")
	_add_post(state, "post-6", "waterSource", 5, 3)
	check(not GovernorScore._has_hands(state, "gatheringHut"), "huitieme emploi refuse : plus de porteur")
	var no_house := _fresh()
	no_house.population = 8
	no_house.resources.wood = 50
	equal(GovernorScore._carrier_reserve(no_house), 0, "sans maison : aucune reserve")


func test_second_lumber_camp_needs_wood_below_threshold_and_stone() -> void:
	var state := _fresh()
	var needs := GovernorScore.Gaps.new()
	needs.wood_low = false
	state.resources.wood = 10
	state.resources.stone = 10
	equal(GovernorScore._lumber_score(state, needs), 0, "aucun camp sans manque de bois")
	_add_post(state, "camp-1", "lumberCamp", 4, 5)
	check(GovernorScore._lumber_score(state, needs) > 0, "second camp quand le bois est bas")
	state.resources.wood = GovernorScore.WOOD_SECOND_CAMP
	equal(GovernorScore._lumber_score(state, needs), 0, "bois au seuil : pas de second camp")
	state.resources.wood = 10
	state.resources.stone = PriceContent.building_stone_cost("lumberCamp", state.age) - 1
	equal(GovernorScore._lumber_score(state, needs), 0, "sans pierre : pas de second camp")
	state.resources.stone = 10
	_add_post(state, "camp-2", "lumberCamp", 3, 5)
	equal(GovernorScore._lumber_score(state, needs), 0, "deux camps decides : pas de troisieme")


func test_long_run_stays_stable_with_camp_carrier() -> void:
	var state := _fresh()
	var governor := Governor.new()
	var hungry := 0
	var zero_carrier_autumn := 0
	var max_carriers := 0
	var max_active_camps := 0
	for turn in range(900):
		Simulation.step_simulation(state)
		governor.play_turn(state)
		if turn >= 10 and state.resources.food <= 0:
			hungry += 1
		var carriers := Heating.carrier_count(state)
		max_carriers = maxi(max_carriers, carriers)
		if str(Season.current_season(state.tick)["id"]) == "autumn":
			var work := false
			for house in Heating._active_houses(state):
				if house.wood < Heating.house_chest_capacity(state):
					work = true
			if work and carriers == 0 and state.resources.wood >= 1:
				zero_carrier_autumn += 1
		max_active_camps = maxi(max_active_camps, ColonyReads.count_active(state, "lumberCamp"))
	equal(hungry, 0, "jamais sans nourriture apres le demarrage")
	equal(state.population, 8, "population tenue")
	equal(zero_carrier_autumn, 0, "automne avec coffre a remplir : un porteur")
	check(max_carriers >= 1, "porteur de chauffage vu en automne")
	check(max_active_camps >= 2, "deux camps de bucherons actifs (%d)" % max_active_camps)
	check(GameAudit.check(state).is_empty(), "etat sain")
