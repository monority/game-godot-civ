class_name Campfire
extends RefCounted
## Le feu de camp, age 1 (mecanique Godot, aucune regle TS) : un feu
## operationnel brule 1 bois par tick tant que le stock en a, jusqu'a deux
## feux ; chaque feu qui brule ajoute `BONUS_PER_FIRE` a la cible de
## satisfaction. Aucun poste de travail.

const WOOD_PER_TICK := 1
## Bonus de satisfaction par feu allume, deux feux au plus (12 au total).
const BONUS_PER_FIRE := 6
const MAX_LIT_FIRES := 2


## Vrai quand le feu peut bruler ce tick : batiment actif et du bois au stock.
static func is_lit(state: GameState, building: Building) -> bool:
	return (
		building.type == "campfire"
		and building.is_active()
		and state.resources.wood >= WOOD_PER_TICK
	)


## Feux qui peuvent bruler avec le stock present, dans l'ordre des
## identifiants, bornes a `MAX_LIT_FIRES`.
static func lit_count(state: GameState) -> int:
	var lit := 0
	var ids := state.buildings.keys()
	ids.sort()
	for id in ids:
		var building: Building = state.buildings[id]
		if building.type != "campfire" or not building.is_active():
			continue
		if state.resources.wood - lit * WOOD_PER_TICK < WOOD_PER_TICK:
			break
		lit += 1
		if lit >= MAX_LIT_FIRES:
			break
	return lit


## Phase de recolte : chaque feu allume prend 1 bois (plafonne au stock) et
## ecrit le nombre de feux qui ont brule ce tick dans `state.campfire_lit`.
static func burn_wood(state: GameState) -> int:
	state.campfire_lit = 0
	var ids := state.buildings.keys()
	ids.sort()
	for id in ids:
		var building: Building = state.buildings[id]
		if building.type != "campfire" or not building.is_active():
			continue
		if state.campfire_lit >= MAX_LIT_FIRES or state.resources.wood < WOOD_PER_TICK:
			break
		state.resources.deduct_wood(WOOD_PER_TICK)
		state.campfire_lit += 1
	return state.campfire_lit


## Bonus de satisfaction du tick lu sur `state.campfire_lit`.
static func satisfaction_bonus(state: GameState) -> int:
	return state.campfire_lit * BONUS_PER_FIRE
