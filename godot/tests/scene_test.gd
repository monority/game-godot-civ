extends "res://tests/test_case.gd"
## La scene principale se charge et porte une camera, une lumiere et une forme.


func test_main_scene_has_camera_light_and_mesh() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	check(scene.get_node_or_null("Camera3D") is Camera3D, "Camera3D absente")
	check(scene.get_node_or_null("Sun") is DirectionalLight3D, "DirectionalLight3D absente")
	var cube := scene.get_node_or_null("Cube")
	check(cube is MeshInstance3D, "MeshInstance3D Cube absente")
	if cube is MeshInstance3D:
		check(cube.mesh != null, "Cube sans maillage")
	scene.free()
