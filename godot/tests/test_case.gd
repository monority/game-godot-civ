extends RefCounted
## Socle de test sans addon : une suite par fichier, des methodes `test_*`,
## des assertions qui notent l'echec sans arreter le test.
## Les aides d'oracle sont partagees ici : lecture d'un JSON de
## `tests/fixtures/`, comparaison en profondeur.

var failures: Array[String] = []
var test_name := ""
var _oracles: Dictionary = {}


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append("%s : %s" % [test_name, message])


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (attendu %s, obtenu %s)" % [message, str(expected), str(actual)])


## Charge l'oracle `tests/fixtures/<name>_oracle.json` (une seule fois par suite).
func oracle(name: String) -> Dictionary:
	if not _oracles.has(name):
		var path := "res://tests/fixtures/%s_oracle.json" % name
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		check(parsed is Dictionary, "oracle %s illisible" % name)
		_oracles[name] = parsed if parsed is Dictionary else {}
	return _oracles[name]


## Compare en profondeur. Le JSON de Godot relit les nombres en flottants :
## `1 == 1.0` est accepte, un nombre a la place d'un texte ou un champ manquant
## ne l'est pas.
func same(actual: Variant, expected: Variant) -> bool:
	if actual is Dictionary and expected is Dictionary:
		if actual.size() != expected.size():
			return false
		for key in expected:
			if not actual.has(key) or not same(actual[key], expected[key]):
				return false
		return true
	if actual is Array and expected is Array:
		if actual.size() != expected.size():
			return false
		for index in actual.size():
			if not same(actual[index], expected[index]):
				return false
		return true
	return actual == expected


func same_check(actual: Variant, expected: Variant, message: String) -> void:
	check(same(actual, expected), "%s (oracle %s, obtenu %s)" % [message, str(expected), str(actual)])


## Transforme une liste de cles de cases en ensemble ("x,y" -> true).
func cell_set(keys: Array) -> Dictionary:
	var cells := {}
	for key in keys:
		cells[key] = true
	return cells


## Construit les routes d'un cas d'oracle (`[{id, cells}, ...]`).
func roads_from(items: Array) -> Dictionary:
	var roads := {}
	for item in items:
		var cells: Array[String] = []
		cells.assign(item["cells"])
		var road := Road.create(item["id"], cells)
		roads[road.id] = road
	return roads


## Construit un dictionnaire de gisements depuis `{cle: {remaining, ...}}`.
func deposits_from(items: Dictionary) -> Dictionary:
	var deposits := {}
	for key in items:
		var item: Dictionary = items[key]
		var deposit := Deposit.new()
		deposit.remaining = int(item["remaining"])
		deposit.capacity = int(item["capacity"])
		deposit.kind = str(item.get("kind", ""))
		deposit.home = str(item.get("home", ""))
		deposits[key] = deposit
	return deposits


## Forme comparable a l'oracle d'un dictionnaire de gisements.
func deposits_to_dict(deposits: Dictionary) -> Dictionary:
	var data := {}
	for key in deposits:
		data[key] = (deposits[key] as Deposit).to_dict()
	return data
