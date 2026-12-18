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
	check(scene.get_node_or_null("SelectionView") is SelectionView, "SelectionView absente")
	check(scene.get_node_or_null("WorkerView") is WorkerView, "WorkerView absente")
	check(scene.get_node_or_null("Toolbar") is Toolbar, "Toolbar absente")
	check(scene.get_node_or_null("Cube") == null, "cube encore present")
	scene.free()


func test_main_selection_marks_and_clears_building_in_scene() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	var selection: SelectionView = scene.get_node("SelectionView")
	check(not selection.is_shown(), "aucun repere a l'ouverture")
	scene._select_building(Building.COLONY_CENTER_ID)
	check(selection.is_shown(), "repere affiche apres selection")
	equal(selection.visible_cell, OpeningContent.DEFAULT_CENTER_CELL, "case du Centre marquee")
	scene._select_building("")
	check(not selection.is_shown(), "repere efface apres deselection")
	scene.free()


func test_p_key_toggles_priority_of_selected_site() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	scene.state.resources.wood = 50
	var result := Commands.place_building(scene.state, "residence", 10, 10)
	check(bool(result["ok"]), "maison posee")
	if not bool(result["ok"]):
		scene.free()
		return
	scene._select_building("building-1")
	scene._handle_key(_key(KEY_P))
	var site: Building = scene.state.buildings["building-1"]
	check(site.priority, "priorite posee par P")
	check(
		scene.toolbar.info_panel.building_line.text.begins_with("Prioritaire"),
		"panneau mis a jour apres P",
	)
	equal(
		scene.toolbar.status_label.text,
		"Priorite mise : Maison (rang 1 dans la file).",
		"confirmation affichee",
	)
	scene._handle_key(_key(KEY_P))
	check(not site.priority, "seconde pression retire la priorite")
	check(
		not scene.toolbar.info_panel.building_line.text.begins_with("Prioritaire"),
		"panneau sans priorite apres seconde pression",
	)
	scene.free()


func test_g_key_toggles_governor_in_scene() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	check(not scene._governor.enabled, "gouverneur eteint a l'ouverture")
	scene._handle_key(_key(KEY_G))
	check(scene._governor.enabled, "G allume le gouverneur")
	equal(
		scene.toolbar.status_label.text,
		ActionCopy.governor_on_line(),
		"confirmation d'allumage",
	)
	scene.clock.set_speed(4)
	var before: int = scene.state.buildings.size()
	scene._advance_time(3.0)
	check(scene.state.buildings.size() > before, "le gouverneur pose un batiment")
	check(
		scene.toolbar.status_label.text.begins_with("Gouverneur pose : "),
		"statut de pose du gouverneur",
	)
	scene._handle_key(_key(KEY_G))
	check(not scene._governor.enabled, "G eteint le gouverneur")
	equal(
		scene.toolbar.status_label.text,
		ActionCopy.governor_off_line(),
		"confirmation d'arret",
	)
	scene.free()


func test_pause_freezes_time_and_animation_in_scene() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	scene.clock.set_speed(4)
	scene._process(0.5)
	equal(scene.worker_view.time_scale, 4.0, "4x : animation a 4x")
	var tick: int = scene.state.tick
	scene._handle_key(_key(KEY_SPACE))
	scene._process(3.0)
	equal(scene.state.tick, tick, "pause : le tick ne bouge plus")
	equal(scene.worker_view.time_scale, 0.0, "pause : animation a zero")
	scene._handle_key(_key(KEY_SPACE))
	scene._process(0.1)
	equal(scene.worker_view.time_scale, 4.0, "reprise : animation a 4x")
	scene.free()


func test_key_4_selects_the_water_source_tool() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	scene._handle_key(_key(KEY_4))
	equal(scene.toolbar.active_tool, "waterSource", "touche 4 : source d'eau")
	check(
		scene.toolbar.tool_button("waterSource").text.contains("Source d'eau"),
		"bouton source d'eau",
	)
	scene.free()


func test_key_8_selects_the_campfire_tool() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	scene._handle_key(_key(KEY_8))
	equal(scene.toolbar.active_tool, "campfire", "touche 8 : feu de camp")
	check(
		scene.toolbar.tool_button("campfire").text.contains("Feu de camp"),
		"bouton feu de camp",
	)
	scene.free()


func test_key_9_selects_the_healer_tool() -> void:
	var packed: PackedScene = load("res://main.tscn")
	check(packed != null, "main.tscn illisible")
	if packed == null:
		return
	var scene := packed.instantiate()
	scene._ready()
	scene._handle_key(_key(KEY_9))
	equal(scene.toolbar.active_tool, "healer", "touche 9 : guerisseur")
	check(
		scene.toolbar.tool_button("healer").text.contains("Cabane de guérisseur"),
		"bouton guerisseur",
	)
	scene.free()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event
