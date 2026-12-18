extends "res://tests/test_case.gd"
## Comparaison de `Road` a l'oracle TypeScript
## (`tests/fixtures/road_oracle.json`, ecrit par
## tools/godot/gen-road-oracle.mjs).


func _centers(items: Array) -> Array[Vector2i]:
	var centers: Array[Vector2i] = []
	for item in items:
		centers.append(Vector2i(int(item["x"]), int(item["y"])))
	return centers


func test_create_matches_oracle() -> void:
	for case in oracle("road")["create_cases"]:
		var cells: Array[String] = []
		cells.assign(case["cells"])
		var road := Road.create(case["id"], cells)
		same_check(
			{"id": road.id, "cells": road.cells},
			case["expected"],
			"%s : route creee" % case["id"],
		)


func test_all_road_cells_matches_oracle() -> void:
	var data: Dictionary = oracle("road")["all_road_cells"]
	var roads := roads_from(data["roads"])
	same_check(
		Road.all_road_cells(roads),
		cell_set(data["expected"]),
		"union des cases de route",
	)


func test_access_cells_matches_oracle() -> void:
	for case in oracle("road")["access_cases"]:
		var roads := roads_from(case["roads"])
		same_check(
			Road.access_cells(roads, _centers(case["centers"])),
			cell_set(case["expected"]),
			"%s : acces" % case["name"],
		)
