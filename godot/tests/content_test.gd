extends "res://tests/test_case.gd"
## Comparaison de la couche `content` a l'oracle TypeScript
## (`tests/fixtures/content_oracle.json`, ecrit par
## tools/godot/gen-content-oracle.mjs).

func test_building_catalog_matches_oracle() -> void:
	same_check(BuildingContent.DEFINITIONS, oracle("content")["buildings"], "catalogue des batiments")


func test_building_prices_match_oracle() -> void:
	for row in oracle("content")["material_costs"]:
		var cost: Dictionary = PriceContent.building_material_cost(row["type"], int(row["age"]))
		same_check(
			cost,
			{"wood": row["wood"], "planks": row["planks"]},
			"materiaux %s age %s" % [row["type"], row["age"]],
		)
	for row in oracle("content")["stone_costs"]:
		same_check(
			PriceContent.building_stone_cost(row["type"], int(row["age"])),
			row["stone"],
			"pierre %s age %s" % [row["type"], row["age"]],
		)


func test_buildings_requiring_tech_matches_oracle() -> void:
	for tech_id in oracle("content")["requiring_tech"]:
		same_check(
			BuildingContent.requiring_tech(tech_id),
			oracle("content")["requiring_tech"][tech_id],
			"batiments de %s" % tech_id,
		)


func test_tech_catalog_matches_oracle() -> void:
	same_check(TechContent.DEFINITIONS, oracle("content")["techs"], "catalogue des technologies")


func test_progression_matches_oracle() -> void:
	var expected: Dictionary = oracle("content")["progression"]
	same_check(ProgressionContent.STARTING_AGE, expected["starting_age"], "age de depart")
	same_check(ProgressionContent.max_age(), expected["max_age"], "age maximum")
	same_check(ProgressionContent.AGE_NAMES, expected["age_names"], "noms des ages")
	same_check(ProgressionContent.AGE_MILESTONES, expected["age_milestones"], "jalons des ages")


func test_residence_matches_oracle() -> void:
	var expected: Dictionary = oracle("content")["residence"]
	same_check(ResidenceContent.LEVELS, expected["levels"], "paliers de residence")
	same_check(ResidenceContent.STARTING_LEVEL, expected["starting_level"], "palier de depart")
	same_check(ResidenceContent.max_level(), expected["max_level"], "palier maximum")
	for row in expected["definitions"]:
		same_check(
			ResidenceContent.level_definition(int(row["level"])),
			row["definition"],
			"palier %s" % row["level"],
		)


func test_small_constants_match_oracle() -> void:
	var data := oracle("content")
	same_check(ResearchContent.SPEED, data["research"], "research speed")
	var conservation: Dictionary = data["conservation"]
	same_check(
		ConservationContent.FOOD_SPOILAGE_RATE_PER_TICK,
		conservation["food_spoilage_rate_per_tick"],
		"perte par tick",
	)
	same_check(
		ConservationContent.LEAN_SEASON_SPOILAGE_SURCHARGE,
		conservation["lean_season_spoilage_surcharge"],
		"surcharge de saison maigre",
	)
	var heating: Dictionary = data["heating"]
	same_check(HeatingContent.HOUSE_CHEST_WOOD_BY_AGE, heating["house_chest_wood_by_age"], "coffre")
	same_check(
		HeatingContent.WOOD_PER_CARRIER_PER_TICK,
		heating["wood_per_carrier_per_tick"],
		"bois par porteur",
	)
	same_check(HeatingContent.HOUSES_PER_CARRIER, heating["houses_per_carrier"], "maisons par porteur")
	same_check(
		HeatingContent.POPULATION_PER_CARRIER,
		heating["population_per_carrier"],
		"habitants par porteur",
	)
	same_check(
		HeatingContent.HEATING_SATISFACTION_BONUS,
		heating["heating_satisfaction_bonus"],
		"bonus de chauffage",
	)
	var roads: Dictionary = data["roads"]
	same_check(RoadContent.ROAD_MONEY_COST_PER_CELL, roads["money_cost_per_cell"], "prix route")
	for row in roads["costs"]:
		same_check(
			RoadContent.money_cost_per_cell(int(row["age"])),
			row["cost"],
			"route age %s" % row["age"],
		)


func test_seasons_gathering_and_openings_match_oracle() -> void:
	var data := oracle("content")
	var seasons: Dictionary = data["seasons"]
	same_check(SeasonContent.SEASON_LENGTH_TICKS, seasons["length_ticks"], "duree saison")
	same_check(SeasonContent.SEASONS, seasons["seasons"], "saisons")
	same_check(
		SeasonContent.LEAN_SEASON_IDLE_FARM_SHARE,
		seasons["lean_idle_farm_share"],
		"part de fermes au repos",
	)
	same_check(
		SeasonContent.LEAN_SEASON_AFFORDABLE_STOCK_SHARE,
		seasons["lean_affordable_stock_share"],
		"part de stock abordable",
	)
	var gathering: Dictionary = data["gathering"]
	same_check(
		GatheringContent.FOOD_GROUND_AMOUNT_PER_CELL,
		gathering["food_ground_amount_per_cell"],
		"terrain de cueillette",
	)
	same_check(GatheringContent.D2_FOOD_GROUNDS, gathering["d2_food_grounds"], "terrains de depart")
	same_check(
		GatheringContent.GAME_GROUND_AMOUNT_PER_CELL,
		gathering["game_ground_amount_per_cell"],
		"terrain de gibier",
	)
	same_check(
		GatheringContent.GAME_REPRODUCTION_MIN_SHARE,
		gathering["game_reproduction_min_share"],
		"part de reproduction",
	)
	same_check(
		GatheringContent.FOOD_PER_HUNTING_CAMP_PER_TICK,
		gathering["food_per_hunting_camp_per_tick"],
		"rendement du camp de chasseurs",
	)
	same_check(GatheringContent.GAME_HERD_RANGE, gathering["game_herd_range"], "rayon du troupeau")
	same_check(
		GatheringContent.GAME_HERD_MOVE_EVERY,
		gathering["game_herd_move_every"],
		"periode du troupeau",
	)
	same_check(
		GatheringContent.GAME_HERD_MOVE_CHANCE,
		gathering["game_herd_move_chance"],
		"chance de pas du troupeau",
	)
	same_check(
		GatheringContent.FOOD_GROUND_REGROWTH_TICKS,
		gathering["food_ground_regrowth_ticks"],
		"repousse de la cueillette",
	)
	same_check(
		GatheringContent.FOOD_GROUND_WINTER_REGROWTH_TICKS,
		gathering["food_ground_winter_regrowth_ticks"],
		"repousse en hiver",
	)


func test_openings_and_water_match_oracle() -> void:
	var data := oracle("content")
	same_check(OpeningContent.D2_OPENING, data["openings"]["d2_opening"], "ouverture D2")
	same_check(OpeningContent.START_KIT, data["openings"]["start_kit"], "kit de depart")
	for level in data["water_labels"]:
		same_check(
			WaterContent.pressure_level_label(level),
			data["water_labels"][level],
			"libelle d'eau %s" % level,
		)


## La carte Godot n'est plus la carte TS (decision du proprietaire) : on
## verifie ses invariants a la place.
func test_world_map_is_sound() -> void:
	var config := WorldContent.WORLD_CONFIG
	equal(config["seed"], "nova-default", "graine de la carte")
	equal(config["width"], 24, "largeur de la carte")
	equal(config["height"], 24, "hauteur de la carte")
	equal(config["blocked_cells"].size(), 35, "cases de massif")
	var world := World.create(config)
	check(world != null, "monde cree")
	if world == null:
		return
	var wood := Deposits.normalize(config["wood_deposits"])
	var stone := Deposits.normalize(config["stone_deposits"])
	var food := Deposits.normalize(config["food_deposits"])
	equal(wood.size(), 8, "8 bois")
	equal(stone.size(), 6, "6 pierres")
	equal(food.size(), 22, "16 cueillettes et 6 gibiers")
	var forage := 0
	var game := 0
	for key in food:
		var deposit: Deposit = food[key]
		if deposit.kind == "game":
			game += 1
			equal(deposit.home, key, "%s : aire du gibier" % key)
		else:
			forage += 1
	equal(forage, 16, "16 cueillettes")
	equal(game, 6, "6 gibiers")
	var cells := _all_deposit_cells(config)
	equal(cells.size(), 36, "36 cases de gisement distinctes")
	_check_world_deposit_cells(world, config, cells)


func _all_deposit_cells(config: Dictionary) -> Dictionary:
	var cells := {}
	for field in ["wood_deposits", "stone_deposits", "food_deposits"]:
		for key in Deposits.normalize(config[field]):
			cells[key] = true
	return cells


func _has_free_neighbor(world: World, cells: Dictionary, x: int, y: int) -> bool:
	for cell in Cells.orthogonal_neighbors(x, y):
		if not world.in_bounds(cell.x, cell.y) or world.is_blocked(cell.x, cell.y):
			continue
		if not cells.has(Cells.cell_key(cell.x, cell.y)):
			return true
	return false


func _check_world_deposit_cells(world: World, config: Dictionary, cells: Dictionary) -> void:
	var mountains := cell_set(config["blocked_cells"])
	for key in cells:
		var cell := Cells.parse_cell_key(str(key))
		check(world.in_bounds(cell.x, cell.y), "%s : gisement sur la carte" % key)
		check(not world.is_blocked(cell.x, cell.y), "%s : gisement hors case bloquee" % key)
		check(_has_free_neighbor(world, cells, cell.x, cell.y), "%s : voisine libre" % key)
	for key in Deposits.normalize(config["stone_deposits"]):
		var cell := Cells.parse_cell_key(str(key))
		var at_foot := false
		for neighbor in Cells.orthogonal_neighbors(cell.x, cell.y):
			if mountains.has(Cells.cell_key(neighbor.x, neighbor.y)):
				at_foot = true
		check(at_foot, "%s : pierre au pied d'un massif" % key)
