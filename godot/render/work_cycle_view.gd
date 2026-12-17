class_name WorkCycleView
extends Node3D
## Jetons visibles des cycles de travail (`WorkCycles`) : un habitant marche
## du poste (ou du Centre pour l'eau) a la case de ressource, preleve ses
## unites sur place, rentre a sa case de retour (`cycle.home`) quand sa charge
## est pleine, puis repart. Lecture seule de l'etat : aucune regle ici. Le
## temps suit `time_scale` de `WorkerView` via `advance`.

var _state: GameState
var _cycles: Array = []
var _signature := ""
var _elapsed := 0.0

## Jetons crees, pour les tests.
var worker_tokens: Array[Node3D] = []


## Lier la vue a la partie vivante.
func bind(state: GameState) -> void:
	_state = state
	advance(0.0)


## Avance l'animation de `delta` secondes et place les jetons.
func advance(delta: float) -> void:
	if _state == null:
		return
	_elapsed += delta
	sync()
	_place()


## Reconstruit les jetons quand les cycles actifs changent.
func sync() -> void:
	if _state == null:
		return
	var cycles := WorkCycles.active_cycles(_state)
	var parts: PackedStringArray = []
	for cycle in cycles:
		parts.append(_cycle_signature(cycle))
	var signature := "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	_cycles = cycles
	for token in worker_tokens:
		token.free()
	worker_tokens.clear()
	for cycle in _cycles:
		var kind := str(cycle.kind) if cycle.load > 0 else "worker"
		var token := PersonMesh.make(self, kind)
		token.set_meta("target", TokenTargets.worker(cycle.building_id, str(cycle.job_type)))
		worker_tokens.append(token)


static func _cycle_signature(cycle: WorkCycles.Cycle) -> String:
	return "%s:%s:%s:%d,%d:%d:%d:%d" % [
		cycle.building_id, cycle.kind, cycle.phase,
		cycle.target.x, cycle.target.y, cycle.load,
		cycle.travel_ticks_left, cycle.travel_total,
	]


func _place() -> void:
	for index in worker_tokens.size():
		var token := worker_tokens[index]
		var cycle: WorkCycles.Cycle = _cycles[index]
		if cycle.phase == WorkCycles.PHASE_HARVEST:
			_place_harvest(token, cycle, index)
		else:
			_place_travel(token, cycle, index)


func _place_harvest(token: Node3D, cycle: WorkCycles.Cycle, index: int) -> void:
	var angle := float(index) * 2.1 + 0.6
	var point := Vector3(
		cycle.target.x + 0.5 + cos(angle) * 0.22, 0.0,
		cycle.target.y + 0.5 + sin(angle) * 0.22,
	)
	point.y = absf(sin(_elapsed * 4.0 + float(index))) * 0.02
	token.position = point
	token.rotation.y = -angle
	var hammer := token.get_node_or_null("Hammer") as Node3D
	if hammer != null:
		hammer.rotation.x = sin(_elapsed * 6.0 + float(index)) * 0.9


func _place_travel(token: Node3D, cycle: WorkCycles.Cycle, index: int) -> void:
	var home := cycle.home if cycle.home.x >= 0 else cycle.workplace
	var to_work := cycle.phase == WorkCycles.PHASE_TO_WORK
	var from_cell := home if to_work else cycle.target
	var to_cell := cycle.target if to_work else home
	var start := Vector3(from_cell.x + 0.5, 0.0, from_cell.y + 0.5)
	var finish := Vector3(to_cell.x + 0.5, 0.0, to_cell.y + 0.5)
	var total := maxi(1, cycle.travel_total)
	var progress := clampf(1.0 - float(cycle.travel_ticks_left) / float(total), 0.0, 1.0)
	var point := start.lerp(finish, progress)
	point.y = absf(sin(_elapsed * 9.0 + float(index))) * 0.03
	token.position = point
	token.rotation.y = atan2(finish.x - start.x, finish.z - start.z)
