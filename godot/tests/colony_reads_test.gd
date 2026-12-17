extends "res://tests/test_case.gd"
## Lectures du gouverneur age 1 : la terre partagee n'est comptee qu'une fois,
## un poste operationnel ne compte que s'il travaille, et les porteurs de
## chauffage prennent leurs mains avant tout nouveau poste.

func _fresh() -> GameState:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	return GameOpening.build(center.x, center.y)


func _add(state: GameState, id: String, type: String, x: int, y: int) -> Building:
	var building := Building.create_building(id, type, x, y)
	state.buildings[id] = building
	return building


func _building_of_type(state: GameState, type: String) -> Building:
	for building: Building in state.buildings.values():
		if building.type == type:
			return building
	return null


## Une case de cueillette et ses deux voisines gauche et droite : les deux
## huttes posees dessus partagent la meme terre.
func _shared_hut_cells(state: GameState) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for key in state.food_deposits:
		var deposit: Deposit = state.food_deposits[key]
		if FoodGrounds.ground_kind(deposit) != "forage":
			continue
		var target := Cells.parse_cell_key(key)
		var left := Vector2i(target.x - 1, target.y)
		var right := Vector2i(target.x + 1, target.y)
		if not state.world.in_bounds(left.x, left.y) or not state.world.in_bounds(right.x, right.y):
			continue
		cells.append(target)
		cells.append(left)
		cells.append(right)
		return cells
	return cells


func test_overlapping_huts_count_shared_ground_once() -> void:
	var state := _fresh()
	state.gather_rare_rate = 0.0
	var cells := _shared_hut_cells(state)
	check(cells.size() == 3, "case de cueillette partagee")
	if cells.size() < 3:
		return
	for deposit: Deposit in state.food_deposits.values():
		deposit.remaining = 0
	var shared: Deposit = state.food_deposits[Cells.cell_key(cells[0].x, cells[0].y)]
	shared.remaining = 4
	_add(state, "hut-a", "gatheringHut", cells[1].x, cells[1].y)
	_add(state, "hut-b", "gatheringHut", cells[2].x, cells[2].y)
	equal(ColonyReads.food_ground_left(state), 4, "terre partagee comptee une fois")
	equal(ColonyReads.food_supply_per_tick(state), 5, "4 unites prises par un poste + le Centre")
	shared.remaining = 40
	equal(ColonyReads.food_ground_left(state), 40, "terre abondante comptee une fois")
	equal(ColonyReads.food_supply_per_tick(state), 17, "deux rendements de 8 + le Centre")


func test_only_working_posts_count_for_food_and_wood() -> void:
	var state := _fresh()
	state.gather_rare_rate = 0.0
	var hut_site := SiteFinder.find(state, "gatheringHut")
	check(hut_site != null, "case de cueillette")
	if hut_site == null:
		return
	Commands.place_building(state, "gatheringHut", hut_site.cell.x, hut_site.cell.y)
	var hut := _building_of_type(state, "gatheringHut")
	check(hut != null, "hutte posee")
	if hut == null:
		return
	equal(ColonyReads.food_supply_per_tick(state), 9, "chantier decide : 8 + le Centre")
	hut.status = "operational"
	hut.staffed = false
	equal(ColonyReads.food_supply_per_tick(state), 1, "operationnelle non dotee : le Centre seul")
	hut.active = false
	hut.staffed = true
	equal(ColonyReads.food_supply_per_tick(state), 1, "operationnelle inactive : le Centre seul")
	hut.active = true
	equal(ColonyReads.food_supply_per_tick(state), 9, "operationnelle, active et dotee : 8 + le Centre")
	state.resources.stone = 10
	var camp_site := SiteFinder.find(state, "lumberCamp")
	check(camp_site != null, "case de camp")
	if camp_site == null:
		return
	Commands.place_building(state, "lumberCamp", camp_site.cell.x, camp_site.cell.y)
	var camp := _building_of_type(state, "lumberCamp")
	check(camp != null, "camp pose")
	if camp == null:
		return
	equal(ColonyReads.wood_per_tick(state), 2, "camp en chantier : prevu")
	camp.status = "operational"
	camp.staffed = false
	equal(ColonyReads.wood_per_tick(state), 0, "camp non dote : aucun bois")
	camp.staffed = true
	camp.active = false
	equal(ColonyReads.wood_per_tick(state), 0, "camp inactif : aucun bois")
	camp.active = true
	equal(ColonyReads.wood_per_tick(state), 2, "camp actif et dote : 2 bois")


func test_has_hands_reserves_heating_carriers() -> void:
	var state := _fresh()
	state.population = 2
	var source := _add(state, "source-a", "waterSource", 5, 4)
	source.status = "operational"
	var spring := GovernorScore.choose(state, 10)
	check(spring != null and spring.action == "food", "sans maison : aucune main reservee")
	var house := _add(state, "house-a", "residence", 4, 4)
	house.status = "operational"
	check(GovernorScore.choose(state, 10) == null, "maison active : une main gardee hors automne")
	state.tick = 60
	equal(Heating.carrier_count(state), 1, "un porteur de chauffage en automne")
	check(GovernorScore.choose(state, 10) == null, "main prise par le porteur : plus de poste")
