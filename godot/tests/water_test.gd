extends "res://tests/test_case.gd"
## Comparaison de `Water` a l'oracle TypeScript
## (`tests/fixtures/water_oracle.json`, ecrit par
## tools/godot/gen-water-oracle.mjs).


func _rules(name: String) -> Rules:
	var fields: Dictionary = oracle("water")["rules"][name]
	var rules := Rules.new()
	rules.water.pressure_max = int(fields["pressure_max"])
	rules.water.pressure_gain_at_blackout = int(fields["pressure_gain_at_blackout"])
	rules.water.pressure_recovery_per_tick = int(fields["pressure_recovery_per_tick"])
	rules.water.crisis_max_ticks = int(fields["crisis_max_ticks"])
	return rules


func test_served_balance_and_coverage_match_oracle() -> void:
	var data := oracle("water")
	for case in data["served_cases"]:
		equal(
			Water.served(int(case["stock"]), int(case["production"]), int(case["population"])),
			case["expected"],
			"colons servis (%s)" % str(case),
		)
	for case in data["balance_cases"]:
		equal(
			Water.balance_per_tick(int(case["production"]), int(case["population"])),
			case["expected"],
			"solde (%s)" % str(case),
		)
	for case in data["coverage_cases"]:
		equal(
			Water.coverage(int(case["served"]), int(case["need"])),
			case["expected"],
			"couverture %s/%s" % [str(case["served"]), str(case["need"])],
		)


func test_shortage_and_state_match_oracle() -> void:
	for case in oracle("water")["shortage_cases"]:
		var served := int(case["served"])
		var need := int(case["need"])
		var expected: Dictionary = case["expected"]
		equal(Water.is_severe_shortage(served, need), expected["severe"], "penurie grave %d/%d" % [served, need])
		equal(Water.state(served, need), expected["state"], "etat %d/%d" % [served, need])


func test_pressure_gain_and_update_match_oracle() -> void:
	var data := oracle("water")
	for case in data["pressure_gain_cases"]:
		var rules := _rules(case["rules"])
		equal(
			Water.pressure_gain(int(case["served"]), int(case["need"]), rules),
			case["expected"],
			"gain de pression %s" % str(case),
		)
	for case in data["update_cases"]:
		var rules := _rules(case["rules"])
		equal(
			Water.update_pressure(int(case["current"]), int(case["served"]), int(case["need"]), rules),
			case["expected"],
			"pression suivante %s" % str(case),
		)


func test_grave_and_emergency_match_oracle() -> void:
	var data := oracle("water")
	for case in data["grave_cases"]:
		equal(
			Water.is_grave_pressure(int(case["pressure"]), _rules(case["rules"])),
			case["expected"],
			"bande grave %s" % str(case["pressure"]),
		)
	for case in data["emergency_cases"]:
		equal(
			Water.emergency_cost(int(case["pressure"]), int(case["unserved"]), _rules(case["rules"])),
			case["expected"],
			"facture d'eau %s" % str(case),
		)


func test_pressure_level_and_crisis_match_oracle() -> void:
	var data := oracle("water")
	for case in data["level_cases"]:
		equal(
			Water.pressure_level(int(case["pressure"]), _rules(case["rules"])),
			case["expected"],
			"bande %s" % str(case["pressure"]),
		)
	for case in data["crisis_cases"]:
		equal(
			Water.next_crisis_ticks(int(case["crisis_ticks"]), int(case["pressure"]), _rules(case["rules"])),
			case["expected"],
			"compteur de crise %s" % str(case),
		)
