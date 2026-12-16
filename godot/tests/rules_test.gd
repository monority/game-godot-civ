extends "res://tests/test_case.gd"
## Comparaison de `domain/rules` (`Rules`) et de `DifficultyContent` a l'oracle
## TypeScript (`tests/fixtures/rules_oracle.json`, ecrit par
## tools/godot/gen-rules-oracle.mjs).

var _oracle_cache: Dictionary = {}


func _oracle() -> Dictionary:
	if _oracle_cache.is_empty():
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://tests/fixtures/rules_oracle.json")
		)
		check(parsed is Dictionary, "oracle rules illisible")
		if parsed is Dictionary:
			_oracle_cache = parsed
	return _oracle_cache


func _same(actual: Variant, expected: Variant) -> bool:
	if actual is Dictionary and expected is Dictionary:
		if actual.size() != expected.size():
			return false
		for key in expected:
			if not actual.has(key) or not _same(actual[key], expected[key]):
				return false
		return true
	if actual is Array and expected is Array:
		if actual.size() != expected.size():
			return false
		for index in actual.size():
			if not _same(actual[index], expected[index]):
				return false
		return true
	return actual == expected


func test_standard_rules_match_oracle() -> void:
	var expected: Dictionary = _oracle()["standard"]
	var resolved: Variant = Rules.resolve()
	check(resolved is Dictionary, "resolve() doit rendre un dictionnaire")
	check(_same(resolved, expected["rules"]), "regles standard (oracle %s)" % str(expected["rules"]))
	check(
		_same(Rules.resolve(String(expected["id"])), expected["rules"]),
		"regles standard par identifiant",
	)


func test_difficulty_identity_matches_oracle() -> void:
	var oracle := _oracle()
	equal(
		DifficultyContent.DEFAULT_DIFFICULTY,
		oracle["default_difficulty"],
		"difficulte par defaut",
	)
	check(_same(DifficultyContent.LABELS, oracle["labels"]), "libelles des difficultes")
	for probe in oracle["id_probes"]:
		equal(
			DifficultyContent.is_id(probe["value"]),
			probe["known"],
			"is_id(%s)" % str(probe["value"]),
		)


func test_resolve_returns_a_copy() -> void:
	var first: Dictionary = Rules.resolve()
	first["storage"]["food_base_capacity"] = 1
	first["water"] = {}
	var second: Dictionary = Rules.resolve()
	equal(second["storage"]["food_base_capacity"], 600, "la copie ne touche pas le contenu")
	equal(second["water"].size(), 4, "les groupes copiés restent entiers")


func test_unknown_difficulty_is_refused() -> void:
	equal(Rules.resolve("impossible"), null, "difficulte inconnue refusee")
	check(not DifficultyContent.is_id(42), "un nombre n'est pas un identifiant")
