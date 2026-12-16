extends RefCounted
## Socle de test sans addon : une suite par fichier, des methodes `test_*`,
## des assertions qui notent l'echec sans arreter le test.

var failures: Array[String] = []
var test_name := ""


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append("%s : %s" % [test_name, message])


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (attendu %s, obtenu %s)" % [message, str(expected), str(actual)])
