class_name Campfire
extends RefCounted
## Le feu de camp, age 1 (mecanique Godot, aucune regle TS) : un feu
## operationnel brule 1 buche par tick dans sa reserve (`Building.wood`),
## jusqu'a deux feux ; chaque feu qui brule ajoute `BONUS_PER_FIRE` a la cible
## de satisfaction. Un porteur (`FireSupply`) remplit la reserve depuis le
## stock du Centre. Aucun poste de travail.

const WOOD_PER_TICK := 1
## Reserve maximale d'un feu, en buches : couvre une saison d'automne (20
## ticks) pendant laquelle le porteur de chauffage prend la derniere main.
const RESERVE_CAPACITY := 24
## Buches portees par un voyage du porteur de bois.
const WOOD_PER_TRIP := 6
## Bonus de satisfaction par feu allume, deux feux au plus (12 au total).
const BONUS_PER_FIRE := 6
const MAX_LIT_FIRES := 2


## Vrai quand le feu peut bruler : batiment actif et au moins un bois dans sa
## reserve.
static func is_lit(building: Building) -> bool:
	return (
		building.type == "campfire"
		and building.is_active()
		and building.wood >= WOOD_PER_TICK
	)


## Feux qui peuvent bruler ce tick, dans l'ordre des identifiants, bornes a
## `MAX_LIT_FIRES`.
static func lit_fires(state: GameState) -> Array[Building]:
	var fires: Array[Building] = []
	var ids := state.buildings.keys()
	ids.sort()
	for id in ids:
		var building: Building = state.buildings[id]
		if not is_lit(building):
			continue
		fires.append(building)
		if fires.size() >= MAX_LIT_FIRES:
			break
	return fires


## Nombre de feux qui peuvent bruler ce tick.
static func lit_count(state: GameState) -> int:
	return lit_fires(state).size()


## Case du premier feu allume (ordre canonique), ou `NO_CELL`.
static func first_lit_cell(state: GameState) -> Vector2i:
	var fires := lit_fires(state)
	if fires.is_empty():
		return ConstructionTravel.NO_CELL
	return Vector2i(fires[0].x, fires[0].y)


## Phase de recolte : chaque feu allume puise 1 buche dans sa reserve et ecrit
## le nombre de feux qui ont brule ce tick dans `state.campfire_lit`. Le stock
## global n'est pas touche.
static func burn_wood(state: GameState) -> int:
	var fires := lit_fires(state)
	for fire in fires:
		fire.wood -= WOOD_PER_TICK
	state.campfire_lit = fires.size()
	return state.campfire_lit


## Bonus de satisfaction du tick lu sur `state.campfire_lit`.
static func satisfaction_bonus(state: GameState) -> int:
	return state.campfire_lit * BONUS_PER_FIRE
