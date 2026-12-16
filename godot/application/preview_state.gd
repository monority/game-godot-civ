class_name PreviewState
extends RefCounted
## Etat de presentation de la carte de l'age 1, en attendant l'ouverture
## reelle : monde cree depuis `WorldContent.WORLD_CONFIG` et gisements
## normalises (bois, pierre, nourriture). Aucune regle d'age 2 ou 3.


static func build() -> GameState:
	var config := WorldContent.WORLD_CONFIG
	var state := GameState.new()
	var world := World.create(config)
	if world == null:
		return state
	state.world = world
	state.wood_deposits = Deposits.normalize(config["wood_deposits"])
	state.stone_deposits = Deposits.normalize(config["stone_deposits"])
	state.food_deposits = Deposits.normalize(config["food_deposits"])
	return state
