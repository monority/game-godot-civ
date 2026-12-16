extends "res://tests/test_case.gd"
## Comparaison de `Economy` a l'oracle TypeScript
## (`tests/fixtures/economy_oracle.json`, ecrit par
## tools/godot/gen-economy-oracle.mjs).


func _buildings(case: Dictionary) -> Dictionary:
	var buildings := {}
	var index := 0
	for item in case["buildings"]:
		var building := Building.new()
		building.type = item["type"]
		building.x = int(item["x"])
		building.y = int(item["y"])
		building.status = item["status"]
		building.active = item["active"]
		building.level = int(item["level"])
		buildings["b-%d" % index] = building
		index += 1
	return buildings


func _techs(case: Dictionary) -> Array[String]:
	var techs: Array[String] = []
	techs.assign(case["researched_techs"])
	return techs


func _road_cells(case: Dictionary) -> Dictionary:
	var cells := {}
	for key in case["road_cells"]:
		cells[key] = true
	return cells


func _stock(case: Dictionary) -> ResourceStock:
	var stock := ResourceStock.new()
	stock.money = int(case["money"])
	return stock


func test_revenue_projection_matches_oracle() -> void:
	for case in oracle("economy")["cases"]:
		var buildings := _buildings(case)
		var road_cells := _road_cells(case)
		var techs := _techs(case)
		var age := int(case["age"])
		var population := int(case["population"])
		var expected: Dictionary = case["expected"]
		var name: String = case["name"]
		equal(Economy.money_exists(age), expected["money_exists"], "%s : argent existe" % name)
		equal(
			Economy.taxes_per_tick(age, population, buildings),
			expected["taxes"],
			"%s : impots" % name,
		)
		equal(
			Economy.commerce_per_workshop(techs),
			expected["commerce_per_workshop"],
			"%s : commerce par atelier" % name,
		)
		equal(
			Economy.connected_workshops(buildings, road_cells),
			expected["connected_workshops"],
			"%s : ateliers relies" % name,
		)
		equal(
			Economy.commerce_per_tick(
				age, population, buildings, road_cells, techs,
				case["trade_closed"], int(case["planks_produced"]),
			),
			expected["commerce"],
			"%s : commerce" % name,
		)
		equal(
			Economy.maintenance_per_tick(age, buildings),
			expected["maintenance"],
			"%s : entretien" % name,
		)
		equal(
			Economy.operational_building_count(buildings),
			expected["operational_building_count"],
			"%s : batiments a entretenir" % name,
		)
		equal(
			Economy.crowding_cost_per_tick(age, population),
			expected["crowding"],
			"%s : entassement" % name,
		)


func test_collect_revenue_matches_oracle() -> void:
	for case in oracle("economy")["cases"]:
		var stock := _stock(case)
		var revenue := Economy.collect_revenue(
			int(case["age"]), int(case["population"]), _buildings(case),
			_road_cells(case), _techs(case), case["trade_closed"], stock,
			int(case["planks_produced"]),
		)
		var expected: Dictionary = case["expected"]
		var name: String = case["name"]
		same_check(
			{"taxes": revenue.taxes, "commerce": revenue.commerce},
			expected["revenue"],
			"%s : recettes" % name,
		)
		equal(stock.money, expected["money_after_revenue"], "%s : tresorerie apres recettes" % name)


func test_pay_bills_match_oracle() -> void:
	for case in oracle("economy")["cases"]:
		var stock := _stock(case)
		var buildings := _buildings(case)
		var age := int(case["age"])
		var population := int(case["population"])
		Economy.collect_revenue(
			age, population, buildings, _road_cells(case), _techs(case),
			case["trade_closed"], stock, int(case["planks_produced"]),
		)
		var expected: Dictionary = case["expected"]
		var name: String = case["name"]
		equal(
			Economy.pay_maintenance(age, buildings, stock),
			expected["pay_maintenance"],
			"%s : entretien paye" % name,
		)
		equal(stock.money, expected["money_after_maintenance"], "%s : tresorerie apres entretien" % name)
		equal(
			Economy.pay_crowding(age, population, stock),
			expected["pay_crowding"],
			"%s : entassement paye" % name,
		)
		equal(stock.money, expected["money_after_crowding"], "%s : tresorerie apres entassement" % name)


func test_crowding_thresholds() -> void:
	equal(Economy.crowding_cost_per_tick(1, 100), 0, "age 1 : rien")
	equal(Economy.crowding_cost_per_tick(2, 10), 0, "10 habitants : rien")
	equal(Economy.crowding_cost_per_tick(2, 14), 0, "14 habitants : rien")
	equal(Economy.crowding_cost_per_tick(2, 15), 1, "15 habitants : 1")
	equal(Economy.crowding_cost_per_tick(2, 24), 2, "24 habitants : 2")
	equal(Economy.crowding_cost_per_tick(2, 45), 7, "45 habitants : 7")


func test_water_bill_matches_oracle() -> void:
	for case in oracle("economy")["water_cases"]:
		var rules: Rules = Rules.resolve()
		var pressure := int(case["pressure"])
		var expected: Dictionary = case["expected"]
		var name: String = case["name"]
		equal(
			Water.served(int(case["water_stock"]), int(case["water_production"]), int(case["population"])),
			case["water_served"],
			"%s : colons servis" % name,
		)
		equal(
			Economy.water_emergency_cost_per_tick(
				pressure, int(case["water_stock"]), int(case["water_production"]),
				int(case["population"]), rules,
			),
			expected["bill"],
			"%s : facture d'eau" % name,
		)
		var stock := ResourceStock.new()
		stock.water = int(case["water_stock"])
		stock.money = int(case["money"])
		equal(
			Economy.pay_water_emergency(pressure, int(case["unserved_paid"]), rules, stock),
			expected["pay"],
			"%s : facture d'eau payee" % name,
		)
		equal(stock.money, expected["money_after"], "%s : tresorerie apres facture d'eau" % name)


func test_add_money_clamps_at_zero() -> void:
	var stock := ResourceStock.new()
	stock.add_money(5)
	equal(stock.money, 5, "ajout positif")
	stock.add_money(-20)
	equal(stock.money, 0, "solde jamais negatif")
