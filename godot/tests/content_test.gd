extends "res://tests/test_case.gd"
## Comparaison de la couche `content` a l'oracle TypeScript
## (`tests/fixtures/content_oracle.json`, ecrit par
## tools/godot/gen-content-oracle.mjs).
##
## Le JSON de Godot relit tous les nombres en flottants : `_same` compare
## dictionnaires et tableaux en profondeur et accepte `1 == 1.0`, sans accepter
## un nombre a la place d'un texte ni un champ manquant.

var _oracle_cache: Dictionary = {}


func _oracle() -> Dictionary:
	if _oracle_cache.is_empty():
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://tests/fixtures/content_oracle.json")
		)
		check(parsed is Dictionary, "oracle content illisible")
		if parsed is Dictionary:
			_oracle_cache = parsed
	return _oracle_cache


func _same(actual: Variant, expected: Variant) -> bool:
	if actual is Dictionary and expected is Dictionary:
		if actual.size() != expected.size():
			return false
		for key in expected:
			if not actual.has(key) or not _same(actual[key], expected[key]):
				return false
		return true
	if actual is Array and expected is Array:
		if actual.size() != expected.size():
			return false
		for index in actual.size():
			if not _same(actual[index], expected[index]):
				return false
		return true
	return actual == expected


func _same_check(actual: Variant, expected: Variant, message: String) -> void:
	check(_same(actual, expected), "%s (oracle %s, obtenu %s)" % [message, str(expected), str(actual)])


func test_building_catalog_matches_oracle() -> void:
	_same_check(BuildingContent.DEFINITIONS, _oracle()["buildings"], "catalogue des batiments")


func test_building_prices_match_oracle() -> void:
	for row in _oracle()["material_costs"]:
		var cost: Dictionary = PriceContent.building_material_cost(row["type"], int(row["age"]))
		_same_check(
			cost,
			{"wood": row["wood"], "planks": row["planks"]},
			"materiaux %s age %s" % [row["type"], row["age"]],
		)
	for row in _oracle()["stone_costs"]:
		_same_check(
			PriceContent.building_stone_cost(row["type"], int(row["age"])),
			row["stone"],
			"pierre %s age %s" % [row["type"], row["age"]],
		)


func test_buildings_requiring_tech_matches_oracle() -> void:
	for tech_id in _oracle()["requiring_tech"]:
		_same_check(
			BuildingContent.requiring_tech(tech_id),
			_oracle()["requiring_tech"][tech_id],
			"batiments de %s" % tech_id,
		)


func test_tech_catalog_matches_oracle() -> void:
	_same_check(TechContent.DEFINITIONS, _oracle()["techs"], "catalogue des technologies")


func test_progression_matches_oracle() -> void:
	var expected: Dictionary = _oracle()["progression"]
	_same_check(ProgressionContent.STARTING_AGE, expected["starting_age"], "age de depart")
	_same_check(ProgressionContent.max_age(), expected["max_age"], "age maximum")
	_same_check(ProgressionContent.AGE_NAMES, expected["age_names"], "noms des ages")
	_same_check(ProgressionContent.AGE_MILESTONES, expected["age_milestones"], "jalons des ages")


func test_residence_matches_oracle() -> void:
	var expected: Dictionary = _oracle()["residence"]
	_same_check(ResidenceContent.LEVELS, expected["levels"], "paliers de residence")
	_same_check(ResidenceContent.STARTING_LEVEL, expected["starting_level"], "palier de depart")
	_same_check(ResidenceContent.max_level(), expected["max_level"], "palier maximum")
	for row in expected["definitions"]:
		_same_check(
			ResidenceContent.level_definition(int(row["level"])),
			row["definition"],
			"palier %s" % row["level"],
		)


func test_small_constants_match_oracle() -> void:
	var oracle := _oracle()
	_same_check(ResearchContent.SPEED, oracle["research"], "research speed")
	var conservation: Dictionary = oracle["conservation"]
	_same_check(
		ConservationContent.FOOD_SPOILAGE_RATE_PER_TICK,
		conservation["food_spoilage_rate_per_tick"],
		"perte par tick",
	)
	_same_check(
		ConservationContent.LEAN_SEASON_SPOILAGE_SURCHARGE,
		conservation["lean_season_spoilage_surcharge"],
		"surcharge de saison maigre",
	)
	var heating: Dictionary = oracle["heating"]
	_same_check(HeatingContent.HOUSE_CHEST_WOOD_BY_AGE, heating["house_chest_wood_by_age"], "coffre")
	_same_check(
		HeatingContent.WOOD_PER_CARRIER_PER_TICK,
		heating["wood_per_carrier_per_tick"],
		"bois par porteur",
	)
	_same_check(HeatingContent.HOUSES_PER_CARRIER, heating["houses_per_carrier"], "maisons par porteur")
	_same_check(
		HeatingContent.POPULATION_PER_CARRIER,
		heating["population_per_carrier"],
		"habitants par porteur",
	)
	_same_check(
		HeatingContent.HEATING_SATISFACTION_BONUS,
		heating["heating_satisfaction_bonus"],
		"bonus de chauffage",
	)
	var roads: Dictionary = oracle["roads"]
	_same_check(RoadContent.ROAD_MONEY_COST_PER_CELL, roads["money_cost_per_cell"], "prix route")
	for row in roads["costs"]:
		_same_check(
			RoadContent.money_cost_per_cell(int(row["age"])),
			row["cost"],
			"route age %s" % row["age"],
		)


func test_seasons_gathering_and_openings_match_oracle() -> void:
	var oracle := _oracle()
	var seasons: Dictionary = oracle["seasons"]
	_same_check(SeasonContent.SEASON_LENGTH_TICKS, seasons["length_ticks"], "duree saison")
	_same_check(SeasonContent.SEASONS, seasons["seasons"], "saisons")
	_same_check(
		SeasonContent.LEAN_SEASON_IDLE_FARM_SHARE,
		seasons["lean_idle_farm_share"],
		"part de fermes au repos",
	)
	_same_check(
		SeasonContent.LEAN_SEASON_AFFORDABLE_STOCK_SHARE,
		seasons["lean_affordable_stock_share"],
		"part de stock abordable",
	)
	var gathering: Dictionary = oracle["gathering"]
	_same_check(
		GatheringContent.FOOD_GROUND_AMOUNT_PER_CELL,
		gathering["food_ground_amount_per_cell"],
		"terrain de cueillette",
	)
	_same_check(GatheringContent.D2_FOOD_GROUNDS, gathering["d2_food_grounds"], "terrains de depart")
	_same_check(
		GatheringContent.GAME_GROUND_AMOUNT_PER_CELL,
		gathering["game_ground_amount_per_cell"],
		"terrain de gibier",
	)
	_same_check(
		GatheringContent.GAME_REPRODUCTION_MIN_SHARE,
		gathering["game_reproduction_min_share"],
		"part de reproduction",
	)
	_same_check(
		GatheringContent.FOOD_PER_HUNTING_CAMP_PER_TICK,
		gathering["food_per_hunting_camp_per_tick"],
		"rendement du camp de chasseurs",
	)
	_same_check(GatheringContent.GAME_HERD_RANGE, gathering["game_herd_range"], "rayon du troupeau")
	_same_check(
		GatheringContent.GAME_HERD_MOVE_EVERY,
		gathering["game_herd_move_every"],
		"periode du troupeau",
	)
	_same_check(
		GatheringContent.GAME_HERD_MOVE_CHANCE,
		gathering["game_herd_move_chance"],
		"chance de pas du troupeau",
	)
	_same_check(
		GatheringContent.FOOD_GROUND_REGROWTH_TICKS,
		gathering["food_ground_regrowth_ticks"],
		"repousse de la cueillette",
	)
	_same_check(
		GatheringContent.FOOD_GROUND_WINTER_REGROWTH_TICKS,
		gathering["food_ground_winter_regrowth_ticks"],
		"repousse en hiver",
	)


func test_openings_water_and_world_match_oracle() -> void:
	var oracle := _oracle()
	_same_check(OpeningContent.D2_OPENING, oracle["openings"]["d2_opening"], "ouverture D2")
	_same_check(OpeningContent.START_KIT, oracle["openings"]["start_kit"], "kit de depart")
	for level in oracle["water_labels"]:
		_same_check(
			WaterContent.pressure_level_label(level),
			oracle["water_labels"][level],
			"libelle d'eau %s" % level,
		)
	_same_check(WorldContent.SHIPPED_WORLD_CONFIG, oracle["world"], "carte livree")
