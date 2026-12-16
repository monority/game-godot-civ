extends "res://tests/test_case.gd"
## Chauffage compare a l'oracle TypeScript (`tests/fixtures/residence_oracle.json`) :
## coffres, demande de feu, porteurs, livraison, combustion et chaleur.


func test_chest_capacity_and_demand_match_oracle() -> void:
	for case in oracle("residence")["chest_cases"]:
		var state := GameState.new()
		state.age = int(case["age"])
		equal(
			Heating.house_chest_capacity(state),
			int(case["expected"]),
			"coffre a l'age %d" % int(case["age"]),
		)
	for case in oracle("residence")["demand_cases"]:
		var state := building_state_from(case)
		equal(
			Heating.heating_demand(state),
			int(case["expected"]["demand"]),
			"%s : demande de feu" % case["name"],
		)


func test_carrier_count_matches_oracle() -> void:
	for case in oracle("residence")["carrier_cases"]:
		var state := building_state_from(case)
		equal(
			Heating.carrier_count(state),
			int(case["expected"]["carriers"]),
			"%s : porteurs" % case["name"],
		)


func test_deliver_wood_matches_oracle() -> void:
	for case in oracle("residence")["deliver_cases"]:
		var state := building_state_from(case)
		var run := Heating.deliver_wood(state)
		var result := {
			"carriers": run.carriers,
			"delivered": run.delivered,
			"houses": run.houses,
		}
		same_check(result, case["expected"]["run"], "%s : livraison" % case["name"])
		same_check(
			building_state_snapshot(state),
			case["expected"]["state"],
			"%s : etat" % case["name"],
		)


func test_burn_heating_wood_matches_oracle() -> void:
	for case in oracle("residence")["burn_cases"]:
		var state := building_state_from(case)
		var burn := Heating.burn_heating_wood(state)
		var result := {
			"houses": burn.houses,
			"demand": burn.demand,
			"burned": burn.burned,
			"warmth": burn.warmth,
		}
		same_check(result, case["expected"]["burn"], "%s : feu" % case["name"])
		same_check(
			building_state_snapshot(state),
			case["expected"]["state"],
			"%s : etat" % case["name"],
		)


func test_heating_warmth_matches_oracle() -> void:
	for case in oracle("residence")["warmth_cases"]:
		var state := building_state_from(case)
		same_check(
			Heating.heating_warmth(state),
			case["expected"]["warmth"],
			"%s : chaleur" % case["name"],
		)
