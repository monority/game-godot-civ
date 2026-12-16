extends "res://tests/test_case.gd"
## Comparaison de `Storage`, `Building` et `ResourceStock` a l'oracle TypeScript
## (`tests/fixtures/storage_oracle.json`, ecrit par
## tools/godot/gen-storage-oracle.mjs).


func _buildings(case: Dictionary) -> Dictionary:
	var buildings := {}
	var index := 0
	for item in case["buildings"]:
		var building := Building.new()
		building.type = item["type"]
		building.status = item["status"]
		building.active = item["active"]
		buildings["b-%d" % index] = building
		index += 1
	return buildings


func _resources(case: Dictionary) -> ResourceStock:
	var stock := ResourceStock.new()
	stock.food = int(case["resources"]["food"])
	stock.water = int(case["resources"]["water"])
	stock.wood = int(case["resources"]["wood"])
	stock.stone = int(case["resources"]["stone"])
	stock.planks = int(case["resources"]["planks"])
	return stock


func _stock_dict(stock: ResourceStock) -> Dictionary:
	return {
		"food": stock.food,
		"water": stock.water,
		"wood": stock.wood,
		"stone": stock.stone,
		"planks": stock.planks,
	}


func _waste_dict(waste: Storage.Waste) -> Dictionary:
	return {
		"food": waste.food,
		"water": waste.water,
		"wood": waste.wood,
		"stone": waste.stone,
		"planks": waste.planks,
	}


func test_capacities_and_waste_match_oracle() -> void:
	var rules := Rules.resolve()
	for case in oracle("storage")["cases"]:
		var buildings := _buildings(case)
		var caps: Dictionary = case["expected"]["capacities"]
		var name: String = case["name"]
		equal(Storage.food_capacity(rules, buildings), caps["food"], "%s : plafond nourriture" % name)
		equal(Storage.water_capacity(rules, buildings), caps["water"], "%s : plafond eau" % name)
		equal(
			Storage.material_capacity(rules, buildings),
			caps["material"],
			"%s : plafond materiaux" % name,
		)
		var waste := Storage.clamp_stocks(rules, _resources(case), buildings)
		same_check(_waste_dict(waste), case["expected"]["waste"], "%s : pertes" % name)


func test_clamped_resources_match_oracle() -> void:
	var rules := Rules.resolve()
	for case in oracle("storage")["cases"]:
		var stock := _resources(case)
		Storage.clamp_stocks(rules, stock, _buildings(case))
		same_check(
			_stock_dict(stock),
			case["expected"]["resources_after"],
			"%s : stocks ecretes" % case["name"],
		)


func test_capacity_follows_its_rules() -> void:
	var rules := Rules.resolve()
	rules.storage.food_base_capacity = 100
	var stock := ResourceStock.new()
	stock.food = 500
	var waste := Storage.clamp_stocks(rules, stock, {})
	equal(waste.food, 400, "perte avec plafond 100")
	equal(stock.food, 100, "stock ecrete a 100")


func test_clamping_twice_wastes_nothing_more() -> void:
	var rules := Rules.resolve()
	for case in oracle("storage")["cases"]:
		var stock := _resources(case)
		var buildings := _buildings(case)
		Storage.clamp_stocks(rules, stock, buildings)
		var waste := Storage.clamp_stocks(rules, stock, buildings)
		check(waste.is_empty(), "%s : second ecremage sans perte" % case["name"])
