extends "res://tests/test_case.gd"
## Vue des cycles de travail : jeton sur la case de ressource, sac quand la
## charge monte, trajet de retour, pause figee et lien avec WorkerView.

func _state_with_lumberjack() -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "cycle-view", "width": 10, "height": 10, "blocked_cells": []})
	state.population = 1
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 2, 2)
	center.status = "operational"
	state.buildings[center.id] = center
	var camp := Building.create_building("building-1", "lumberCamp", 3, 3)
	camp.status = "operational"
	camp.staffed = true
	camp.active = true
	state.buildings[camp.id] = camp
	var deposit := Deposit.new()
	deposit.remaining = 100
	deposit.capacity = 100
	state.wood_deposits[Cells.cell_key(4, 3)] = deposit
	return state


func _advance_to_harvest_load(state: GameState, load: int) -> WorkCycles.Cycle:
	var cycle: WorkCycles.Cycle = null
	for _step in range(20):
		if cycle != null and cycle.phase == WorkCycles.PHASE_HARVEST and cycle.load >= load:
			return cycle
		WorkCycles.advance(state)
		cycle = state.worker_cycles.get("building-1")
	return cycle


func test_worker_token_stands_on_resource_and_carries_pack() -> void:
	var state := _state_with_lumberjack()
	var cycle := _advance_to_harvest_load(state, 2)
	equal(cycle.load, 2, "deux bois dans le sac")
	var view := WorkCycleView.new()
	view.bind(state)
	equal(view.worker_tokens.size(), 1, "un jeton de travail")
	var token := view.worker_tokens[0]
	equal(str(token.get_meta("kind")), "wood", "sac de bois visible")
	check(token.get_node_or_null("Pack") is MultiMeshInstance3D, "sac present")
	check(Vector2(token.position.x - 4.5, token.position.z - 3.5).length() < 0.4, "jeton sur la case de bois")
	cycle.travel_total = 3
	cycle.travel_ticks_left = 2
	cycle.phase = WorkCycles.PHASE_RETURN
	view.advance(0.1)
	var moved := view.worker_tokens[0]
	check(moved.position.x < 4.4 and moved.position.x > 2.4, "retour entre le bois et le Centre")
	cycle.load = 0
	cycle.phase = WorkCycles.PHASE_IDLE
	view.sync()
	equal(view.worker_tokens.size(), 0, "cycle au repos : aucun jeton")
	view.free()


func test_worker_view_hosts_work_cycle_view_and_freezes_on_pause() -> void:
	var state := _state_with_lumberjack()
	_advance_to_harvest_load(state, 1)
	var view := WorkerView.new()
	view.bind(state)
	check(view.work_cycles != null, "vue des cycles attachee")
	if view.work_cycles == null:
		view.free()
		return
	equal(view.work_cycles.worker_tokens.size(), 1, "un travailleur visible")
	equal(view.work_cycles.worker_tokens.size(), 1, "toujours un seul jeton")
	var token := view.work_cycles.worker_tokens[0]
	view.time_scale = 0.0
	view._process(1.0)
	var still := token.position
	view._process(1.0)
	equal(token.position, still, "pause : le jeton reste sur place")
	view.time_scale = 2.0
	view._process(0.5)
	check(token.position.distance_to(still) > 0.001, "reprise : le marteau ou le sac bouge")
	view.free()
