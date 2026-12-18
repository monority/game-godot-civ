extends "res://tests/test_case.gd"
## Ouverture reelle sur la carte Godot : kit de depart, Centre et depot,
## gisements de la carte.


func test_game_opening_builds_real_age_one_state() -> void:
	var cell := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(cell.x, cell.y)
	check(state.world != null, "monde cree")
	if state.world == null:
		return
	check(state.world.in_bounds(cell.x, cell.y), "case du Centre sur la carte")
	check(not state.world.is_blocked(cell.x, cell.y), "case du Centre libre")
	equal(state.world.width, 24, "largeur")
	equal(state.world.seed, "nova-default", "graine")
	equal(state.tick, 0, "tick initial")
	equal(state.population, 5, "population du kit")
	equal(state.resources.food, 0, "nourriture du kit")
	equal(state.resources.water, 0, "eau du kit")
	equal(state.resources.wood, 30, "bois du kit")
	equal(state.resources.planks, 0, "planches du kit")
	equal(state.wood_deposits.size(), 8, "bois")
	equal(state.stone_deposits.size(), 6, "pierres")
	equal(state.food_deposits.size(), 22, "nourriture")
	equal(state.buildings.size(), 2, "Centre et depot")
	var center: Building = state.buildings.get(Building.COLONY_CENTER_ID)
	check(center != null, "Centre pose")
	var depot: Building = state.buildings.get(Building.STARTING_DEPOT_ID)
	check(depot != null, "depot de depart pose")
	if center == null or depot == null:
		return
	equal(center.type, "colonyCenter", "type du Centre")
	equal(center.x, cell.x, "x du Centre")
	equal(center.y, cell.y, "y du Centre")
	equal(center.status, "operational", "Centre operationnel")
	equal(center.construction_ticks_left, 0, "Centre sans chantier")
	equal(depot.type, "depot", "type du depot")
	equal(depot.status, "operational", "depot operationnel")
	equal(depot.construction_ticks_left, 0, "depot sans chantier")
	equal(
		absi(depot.x - center.x) + absi(depot.y - center.y),
		1,
		"depot voisin du Centre",
	)
	check(not state.world.is_blocked(depot.x, depot.y), "depot hors case bloquee")
	var key := Cells.cell_key(depot.x, depot.y)
	check(
		not state.wood_deposits.has(key)
		and not state.stone_deposits.has(key)
		and not state.food_deposits.has(key),
		"depot hors gisement",
	)
