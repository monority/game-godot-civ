extends "res://tests/test_case.gd"
## Rng : memes tirages que l'ancien TypeScript (oracle) et repartition [0, 1).

const FIXTURE := "res://tests/fixtures/rng_oracle.json"

var _oracle: Dictionary = {}


func _oracle_data() -> Dictionary:
	if _oracle.is_empty():
		_oracle = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	return _oracle


func test_next_matches_typescript_oracle() -> void:
	for entry in _oracle_data()["seeds"]:
		var rng := Rng.new(int(entry["seed"]))
		for index in entry["numerators"].size():
			var expected := float(entry["numerators"][index]) / 4294967296.0
			equal(
				rng.next(),
				expected,
				"graine %s, tirage %d" % [entry["seed"], index],
			)


func test_hash_string_matches_typescript_oracle() -> void:
	for entry in _oracle_data()["hashes"]:
		equal(
			Rng.hash_string(entry["text"]),
			int(entry["hash"]),
			"hash de %s" % entry["text"],
		)


func test_same_seed_gives_same_draws_in_range() -> void:
	var first := Rng.new(42)
	var second := Rng.new(42)
	for _index in 20:
		var value := first.next()
		equal(value, second.next(), "meme graine, meme tirage")
		check(value >= 0.0 and value < 1.0, "tirage hors de [0, 1) : %f" % value)
