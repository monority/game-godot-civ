extends "res://tests/test_case.gd"
## Vues de rendu primitif : terrain, foret libre, reperes de gisements,
## batiments de l'age 1, routes, rafraichissement de la vue.

func _opening_state() -> GameState:
	var cell := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(cell.x, cell.y)


func _render_state() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "render", "width": 8, "height": 8, "blocked_cells": []})
	state.resources.wood = 100
	state.resources.stone = 100
	Commands.place_building(state, "colonyCenter", 4, 4)
	for item in [
		["residence", 0, 0], ["gatheringHut", 1, 0], ["huntingCamp", 2, 0],
		["well", 3, 0], ["lumberCamp", 0, 1], ["quarry", 1, 1], ["depot", 2, 1],
	]:
		Commands.place_building(state, item[0], item[1], item[2])
	Commands.place_roads(state, ["3,2", "4,2"])
	return state


func test_terrain_view_builds_mountains_and_obstacles() -> void:
	var state := _opening_state()
	check(state.world != null, "monde cree")
	if state.world == null:
		return
	var terrain := TerrainView.new()
	terrain.build(state.world, WorldContent.WORLD_CONFIG["blocked_cells"])
	equal(terrain.mountain_count, 35, "pics de massif")
	equal(
		terrain.obstacle_count,
		state.world.blocked_cells.size() - 35,
		"rochers d'obstacles",
	)
	check(terrain.get_node_or_null("Ground") is MeshInstance3D, "sol present")
	check(terrain.get_node_or_null("TilesLight") is MultiMeshInstance3D, "damier clair")
	check(terrain.get_node_or_null("TilesDark") is MultiMeshInstance3D, "damier sombre")
	var mountains := terrain.get_node_or_null("Mountains")
	check(mountains is MultiMeshInstance3D, "massifs presents")
	if mountains is MultiMeshInstance3D:
		equal(mountains.multimesh.instance_count, 35, "instances de massif")
	terrain.free()


func test_forest_spots_are_free_deterministic_and_off_grid() -> void:
	var state := _opening_state()
	check(state.world != null, "monde cree")
	if state.world == null:
		return
	var forests: Array = WorldContent.WORLD_CONFIG["forests"]
	var first := ForestView.tree_spots(state.world, forests)
	var second := ForestView.tree_spots(state.world, forests)
	var expected := 0
	for zone in forests:
		expected += int(zone["trees"])
	check(expected > 0, "zones de foret non vides")
	equal(first.size(), expected, "un arbre par place prevue")
	same_check(first, second, "positions deterministes")
	var off_grid := 0
	for spot in first:
		var x := float(spot["x"])
		var y := float(spot["y"])
		check(
			x > 0.0 and y > 0.0 and x < float(state.world.width) and y < float(state.world.height),
			"arbre sur la carte",
		)
		check(not state.world.is_blocked(floori(x), floori(y)), "arbre hors case bloquee")
		if absf(x - floorf(x) - 0.5) > 0.01 or absf(y - floorf(y) - 0.5) > 0.01:
			off_grid += 1
	equal(off_grid, first.size(), "arbres hors grille")
	var blocked_zone := [
		{"x": 16.5, "y": 20.5, "radius_x": 0.2, "radius_y": 0.2, "trees": 5},
	]
	equal(
		ForestView.tree_spots(state.world, blocked_zone).size(),
		0,
		"aucun arbre sur un massif",
	)


func test_world_view_builds_terrain_forest_and_markers() -> void:
	var state := _opening_state()
	var view := WorldView.new()
	view.refresh(state)
	check(view.get_node_or_null("Terrain") is TerrainView, "terrain present")
	check(view.get_node_or_null("Forest") is ForestView, "foret presente")
	check(view.get_node_or_null("Buildings") is BuildingView, "batiments presents")
	check(view.get_node_or_null("Roads") is RoadView, "routes presentes")
	check(view.get_node_or_null("Markers") is MarkerView, "reperes presents")
	if view.terrain == null or view.forest == null or view.markers == null:
		view.free()
		return
	equal(view.terrain.mountain_count, 35, "massifs")
	equal(view.forest.tree_count, 50, "arbres")
	equal(view.markers.forage_count, 16, "cueillettes")
	equal(view.markers.game_count, 6, "gibiers")
	equal(view.markers.stone_count, 6, "pierres")
	check(view.get_node_or_null("Forest/Trunks") is MultiMeshInstance3D, "troncs")
	check(view.get_node_or_null("Markers/Game") is MultiMeshInstance3D, "jetons gibier")
	check(view.buildings != null, "vue des batiments")
	if view.buildings != null:
		equal(view.buildings.counts.get("colonyCenter", 0), 1, "Centre de colonie")
		equal(view.buildings.counts.get("depot", 0), 1, "depot de depart")
		equal(view.buildings.site_count, 0, "aucun chantier a l'ouverture")
	check(
		view.get_node_or_null("Buildings/ColonyCenterWorkWalls") is MultiMeshInstance3D,
		"murs du Centre",
	)
	view.free()


func test_age_one_buildings_roads_and_refresh() -> void:
	var state := _render_state()
	var view := WorldView.new()
	view.refresh(state)
	equal(state.buildings.size(), 9, "Centre, depot de depart et sept poses")
	equal(state.roads.size(), 1, "une route posee")
	if view.buildings == null or view.roads == null:
		view.free()
		return
	equal(view.buildings.counts.size(), 8, "huit types rendus")
	for type in [
		"colonyCenter", "depot", "residence", "gatheringHut",
		"huntingCamp", "well", "lumberCamp", "quarry",
	]:
		check(view.buildings.counts.get(type, 0) >= 1, "type rendu : %s" % type)
	equal(view.buildings.counts.get("depot", 0), 2, "depot de depart et depot pose")
	equal(view.buildings.site_count, 7, "sept chantiers")
	check(view.get_node_or_null("Buildings/ResidenceSiteWalls") is MultiMeshInstance3D, "murs maison")
	check(view.get_node_or_null("Buildings/ResidenceSiteRoofs") is MultiMeshInstance3D, "toit maison")
	check(view.get_node_or_null("Buildings/WellSiteRoofs") is MultiMeshInstance3D, "toit puits")
	var quarry_roofs := view.get_node_or_null("Buildings/QuarrySiteRoofs")
	check(quarry_roofs == null, "carriere sans toit")
	var well_walls := view.get_node_or_null("Buildings/WellSiteWalls") as MultiMeshInstance3D
	check(well_walls != null and well_walls.multimesh.mesh is CylinderMesh, "puits en cylindre")
	equal(view.roads.road_cell_count, 2, "deux cases de route")
	check(view.get_node_or_null("Roads/RoadCells") is MultiMeshInstance3D, "dalles de route")
	# Un second rafraichissement ne duplique ni les nœuds ni les compteurs.
	view.refresh(state)
	equal(view.get_child_count(), 5, "cinq familles apres rafraichissement")
	check(view.get_node_or_null("Buildings/ResidenceSiteWalls") is MultiMeshInstance3D, "maison unique")
	equal(view.buildings.counts.get("residence", 0), 1, "compteur non double")
	equal(view.roads.road_cell_count, 2, "routes non doublees")
	view.free()


func test_selection_view_marks_moves_and_clears_cell() -> void:
	var view := SelectionView.new()
	check(not view.is_shown(), "aucun repere au depart")
	view.show_cell(Vector2i(3, 4))
	check(view.is_shown(), "repere affiche")
	equal(view.visible_cell, Vector2i(3, 4), "case marquee")
	var marker := view.get_node_or_null("Marker") as Node3D
	check(marker != null, "nœud Marker present")
	if marker == null:
		view.free()
		return
	equal(marker.position, Vector3(3.5, 0.0, 4.5), "repere centre sur la case")
	check(marker.visible, "repere visible")
	var frame := marker.get_node_or_null("Frame") as MultiMeshInstance3D
	check(frame != null, "cadre present")
	if frame != null:
		equal(frame.multimesh.instance_count, 4, "quatre barres de cadre")
	check(marker.get_node_or_null("Pin") is MeshInstance3D, "jeton present")
	view.show_cell(Vector2i(5, 1))
	equal(marker.position, Vector3(5.5, 0.0, 1.5), "repere deplace")
	equal(view.get_child_count(), 1, "un seul repere apres deplacement")
	view.clear()
	check(not view.is_shown(), "repere efface")
	check(not marker.visible, "repere masque")
	view.free()
