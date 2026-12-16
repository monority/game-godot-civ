class_name Healer
extends RefCounted
## La cabane de guerisseur, age 1 (mecanique Godot, aucune regle TS) : le
## premier guerisseur operationnel et dote, dans l'ordre canonique des cases,
## consomme une herbe rare par tick s'il en reste et pose `healer_treated = 1`
## (un seul soin par tick, +6 satisfaction). Sans herbe, il attend.

const HERBS_PER_TREATMENT := 1
## Bonus de satisfaction du soin, lu par `Needs.Inputs.healer_bonus`.
const BONUS := 6


## Guerisseurs operationnels et dotes, dans l'ordre canonique des cases.
static func _working_healers(state: GameState) -> Array[Building]:
	var healers: Array[Building] = []
	for building: Building in state.buildings.values():
		if building.type == "healer" and building.is_working():
			healers.append(building)
	healers.sort_custom(func(a: Building, b: Building) -> bool:
		return Cells.compare_cells_with_id(
			Vector2i(a.x, a.y), a.id, Vector2i(b.x, b.y), b.id
		) < 0
	)
	return healers


## Phase du tick, apres le feu de camp : un seul soin au plus, une herbe
## prise au stock. Rend 1 si un soin a eu lieu, 0 sinon.
static func treat(state: GameState) -> int:
	state.healer_treated = 0
	if state.herbs < HERBS_PER_TREATMENT:
		return 0
	if _working_healers(state).is_empty():
		return 0
	state.herbs -= HERBS_PER_TREATMENT
	state.healer_treated = 1
	return state.healer_treated


## Bonus de satisfaction du tick lu sur `state.healer_treated`.
static func satisfaction_bonus(state: GameState) -> int:
	return state.healer_treated * BONUS


## Vrai si le guerisseur peut soigner ce tick (herbe en stock ou soin en cours).
static func is_ready(state: GameState) -> bool:
	return state.healer_treated > 0 or state.herbs >= HERBS_PER_TREATMENT
