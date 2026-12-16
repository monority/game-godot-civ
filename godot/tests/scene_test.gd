extends "res://tests/test_case.gd"
## La scene principale se charge et porte une camera, une lumiere, la vue du
## monde, la dalle de survol et la barre d'outils (le cube de la phase 0 est
## retire).


func test_main_scene_has_camera_light_and_world_view() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	check(scene.get_node_or_null("Camera3D") is Camera3D, "Camera3D absente")
	check(scene.get_node_or_null("Sun") is DirectionalLight3D, "DirectionalLight3D absente")
	check(scene.get_node_or_null("WorldView") is WorldView, "WorldView absente")
	check(scene.get_node_or_null("PreviewView") is PreviewView, "PreviewView absente")
	check(scene.get_node_or_null("Toolbar") is Toolbar, "Toolbar absente")
	check(scene.get_node_or_null("Cube") == null, "cube encore present")
	scene.free()
