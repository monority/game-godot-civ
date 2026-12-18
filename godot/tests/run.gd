extends SceneTree
## Lanceur de tests sans ecran :
##   godot --headless --path godot --script res://tests/run.gd
## Code de sortie 0 si tout passe, 1 sinon.

const TEST_SCRIPTS: Array[String] = [
	"res://tests/structure_test.gd",
	"res://tests/scene_test.gd",
	"res://tests/rng_test.gd",
	"res://tests/cells_test.gd",
	"res://tests/content_test.gd",
	"res://tests/rules_test.gd",
	"res://tests/storage_test.gd",
	"res://tests/building_test.gd",
	"res://tests/network_test.gd",
	"res://tests/progression_test.gd",
	"res://tests/economy_test.gd",
	"res://tests/water_test.gd",
	"res://tests/road_test.gd",
	"res://tests/season_test.gd",
	"res://tests/world_test.gd",
	"res://tests/deposits_test.gd",
	"res://tests/herds_test.gd",
	"res://tests/opening_test.gd",
	"res://tests/game_opening_test.gd",
	"res://tests/placement_test.gd",
	"res://tests/commands_test.gd",
	"res://tests/residence_test.gd",
	"res://tests/heating_test.gd",
	"res://tests/jobs_access_test.gd",
	"res://tests/tick_test.gd",
	"res://tests/pace_test.gd",
	"res://tests/activity_test.gd",
	"res://tests/info_panel_test.gd",
	"res://tests/camera_rig_test.gd",
	"res://tests/toolbar_test.gd",
	"res://tests/render_test.gd",
	"res://tests/worker_view_test.gd",
	"res://tests/construction_travel_test.gd",
	"res://tests/goods_delivery_test.gd",
	"res://tests/walk_route_test.gd",
	"res://tests/villager_plan_test.gd",
	"res://tests/construction_queue_test.gd",
	"res://tests/road_drawing_test.gd",
	"res://tests/governor_test.gd",
	"res://tests/governor_adaptive_test.gd",
	"res://tests/access_road_test.gd",
	"res://tests/colony_reads_test.gd",
	"res://tests/governor_balance_test.gd",
	"res://tests/game_audit_test.gd",
	"res://tests/campfire_test.gd",
	"res://tests/fire_upkeep_test.gd",
	"res://tests/healer_test.gd",
	"res://tests/rare_harvest_test.gd",
	"res://tests/water_source_test.gd",
	"res://tests/work_cycles_test.gd",
	"res://tests/water_cycle_test.gd",
	"res://tests/harvest_rate_test.gd",
	"res://tests/stock_room_test.gd",
	"res://tests/work_cycle_view_test.gd",
	"res://tests/site_materials_test.gd",
	"res://tests/inventory_test.gd",
	"res://tests/selection_test.gd",
	"res://tests/selection_tokens_test.gd",
]


func _init() -> void:
	var passed := 0
	var failed := 0
	for path in TEST_SCRIPTS:
		var script: Variant = load(path)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s : suite illisible" % path)
			continue
		var suite: Variant = script.new()
		for method in suite.get_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			suite.test_name = name
			suite.failures.clear()
			suite.call(name)
			if suite.failures.is_empty():
				passed += 1
				print("PASS %s::%s" % [path.get_file(), name])
			else:
				failed += 1
				for message in suite.failures:
					print("FAIL %s" % message)
	print("%d passes, %d echecs" % [passed, failed])
	quit(0 if failed == 0 else 1)
