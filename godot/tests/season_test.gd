extends "res://tests/test_case.gd"
## Comparaison de `Season` a l'oracle TypeScript
## (`tests/fixtures/season_oracle.json`, ecrit par
## tools/godot/gen-season-oracle.mjs).


func test_current_season_matches_oracle() -> void:
	for case in oracle("season")["cases"]:
		same_check(
			Season.current_season(int(case["tick"])),
			case["expected"]["current_season"],
			"tick %d : definition" % int(case["tick"]),
		)


func test_is_lean_season_matches_oracle() -> void:
	for case in oracle("season")["cases"]:
		equal(
			Season.is_lean_season(int(case["tick"])),
			case["expected"]["is_lean"],
			"tick %d : saison maigre" % int(case["tick"]),
		)


func test_season_countdown_matches_oracle() -> void:
	for case in oracle("season")["cases"]:
		var tick := int(case["tick"])
		equal(
			Season.ticks_left_in_season(tick),
			case["expected"]["ticks_left"],
			"tick %d : ticks restants" % tick,
		)
		equal(
			Season.ticks_until_lean_season(tick),
			case["expected"]["ticks_until_lean"],
			"tick %d : ticks avant l'hiver" % tick,
		)
