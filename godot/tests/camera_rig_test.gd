extends "res://tests/test_case.gd"
## Camera d'orbite (pose, rotation, zoom, deplacement borne, recadrage),
## selection de case par rayon au sol et dalle de survol.


func _close(a: Vector3, b: Vector3, tolerance: float = 0.001) -> bool:
	return a.distance_to(b) <= tolerance


func _world() -> World:
	return World.create({"seed": "rig", "width": 24, "height": 24, "blocked_cells": []})


func test_camera_rig_frames_rotates_zooms_and_clamps() -> void:
	var world := _world()
	var rig := CameraRig.for_world(world)
	var camera := Camera3D.new()
	rig.apply(camera)
	# Meme cadrage que la scene precedente : centre (12, 12), +21 en z, 27 en y.
	check(_close(camera.transform.origin, Vector3(12.0, 27.0, 33.0)), "pose initiale")
	var forward := -camera.transform.basis.z
	var to_target := (rig.target - camera.transform.origin).normalized()
	check(forward.dot(to_target) > 0.999, "camera tournee vers la cible")
	# Rotation : lacet libre, pente bornee.
	rig.orbit(100.0, 0.0)
	check(absf(rig.yaw - -0.5) < 0.0001, "lacet apres glisser")
	rig.orbit(0.0, 100000.0)
	check(absf(rig.pitch - CameraRig.MIN_PITCH) < 0.0001, "pente minimale")
	rig.orbit(0.0, -100000.0)
	check(absf(rig.pitch - CameraRig.MAX_PITCH) < 0.0001, "pente maximale")
	# Zoom : bornes et cran nul.
	rig.zoom(0)
	var before := rig.distance
	rig.zoom(1000)
	check(absf(rig.distance - CameraRig.MIN_DISTANCE) < 0.0001, "zoom minimal")
	check(rig.distance < before, "zoom avant rapproche")
	rig.zoom(-1000)
	check(absf(rig.distance - CameraRig.MAX_DISTANCE) < 0.0001, "zoom maximal")
	# Deplacement au sol : droite = +x, avant = -z quand le lacet est nul.
	rig.reset()
	var start := rig.target
	rig.move_ground(1.0, 0.0, 0.1)
	check(rig.target.x > start.x, "droite vers +x")
	check(absf(rig.target.z - start.z) < 0.0001, "droite sans changement de z")
	rig.reset()
	rig.move_ground(0.0, 1.0, 0.1)
	check(rig.target.z < start.z, "avant vers -z")
	rig.move_ground(-1000.0, -1000.0, 10.0)
	check(rig.target.x >= 0.0 and rig.target.x <= 24.0, "cible bornee en x")
	check(rig.target.z >= 0.0 and rig.target.z <= 24.0, "cible bornee en z")
	check(absf(rig.target.y) < 0.0001, "cible au sol")
	# Glisser-milieu borne aussi.
	rig.pan_drag(100000.0, 100000.0)
	check(rig.target.x >= 0.0 and rig.target.x <= 24.0, "pan borne en x")
	check(rig.target.z >= 0.0 and rig.target.z <= 24.0, "pan borne en z")
	# Recadrage : retour exact a la pose de depart.
	rig.reset()
	check(_close(rig.target, Vector3(12.0, 0.0, 12.0)), "cible recentree")
	check(absf(rig.yaw) < 0.0001, "lacet remis a zero")
	check(absf(rig.distance - sqrt(27.0 * 27.0 + 21.0 * 21.0)) < 0.0001, "distance initiale")
	camera.free()


func test_cell_picker_finds_cell_and_rejects_outside() -> void:
	var world := _world()
	var rig := CameraRig.for_world(world)
	var camera := Camera3D.new()
	camera.fov = 45.0
	rig.apply(camera)
	var view := Vector2(1280.0, 800.0)
	for target_cell in [Vector2i(0, 0), Vector2i(3, 4), Vector2i(12, 12), Vector2i(23, 23)]:
		var point := Vector3(target_cell.x + 0.5, 0.0, target_cell.y + 0.5)
		var screen := CellPicker.project_point(camera, point, view)
		equal(
			CellPicker.pick_cell(camera, screen, view, world),
			target_cell,
			"case sous le point d'ecran %s" % str(target_cell),
		)
	equal(
		CellPicker.pick_cell(camera, Vector2(640.0, 400.0), view, world),
		Vector2i(12, 12),
		"centre de l'ecran vise le centre de la carte",
	)
	equal(
		CellPicker.pick_cell(camera, Vector2(0.0, 0.0), view, world),
		CellPicker.NO_CELL,
		"coin haut de l'ecran hors carte",
	)
	equal(
		CellPicker.pick_cell(camera, Vector2(100.0, 100.0), Vector2.ZERO, world),
		CellPicker.NO_CELL,
		"taille de vue nulle",
	)
	equal(
		CellPicker.pick_cell(null, Vector2(100.0, 100.0), view, world),
		CellPicker.NO_CELL,
		"camera absente",
	)
	camera.free()


func test_preview_view_shows_valid_and_invalid_cell() -> void:
	var preview := PreviewView.new()
	check(preview.visible_cell == CellPicker.NO_CELL, "masquee au depart")
	preview.show_cell(Vector2i(4, 5), true)
	check(preview.visible_cell == Vector2i(4, 5), "case visee")
	check(preview.is_valid, "pose acceptee")
	var tile := preview.get_node_or_null("Cell") as MeshInstance3D
	check(tile != null and tile.visible, "dalle visible")
	if tile != null:
		check(_close(tile.position, Vector3(4.5, 0.05, 5.5)), "dalle sur la case")
		var material := tile.material_override as StandardMaterial3D
		check(material.albedo_color.is_equal_approx(PreviewView.VALID_COLOR), "couleur valide")
	preview.show_cell(Vector2i(1, 2), false)
	check(not preview.is_valid, "pose refusee")
	if tile != null:
		var material := tile.material_override as StandardMaterial3D
		check(material.albedo_color.is_equal_approx(PreviewView.INVALID_COLOR), "couleur refusee")
	preview.clear()
	check(preview.visible_cell == CellPicker.NO_CELL, "effacee")
	if tile != null:
		check(not tile.visible, "dalle cachee")
	preview.free()
