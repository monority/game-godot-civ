extends "res://tests/test_case.gd"
## Debits de recolte de l'age 1 (Godot seul, mode economique) : la nourriture
## et l'eau ralentissent, le bois et la pierre gardent leur cadence ; le
## rendement par recolte compense le trajet. Le mode affichage (oracles TS)
## garde le nominal.

func _cycle(home: Vector2i, target: Vector2i) -> WorkCycles.Cycle:
	var cycle := WorkCycles.Cycle.new()
	cycle.home = home
	cycle.workplace = home
	cycle.target = target
	return cycle


func test_rates_by_type_and_mode() -> void:
	var state := GameState.new()
	state.work_cycles_take_stock = true
	equal(WorkStock.rate_per_tick(state, "gatheringHut"), 6, "cueillette : 6 par tick")
	equal(WorkStock.rate_per_tick(state, "huntingCamp"), 9, "chasse : 9 par tick")
	equal(WorkStock.rate_per_tick(state, "well"), 9, "puits : 9 par tick")
	equal(WorkStock.water_rate_per_tick(state), 9, "source d'eau : 9 par tick")
	equal(WorkStock.rate_per_tick(state, "lumberCamp"), 2, "bois inchange : 2 par tick")
	equal(WorkStock.rate_per_tick(state, "quarry"), 2, "pierre inchangee : 2 par tick")
	equal(WorkStock.rate_per_tick(state, "residence"), 0, "sans recolte : zero")
	state.work_cycles_take_stock = false
	equal(WorkStock.rate_per_tick(state, "gatheringHut"), 8, "mode affichage : cueillette 8")
	equal(WorkStock.rate_per_tick(state, "huntingCamp"), 12, "mode affichage : chasse 12")
	equal(WorkStock.water_rate_per_tick(state), 10, "mode affichage : eau 10")


func test_harvest_yield_adds_travel_share() -> void:
	var state := GameState.new()
	state.work_cycles_take_stock = true
	var hut := Building.create_building("hut", "gatheringHut", 3, 3)
	var near := _cycle(Vector2i(3, 3), Vector2i(4, 3))
	var far := _cycle(Vector2i(3, 3), Vector2i(5, 3))
	equal(WorkStock.harvest_yield(state, hut, near), 8, "cueillette a 1 case : 6 x 10 / 8 -> 8")
	equal(WorkStock.harvest_yield(state, hut, far), 9, "cueillette a 2 cases : 6 x 12 / 8 -> 9")
	var source := Building.create_building("source", "waterSource", 4, 2)
	equal(
		WorkStock.harvest_yield(state, source, _cycle(Vector2i(2, 2), Vector2i(4, 2))),
		14,
		"eau a 2 cases : 9 x 12 / 8 -> 14",
	)
	var camp := Building.create_building("camp", "lumberCamp", 3, 3)
	equal(WorkStock.harvest_yield(state, camp, near), 3, "bois a 1 case : 2 x 10 / 8 -> 3")
	state.work_cycles_take_stock = false
	equal(WorkStock.harvest_yield(state, hut, near), 10, "mode affichage : cueillette 8 x 10 / 8")
