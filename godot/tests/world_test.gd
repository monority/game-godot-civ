extends "res://tests/test_case.gd"
## Comparaison de `World` a l'oracle TypeScript
## (`tests/fixtures/world_oracle.json`, ecrit par
## tools/godot/gen-world-oracle.mjs).


func _config(case: Dictionary) -> Dictionary:
	var config: Dictionary = case["config"]
	return {
		"seed": config["seed"],
		"width": int(config["width"]),
		"height": int(config["height"]),
		"blocked_cells": config.get("blocked_cells", []),
	}


func test_create_world_matches_oracle() -> void:
	for case in oracle("world")["create_cases"]:
		var world := World.create(_config(case))
		check(world != null, "%s : monde cree" % case["name"])
		if world == null:
			continue
		var expected: Dictionary = case["expected"]
		equal(world.seed, expected["seed"], "%s : graine" % case["name"])
		equal(world.width, expected["width"], "%s : largeur" % case["name"])
		equal(world.height, expected["height"], "%s : hauteur" % case["name"])
		same_check(
			world.blocked_cells,
			cell_set(expected["blocked_cells"]),
			"%s : cases bloquees" % case["name"],
		)


func test_bounds_and_blocked_match_oracle() -> void:
	for case in oracle("world")["probe_cases"]:
		var world := World.create(_config(case))
		check(world != null, "%s : monde cree" % case["name"])
		if world == null:
			continue
		for probe in case["probes"]:
			var x := int(probe["x"])
			var y := int(probe["y"])
			equal(world.in_bounds(x, y), probe["in_bounds"], "(%d,%d) : bornes" % [x, y])
			equal(world.is_blocked(x, y), probe["blocked"], "(%d,%d) : bloque" % [x, y])
