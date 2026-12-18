extends "res://tests/test_case.gd"
## Route d'acces du gouverneur, age 1 : le chemin relie le Centre au poste,
## reste contigu et valide, raccourcit le trajet, et aucune route posee par le
## gouverneur ne reste isolee du reseau.

func _fresh() -> GameState:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(center.x, center.y)


func _center_square(center: Vector2i) -> Dictionary:
	var square := {}
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			square[Cells.cell_key(center.x + dx, center.y + dy)] = true
	return square


func test_site_finder_returns_a_connected_road_path() -> void:
	var state := _fresh()
	state.resources.stone = 10
	var quarry := SiteFinder.find(state, "quarry")
	check(quarry != null, "carriere trouvee")
	if quarry == null:
		return
	check(not quarry.road_cells.is_empty(), "chemin de routes non vide")
	var center := ConstructionTravel.colony_center_cell(state)
	var first := quarry.road_cells[0]
	check(
		Network.is_adjacent_to_cells(_center_square(center), first.x, first.y),
		"le chemin part du carre du Centre",
	)
	var keys: Array[String] = []
	for index in quarry.road_cells.size():
		var cell := quarry.road_cells[index]
		if index > 0:
			var previous := quarry.road_cells[index - 1]
			var gap := absi(cell.x - previous.x) + absi(cell.y - previous.y)
			check(gap == 1, "chemin contigu (%d,%d)" % [cell.x, cell.y])
		keys.append(Cells.cell_key(cell.x, cell.y))
	var last := quarry.road_cells[quarry.road_cells.size() - 1]
	var reach := absi(last.x - quarry.cell.x) + absi(last.y - quarry.cell.y)
	check(reach == 1, "le chemin finit voisin du poste")
	check(bool(Placement.validate_roads(state, keys)["ok"]), "chemin valide")
	check(bool(Commands.place_roads(state, keys)["ok"]), "chemin pose")
	var access := JobsAccess.village_access_cells(state)
	check(
		Network.is_adjacent_to_cells(access, quarry.cell.x, quarry.cell.y),
		"poste relie au reseau d'acces",
	)
	var walk := absi(quarry.cell.x - center.x) + absi(quarry.cell.y - center.y)
	var fast := ConstructionTravel.travel_ticks(state, quarry.cell.x, quarry.cell.y)
	check(fast < walk, "trajet raccourci par la route (%d < %d)" % [fast, walk])


func _all_roads_connected(state: GameState) -> bool:
	var center := ConstructionTravel.colony_center_cell(state)
	if center == SiteFinder.NO_CELL:
		return state.roads.is_empty()
	var roads := Road.all_road_cells(state.roads)
	if roads.is_empty():
		return true
	var seen := {}
	var queue: Array[Vector2i] = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var square := Vector2i(center.x + dx, center.y + dy)
			for neighbor in Cells.orthogonal_neighbors(square.x, square.y):
				var key := Cells.cell_key(neighbor.x, neighbor.y)
				if roads.has(key) and not seen.has(key):
					seen[key] = true
					queue.append(neighbor)
	var index := 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
			var key := Cells.cell_key(neighbor.x, neighbor.y)
			if roads.has(key) and not seen.has(key):
				seen[key] = true
				queue.append(neighbor)
	return seen.size() == roads.size()


func test_governor_roads_stay_connected_to_the_village() -> void:
	var state := _fresh()
	var governor := Governor.new()
	for _turn in range(160):
		Simulation.step_simulation(state)
		governor.play_turn(state)
	var roads := Road.all_road_cells(state.roads)
	check(roads.size() > 1, "le gouverneur a pose un chemin de routes (%d)" % roads.size())
	check(_all_roads_connected(state), "aucune route isolee du reseau")
	var quarry: Building = null
	for building: Building in state.buildings.values():
		if building.type == "quarry":
			quarry = building
	check(quarry != null, "une carriere posee")
	if quarry != null:
		var access := JobsAccess.village_access_cells(state)
		check(
			Network.is_adjacent_to_cells(access, quarry.x, quarry.y),
			"la carriere est reliee par la route",
		)
	check(GameAudit.check(state).is_empty(), "etat sain")
