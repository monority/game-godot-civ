class_name SelectionController
extends RefCounted
## Selection du joueur sur la carte (age 1) : batiment, gisement, foret ou
## habitant. Garde la cible, la revalide a chaque tick et deplace le repere
## (`SelectionView`). Les textes viennent de `SelectionCopy`.

var target: Dictionary = {}
var selected_building := ""


## Choisit une cible deja resolue (vide : rien) et met le repere a jour.
func choose(
	state: GameState,
	next: Dictionary,
	marker: SelectionView,
	workers: WorkerView,
) -> void:
	target = next
	refresh(state, marker, workers)


## Resout la cible sous le curseur : un jeton d'abord, puis la case.
func choose_at(
	state: GameState,
	screen_pos: Vector2,
	cell: Vector2i,
	camera: Camera3D,
	view_size: Vector2,
	marker: SelectionView,
	workers: WorkerView,
) -> void:
	var picked := TokenPicker.pick_target(workers, camera, screen_pos, view_size)
	if picked.is_empty():
		picked = Inspector.target_at(state, cell)
	choose(state, picked, marker, workers)


## Revalide la cible apres un tick et replace le repere ; un jeton disparu
## vide la selection. Rend vrai quand la cible a change (case, disparition).
func refresh(state: GameState, marker: SelectionView, workers: WorkerView) -> bool:
	var changed := false
	if not target.is_empty():
		var next := Inspector.refresh_target(state, target)
		changed = next.is_empty() or Inspector.target_cell(next) != Inspector.target_cell(target)
		target = next
		_update_building_id()
	if target.is_empty():
		marker.clear()
		return changed
	if str(target.get("type", "")) == "villager":
		return _follow_token(marker, workers) or changed
	marker.show_cell(Inspector.target_cell(target))
	return changed


func _update_building_id() -> void:
	var is_building := str(target.get("type", "")) == "building"
	selected_building = str(target.get("id", "")) if is_building else ""


func _follow_token(marker: SelectionView, workers: WorkerView) -> bool:
	var point := TokenPicker.token_position(workers, str(target.get("key", "")))
	if point == TokenPicker.NO_POINT:
		target = {}
		_update_building_id()
		marker.clear()
		return true
	marker.show_point(point)
	return false
