class_name RoadDrawing
extends RefCounted
## Trace d'une route au glisser du joueur : la premiere case validee ouvre le
## trace, chaque case survolee s'ajoute si le trace reste valide, le
## relachement pose la route. Le trace ne vit qu'en memoire ; aucune ecriture
## avant la pose. Aucun acces a la scene : la scene lui passe seulement les
## cases et lit le resultat.

var state: GameState
var path: Array[String] = []
var dragging := false


## Ouvre un trace sur `cell`. Refus si la case ne peut pas porter de route.
func begin(state_value: GameState, cell: Vector2i) -> Dictionary:
	state = state_value
	path = []
	var single: Array[String] = [Cells.cell_key(cell.x, cell.y)]
	var result := Placement.validate_roads(state, single)
	if not bool(result["ok"]):
		dragging = false
		return result
	dragging = true
	path = single
	return result


## Ajoute `cell` au trace si le trace reste valide.
func add(cell: Vector2i) -> void:
	if not dragging:
		return
	var key := Cells.cell_key(cell.x, cell.y)
	if path.has(key):
		return
	var candidate: Array[String] = []
	candidate.assign(path)
	candidate.append(key)
	if bool(Placement.validate_roads(state, candidate)["ok"]):
		path.append(key)


## Validation de `cell` comme prochaine case du trace (ou premiere case).
func validate(cell: Vector2i) -> Dictionary:
	var key := Cells.cell_key(cell.x, cell.y)
	if not dragging:
		var single: Array[String] = [key]
		return Placement.validate_roads(state, single)
	var cells: Array[String] = []
	cells.assign(path)
	if not cells.has(key):
		cells.append(key)
	if cells.size() == path.size():
		return Placement.accepted()
	return Placement.validate_roads(state, cells)


## Ferme le trace et pose la route. Rend le resultat de `Commands.place_roads`
## ou un refus vide si aucun trace n'etait ouvert.
func finish() -> Dictionary:
	if not dragging:
		return {"ok": false, "reason": ""}
	dragging = false
	var cells := path
	path = []
	if cells.is_empty():
		return Placement.refused("emptyPath")
	return Commands.place_roads(state, cells)


## Abandonne le trace en cours (changement d'outil, Echap).
func cancel() -> void:
	dragging = false
	path = []
