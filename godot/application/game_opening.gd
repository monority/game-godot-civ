class_name GameOpening
extends RefCounted
## Ouverture reelle de l'age 1 : la carte Godot (monde + gisements), le kit
## de depart et la pose du Centre avec son depot de depart. Remplace l'apercu.


static func build(center_x: int, center_y: int) -> GameState:
	var config := WorldContent.WORLD_CONFIG
	var state := GameState.new()
	var world := World.create(config)
	if world == null:
		return state
	state.world = world
	state.wood_deposits = Deposits.normalize(config["wood_deposits"])
	state.stone_deposits = Deposits.normalize(config["stone_deposits"])
	state.food_deposits = Deposits.normalize(config["food_deposits"])
	Opening.grant_start_kit(state)
	Opening.place_colony_center(state, center_x, center_y)
	state.work_cycles_take_stock = true
	state.site_materials_carried = true
	return state
