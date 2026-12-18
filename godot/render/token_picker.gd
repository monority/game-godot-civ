class_name TokenPicker
extends RefCounted
## Choix d'un jeton visible (habitant, ouvrier, porteur) sous un point
## d'ecran : projette chaque jeton, garde le plus proche dans un rayon en
## pixels proportionnel a sa taille. Lecture seule de `WorkerView` et de son
## `WorkCycleView` ; chaque jeton porte sa cible en meta `target`.

const AIM_HEIGHT := 0.3
const TOKEN_HEIGHT := 0.56
const PICK_FACTOR := 0.5
const MIN_PICK_RADIUS := 12.0
const OFF_SCREEN := Vector2(-1.0e9, -1.0e9)
const NO_POINT := Vector3.INF


## Cible du jeton le plus proche du point d'ecran, ou {} si aucun.
static func pick_target(
	workers: WorkerView,
	camera: Camera3D,
	screen_pos: Vector2,
	view_size: Vector2,
) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	for entry in _entries(workers):
		var ground: Vector3 = entry["position"]
		var center := _screen_of(camera, ground + Vector3(0.0, AIM_HEIGHT, 0.0), view_size)
		var foot := _screen_of(camera, ground, view_size)
		var head := _screen_of(camera, ground + Vector3(0.0, TOKEN_HEIGHT, 0.0), view_size)
		if center == OFF_SCREEN or foot == OFF_SCREEN or head == OFF_SCREEN:
			continue
		var radius := maxf(MIN_PICK_RADIUS, foot.distance_to(head) * PICK_FACTOR)
		var distance := center.distance_to(screen_pos)
		if distance <= radius and distance < best_distance:
			best_distance = distance
			best = entry["target"]
	return best


## Position au sol d'un jeton par sa cle, ou `NO_POINT` s'il n'existe plus.
static func token_position(workers: WorkerView, key: String) -> Vector3:
	for entry in _entries(workers):
		if str(entry["key"]) == key:
			return entry["position"]
	return NO_POINT


static func _entries(workers: WorkerView) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if workers == null:
		return entries
	_collect(workers, entries)
	if workers.work_cycles != null:
		_collect(workers.work_cycles, entries)
	return entries


static func _collect(root: Node3D, entries: Array[Dictionary]) -> void:
	for child in root.get_children():
		if not (child is Node3D) or not child.has_meta("target"):
			continue
		var node := child as Node3D
		var target: Dictionary = node.get_meta("target")
		entries.append({
			"key": str(target.get("key", "")),
			"position": node.position,
			"target": target,
		})


static func _screen_of(camera: Camera3D, point: Vector3, view_size: Vector2) -> Vector2:
	if camera == null or view_size.x <= 0.0 or view_size.y <= 0.0:
		return OFF_SCREEN
	var local := camera.transform.affine_inverse() * point
	if local.z >= -0.0001:
		return OFF_SCREEN
	return CellPicker.project_point(camera, point, view_size)
