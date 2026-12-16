extends "res://tests/test_case.gd"
## L'apercu de la carte (couche application) compose l'etat de l'age 1 depuis
## la configuration de la carte Godot.


func test_preview_state_builds_new_map() -> void:
	var state := PreviewState.build()
	check(state.world != null, "monde cree")
	if state.world == null:
		return
	equal(state.world.width, 24, "largeur")
	equal(state.world.height, 24, "hauteur")
	equal(state.world.seed, "nova-default", "graine")
	equal(state.tick, 0, "tick initial")
	equal(state.wood_deposits.size(), 8, "bois")
	equal(state.stone_deposits.size(), 6, "pierres")
	equal(state.food_deposits.size(), 22, "nourriture")
	var game := 0
	for key in state.food_deposits:
		var deposit: Deposit = state.food_deposits[key]
		if deposit.kind == "game":
			game += 1
			equal(deposit.home, key, "%s : aire du gibier" % key)
	equal(game, 6, "gibiers")
	equal(WorldContent.WORLD_CONFIG["forests"].size(), 4, "zones de foret")
