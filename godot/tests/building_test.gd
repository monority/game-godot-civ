extends "res://tests/test_case.gd"
## Comparaison de `Building` a l'oracle TypeScript
## (`tests/fixtures/building_oracle.json`, ecrit par
## tools/godot/gen-building-oracle.mjs).


func _building_dict(building: Building) -> Dictionary:
	return {
		"id": building.id,
		"type": building.type,
		"x": building.x,
		"y": building.y,
		"status": building.status,
		"construction_ticks_left": building.construction_ticks_left,
		"staffed": building.staffed,
		"active": building.active,
		"level": building.level,
		"wood": building.wood,
	}


## Le Callable qui correspond au filtre nomme dans l'oracle.
func _filter(name: String) -> Callable:
	if name == "staffed":
		return func(building: Building) -> bool: return building.staffed
	if name == "active":
		return func(building: Building) -> bool: return building.active
	return Callable()


func _snapshots() -> Dictionary:
	var buildings := {}
	var index := 0
	for item in oracle("building")["count_buildings"]:
		var building := Building.new()
		building.type = item["type"]
		building.status = item["status"]
		building.active = item["active"]
		building.staffed = item["staffed"]
		buildings["b-%d" % index] = building
		index += 1
	return buildings


func test_constants_match_oracle() -> void:
	var expected: Dictionary = oracle("building")["constants"]
	equal(Building.COLONY_CENTER_ID, expected["colony_center_id"], "identifiant du Centre")
	equal(Building.STARTING_DEPOT_ID, expected["starting_depot_id"], "identifiant du depot de depart")


func test_create_building_matches_oracle() -> void:
	for case in oracle("building")["create_cases"]:
		var building := Building.create_building(case["id"], case["type"], int(case["x"]), int(case["y"]))
		check(building != null, "%s : batiment cree" % case["type"])
		if building == null:
			continue
		same_check(_building_dict(building), case["expected"], "%s : champs" % case["type"])


func test_is_working_matches_oracle() -> void:
	for case in oracle("building")["is_working_cases"]:
		var building := Building.new()
		building.status = case["status"]
		building.active = case["active"]
		building.staffed = case["staffed"]
		var label := "%s/%s/%s" % [case["status"], str(case["active"]), str(case["staffed"])]
		equal(building.is_working(), case["expected"], "%s : is_working" % label)


func test_is_food_post_matches_oracle() -> void:
	var expected: Dictionary = oracle("building")["is_food_post"]
	for type in expected:
		equal(Building.is_food_post(type), expected[type], "%s : poste de nourriture" % type)


func test_count_active_of_type_matches_oracle() -> void:
	var buildings := _snapshots()
	for case in oracle("building")["count_cases"]:
		var found := Building.count_active_of_type(buildings, case["type"], _filter(case["filter"]))
		equal(found, case["expected"], "%s : comptage" % case["name"])


func test_create_building_refuses_unknown_type() -> void:
	check(Building.create_building("x", "inconnu", 0, 0) == null, "type inconnu refuse")


func test_site_progress_grows_from_placement_to_completion() -> void:
	var site := Building.create_building("b1", "residence", 2, 2)
	site.travel_ticks_left = 2
	check(SiteProgress.is_site(site), "chantier a la pose")
	equal(SiteProgress.work_fraction(site), 0.0, "aucun travail a la pose")
	check(not SiteProgress.materials_arrived(site), "materiaux encore en route")
	site.construction_ticks_left = 2
	check(absf(SiteProgress.work_fraction(site) - 1.0 / 3.0) < 0.001, "un tiers du travail")
	site.construction_ticks_left = 1
	check(absf(SiteProgress.work_fraction(site) - 2.0 / 3.0) < 0.001, "deux tiers du travail")
	site.travel_ticks_left = 0
	check(SiteProgress.materials_arrived(site), "materiaux arrives")
	site.construction_ticks_left = 0
	check(absf(SiteProgress.work_fraction(site) - 1.0) < 0.001, "travail fini")
	site.status = "operational"
	check(not SiteProgress.is_site(site), "plus un chantier")
	equal(SiteProgress.work_fraction(site), 1.0, "operationnel : travail complet")
