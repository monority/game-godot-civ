extends "res://tests/test_case.gd"
## Cells : cles, tri canonique, losange et voisins identiques a l'ancien TypeScript.

const FIXTURE := "res://tests/fixtures/cells_oracle.json"

var _oracle: Dictionary = {}


func _oracle_data() -> Dictionary:
	if _oracle.is_empty():
		_oracle = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	return _oracle


func test_key_and_parse_match_typescript_oracle() -> void:
	for entry in _oracle_data()["keys"]:
		var parsed := Cells.parse_cell_key(entry["key"])
		equal(parsed, Vector2i(int(entry["x"]), int(entry["y"])), "parse de %s" % entry["key"])
		equal(Cells.cell_key(parsed.x, parsed.y), entry["key"], "cle de %s" % entry["key"])


func test_sorted_cell_keys_match_typescript_oracle() -> void:
	var data := _oracle_data()
	equal(
		Cells.sorted_cell_keys(_strings(data["sorted"])),
		_strings(data["sortedExpected"]),
		"ordre canonique des cles",
	)


func test_diamond_cells_match_typescript_oracle() -> void:
	for entry in _oracle_data()["diamonds"]:
		var expected := _vectors(entry["cells"])
		equal(
			Cells.diamond_cells(int(entry["x"]), int(entry["y"]), int(entry["reach"])),
			expected,
			"losange (%s, %s) portee %s" % [entry["x"], entry["y"], entry["reach"]],
		)


func test_orthogonal_neighbors_match_typescript_oracle() -> void:
	for entry in _oracle_data()["neighbors"]:
		equal(
			Cells.orthogonal_neighbors(int(entry["x"]), int(entry["y"])),
			_vectors(entry["cells"]),
			"voisins de (%s, %s)" % [entry["x"], entry["y"]],
		)


func test_compare_cells_with_id_matches_typescript_oracle() -> void:
	var entries: Array = []
	entries.assign(_oracle_data()["idInput"])
	var expected: Array = []
	expected.assign(_oracle_data()["idOrder"])
	var expected_ids := _ids(expected)
	entries.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return Cells.compare_cells_with_id(
				Vector2i(int(a["x"]), int(a["y"])), a["id"],
				Vector2i(int(b["x"]), int(b["y"])), b["id"],
			) < 0
	)
	equal(_ids(entries), expected_ids, "ordre avec identifiant")


func _ids(entries: Array) -> Array[String]:
	var ids: Array[String] = []
	for entry in entries:
		ids.append(entry["id"])
	return ids


func _strings(values: Array) -> Array[String]:
	var out: Array[String] = []
	for value in values:
		out.append(value)
	return out


func _vectors(values: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for value in values:
		out.append(Vector2i(int(value["x"]), int(value["y"])))
	return out
