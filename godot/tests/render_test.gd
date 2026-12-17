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
		["campfire", 3, 1], ["healer", 4, 1], ["waterSource", 5, 0],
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
	check(view.get_node_or_null("Forest/SkirtsDark") is MultiMeshInstance3D, "bas des sapins")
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
	equal(state.buildings.size(), 12, "Centre, depot de depart et dix poses")
	equal(state.roads.size(), 1, "une route posee")
	if view.buildings == null or view.roads == null:
		view.free()
		return
	equal(view.buildings.counts.size(), 11, "onze types rendus")
	for type in [
		"colonyCenter", "depot", "residence", "gatheringHut",
		"huntingCamp", "well", "lumberCamp", "quarry", "campfire", "healer",
		"waterSource",
	]:
		check(view.buildings.counts.get(type, 0) >= 1, "type rendu : %s" % type)
	equal(view.buildings.counts.get("depot", 0), 2, "depot de depart et depot pose")
	equal(view.buildings.site_count, 10, "dix chantiers")
	check(view.get_node_or_null("Buildings/SiteFoundations") is MultiMeshInstance3D, "dalles de chantier")
	check(view.get_node_or_null("Buildings/SiteScaffolds") is MultiMeshInstance3D, "echafaudages")
	check(view.get_node_or_null("Buildings/SiteMaterials") is MultiMeshInstance3D, "materiaux")
	check(view.get_node_or_null("Buildings/ResidenceSiteRoofs") == null, "toit absent pendant le chantier")
	check(view.get_node_or_null("Buildings/ResidenceSiteWalls") == null, "murs absents sans travail")
	equal(view.roads.road_cell_count, 2, "deux cases de route")
	check(view.get_node_or_null("Roads/RoadCells") is MultiMeshInstance3D, "dalles de route")
	# Un second rafraichissement ne duplique ni les nœuds ni les compteurs.
	view.refresh(state)
	equal(view.get_child_count(), 5, "cinq familles apres rafraichissement")
	var foundations := view.get_node_or_null("Buildings/SiteFoundations") as MultiMeshInstance3D
	check(
		foundations != null and foundations.multimesh.instance_count == 10,
		"dix chantiers, dix dalles",
	)
	equal(view.buildings.counts.get("residence", 0), 1, "compteur non double")
	equal(view.roads.road_cell_count, 2, "routes non doublees")
	view.free()


func test_priority_site_shows_flag() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "flag-view", "width": 8, "height": 8, "blocked_cells": []})
	state.resources.wood = 50
	Commands.place_building(state, "colonyCenter", 2, 2)
	var placed := Commands.place_building(state, "residence", 2, 3)
	check(bool(placed["ok"]), "maison posee")
	if not bool(placed["ok"]):
		return
	var view := BuildingView.new()
	view.build(state)
	check(view.get_node_or_null("SitePriorityFlags") == null, "aucun drapeau sans priorite")
	var site: Building = state.buildings["building-1"]
	site.priority = true
	view.build(state)
	var flags := view.get_node_or_null("SitePriorityFlags") as MultiMeshInstance3D
	check(flags != null and flags.multimesh.instance_count == 1, "un drapeau prioritaire")
	check(view.get_node_or_null("SitePriorityPoles") is MultiMeshInstance3D, "mat du drapeau")
	site.priority = false
	view.build(state)
	check(view.get_node_or_null("SitePriorityFlags") == null, "drapeau retire")
	view.free()


func test_construction_site_shows_progress_and_completes() -> void:
	var state := GameState.new()
	state.world = World.create({"seed": "site-view", "width": 8, "height": 8, "blocked_cells": []})
	state.resources.wood = 50
	state.resources.stone = 10
	Commands.place_building(state, "colonyCenter", 2, 2)
	var placed := Commands.place_building(state, "residence", 2, 3)
	check(bool(placed["ok"]), "maison posee")
	if not bool(placed["ok"]):
		return
	var view := BuildingView.new()
	view.build(state)
	equal(view.site_count, 1, "un chantier")
	var foundations := view.get_node_or_null("SiteFoundations") as MultiMeshInstance3D
	check(foundations != null and foundations.multimesh.instance_count == 1, "une dalle")
	var posts := view.get_node_or_null("SiteScaffolds") as MultiMeshInstance3D
	check(posts != null and posts.multimesh.instance_count == 4, "quatre poteaux")
	var bars := view.get_node_or_null("SiteScaffoldBars") as MultiMeshInstance3D
	check(bars != null and bars.multimesh.instance_count == 4, "quatre barres")
	var piles := view.get_node_or_null("SiteMaterials") as MultiMeshInstance3D
	check(piles != null and piles.multimesh.instance_count == 2, "deux planches")
	check(view.get_node_or_null("ResidenceSiteWalls") == null, "aucun mur a la pose")
	check(view.get_node_or_null("ResidenceWorkWalls") == null, "pas encore operationnel")
	var site: Building = state.buildings["building-1"]
	site.travel_ticks_left = 0
	site.construction_ticks_left = 2
	view.build(state)
	var walls := view.get_node_or_null("ResidenceSiteWalls") as MultiMeshInstance3D
	check(walls != null and walls.multimesh.instance_count == 1, "murs qui montent")
	check(walls != null and walls.multimesh.mesh is BoxMesh, "murs en boite")
	var wall_height := float(BuildingView.SPECS["residence"]["wall"]["height"])
	var base := Vector3(2.5, 0.0, 3.5)
	var third := BuildingView.site_wall_transform(base, wall_height, 1.0 / 3.0)
	check(absf(third.basis.get_scale().y - 1.0 / 3.0) < 0.01, "mur au tiers du travail")
	check(absf(third.origin.y - wall_height / 6.0) < 0.01, "mur pose sur la dalle")
	var full := BuildingView.site_wall_transform(base, wall_height, 1.0)
	check(absf(full.basis.get_scale().y - 1.0) < 0.01, "mur plein a la fin")
	check(absf(full.origin.y - wall_height * 0.5) < 0.01, "mur plein au centre")
	site.status = "operational"
	site.construction_ticks_left = 0
	view.build(state)
	equal(view.site_count, 0, "plus de chantier")
	check(view.get_node_or_null("ResidenceWorkWalls") is MultiMeshInstance3D, "murs finis")
	check(view.get_node_or_null("ResidenceWorkRoofs") is MultiMeshInstance3D, "toit pose")
	check(view.get_node_or_null("SiteFoundations") == null, "dalle retiree")
	check(view.get_node_or_null("SiteScaffolds") == null, "echafaudage retire")
	check(view.get_node_or_null("ResidenceSiteWalls") == null, "murs de chantier retires")
	view.free()


func test_markers_use_animal_bush_and_rock_models() -> void:
	var state := _opening_state()
	var view := MarkerView.new()
	view.build(state)
	equal(view.forage_count, 16, "buissons")
	equal(view.berry_count, 64, "quatre baies par buisson")
	equal(view.game_count, 6, "six cerfs")
	equal(view.stone_count, 6, "six tas de pierre")
	for node_name in [
		"Forage", "ForageLight", "ForageBerries", "Game", "GameHeads",
		"GameNecks", "GameLegs", "GameAntlers", "GameTails", "Stone", "StoneSmall",
	]:
		check(view.get_node_or_null(node_name) is MultiMeshInstance3D, "modele present : %s" % node_name)
	var dark := view.get_node_or_null("Forage") as MultiMeshInstance3D
	check(dark != null and dark.multimesh.instance_count == 32, "deux masses sombres par buisson")
	var legs := view.get_node_or_null("GameLegs") as MultiMeshInstance3D
	check(legs != null and legs.multimesh.instance_count == 24, "quatre pattes par cerf")
	var antlers := view.get_node_or_null("GameAntlers") as MultiMeshInstance3D
	check(antlers != null and antlers.multimesh.instance_count == 24, "quatre bois par cerf")
	var small := view.get_node_or_null("StoneSmall") as MultiMeshInstance3D
	check(small != null and small.multimesh.instance_count == 12, "deux petits rochers par tas")
	var first := MarkerView.deer_body_transform(Vector3(1.5, 0.0, 2.5), "1,2", "render")
	check(first.origin.y > 0.2 and first.origin.y < 0.6, "cerf au-dessus du sol")
	check(first.basis.get_scale().x > first.basis.get_scale().y, "corps allonge")
	var second := MarkerView.deer_body_transform(Vector3(1.5, 0.0, 2.5), "1,2", "render")
	check(first.is_equal_approx(second), "modele deterministe")
	var terrain := TerrainView.new()
	terrain.build(state.world, WorldContent.WORLD_CONFIG["blocked_cells"])
	var extra := terrain.get_node_or_null("ObstaclesSmall") as MultiMeshInstance3D
	check(
		extra != null and extra.multimesh.instance_count == terrain.obstacle_count * 2,
		"deux rochers d'appoint par obstacle",
	)
	terrain.free()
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
