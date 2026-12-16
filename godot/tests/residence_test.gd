extends "res://tests/test_case.gd"
## Maisons comparees a l'oracle TypeScript (`tests/fixtures/residence_oracle.json`,
## ecrit par tools/godot/gen-residence-oracle.mjs) : paliers, couchages,
## montee de palier et entretien du palier 3.


func test_levels_and_housing_match_oracle() -> void:
	for case in oracle("residence")["level_for_age"]:
		equal(
			Residence.residence_level_for_age(int(case["age"])),
			int(case["expected"]),
			"palier pour l'age %d" % int(case["age"]),
		)
	for case in oracle("residence")["housing_of"]:
		var building := Building.create_building("b", str(case["type"]), 0, 0)
		check(building != null, "batiment cree : %s" % str(case["type"]))
		if building == null:
			continue
		building.level = int(case["level"])
		equal(
			Residence.housing_of(building),
			int(case["expected"]),
			"couchages de %s au palier %d" % [str(case["type"]), int(case["level"])],
		)


func test_write_residence_levels_matches_oracle() -> void:
	for case in oracle("residence")["write_levels_cases"]:
		var state := building_state_from(case)
		Residence.write_residence_levels(state)
		same_check(
			building_state_snapshot(state),
			case["expected"]["state"],
			"%s : etat" % case["name"],
		)


func test_residence_upkeep_due_matches_oracle() -> void:
	for case in oracle("residence")["upkeep_cases"]:
		var state := building_state_from(case)
		var owing: Array[String] = []
		for house in Residence.houses_owing_upkeep(state):
			owing.append(house.id)
		same_check(owing, case["expected"]["owing"], "%s : maisons redevables" % case["name"])
		same_check(
			Residence.residence_upkeep_due(state),
			case["expected"]["due"],
			"%s : facture due" % case["name"],
		)


func test_pay_residence_upkeep_matches_oracle() -> void:
	for case in oracle("residence")["upkeep_cases"]:
		var state := building_state_from(case)
		equal(
			Residence.pay_residence_upkeep(state),
			int(case["expected"]["unpaid"]),
			"%s : maisons mal servies" % case["name"],
		)
		same_check(
			building_state_snapshot(state),
			case["expected"]["state"],
			"%s : etat" % case["name"],
		)
