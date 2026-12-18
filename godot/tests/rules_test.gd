extends "res://tests/test_case.gd"
## Comparaison de `Rules` et de `DifficultyContent` a l'oracle TypeScript
## (`tests/fixtures/rules_oracle.json`, ecrit par
## tools/godot/gen-rules-oracle.mjs).


func test_standard_rules_match_oracle() -> void:
	var expected: Dictionary = oracle("rules")["standard"]
	var rules: Rules = Rules.resolve()
	check(rules != null, "resolve() doit rendre des regles")
	if rules == null:
		return
	same_check(rules.to_dict(), expected["rules"], "regles standard")
	var by_id: Rules = Rules.resolve(String(expected["id"]))
	check(by_id != null, "resolve(%s) doit rendre des regles" % expected["id"])
	if by_id != null:
		same_check(by_id.to_dict(), expected["rules"], "regles standard par identifiant")


func test_difficulty_identity_matches_oracle() -> void:
	var data: Dictionary = oracle("rules")
	equal(DifficultyContent.DEFAULT_DIFFICULTY, data["default_difficulty"], "difficulte par defaut")
	same_check(DifficultyContent.LABELS, data["labels"], "libelles des difficultes")
	for probe in data["id_probes"]:
		equal(
			DifficultyContent.is_id(probe["value"]),
			probe["known"],
			"is_id(%s)" % str(probe["value"]),
		)


func test_resolve_returns_a_copy() -> void:
	var base := int(oracle("rules")["standard"]["rules"]["storage"]["food_base_capacity"])
	var first := Rules.resolve()
	first.storage.food_base_capacity = 1
	var second := Rules.resolve()
	equal(second.storage.food_base_capacity, base, "la copie ne touche pas le contenu")


func test_unknown_difficulty_is_refused() -> void:
	equal(Rules.resolve("impossible"), null, "difficulte inconnue refusee")
	check(not DifficultyContent.is_id(42), "un nombre n'est pas un identifiant")
