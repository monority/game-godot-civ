extends "res://tests/test_case.gd"
## Acces du village et ordre de dotation compares a l'oracle TypeScript
## (`tests/fixtures/jobs_access_oracle.json`).


func test_village_access_cells_match_oracle() -> void:
	for case in oracle("jobs_access")["access_cases"]:
		var state := building_state_from(case)
		var cells := JobsAccess.village_access_cells(state)
		var keys: Array[String] = []
		for key in cells:
			keys.append(str(key))
		same_check(
			Cells.sorted_cell_keys(keys),
			case["expected"]["cells"],
			"%s : cases d'acces" % case["name"],
		)


func test_staffing_order_and_eligibility_match_oracle() -> void:
	for case in oracle("jobs_access")["order_cases"]:
		var state := building_state_from(case)
		var ids: Array[String] = []
		for building in JobsAccess.staffing_order(state):
			ids.append(building.id)
		same_check(ids, case["expected"]["ids"], "%s : ordre de dotation" % case["name"])
	for case in oracle("jobs_access")["eligible_cases"]:
		var building := Building.create_building(
			"b", str(case["type"]), int(case["x"]), int(case["y"])
		)
		check(building != null, "batiment eligible : %s" % str(case["type"]))
		if building == null:
			continue
		building.status = str(case["status"])
		building.active = bool(case["active"])
		var road_cells := cell_set(case["road_cells"])
		equal(
			JobsAccess.is_eligible_workplace(building, road_cells),
			bool(case["expected"]),
			"%s : eligibilite" % case["name"],
		)
