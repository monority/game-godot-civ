extends "res://tests/test_case.gd"
## Comparaison du debut de `Progression` a l'oracle TypeScript
## (`tests/fixtures/progression_oracle.json`, ecrit par
## tools/godot/gen-progression-oracle.mjs).


func _techs(values: Array) -> Array[String]:
	var techs: Array[String] = []
	techs.assign(values)
	return techs


func test_tech_level_matches_oracle() -> void:
	var data := oracle("progression")
	for case in data["cases"]:
		var techs := _techs(case["techs"])
		for effect in data["effects"]:
			equal(
				Progression.tech_level(techs, effect),
				case["expected"]["levels"][effect],
				"%s : niveau de %s" % [case["name"], effect],
			)


func test_has_tech_matches_oracle() -> void:
	for case in oracle("progression")["cases"]:
		var techs := _techs(case["techs"])
		for tech_id in case["expected"]["has_tech"]:
			equal(
				Progression.has_tech(techs, tech_id),
				case["expected"]["has_tech"][tech_id],
				"%s : %s possedee" % [case["name"], tech_id],
			)
