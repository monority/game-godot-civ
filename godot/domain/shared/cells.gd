class_name Cells
extends RefCounted
## Cles et ordre canonique des cases, identiques a `src/domain/shared/cells.ts`.
## Une case est un Vector2i ; sa cle canonique est "x,y".


static func cell_key(x: int, y: int) -> String:
	return "%d,%d" % [x, y]


## Lit une cle canonique. Une cle invalide est une erreur de programmation :
## elle est signalee et rend la case neutre (0,0).
static func parse_cell_key(key: String) -> Vector2i:
	var parts := key.split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		push_error("cle de case invalide : %s" % key)
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))


## Ordre canonique : y croissant, puis x croissant.
static func compare_cell_coords(a: Vector2i, b: Vector2i) -> int:
	if a.y != b.y:
		return -1 if a.y < b.y else 1
	if a.x != b.x:
		return -1 if a.x < b.x else 1
	return 0


## Ordre canonique avec l'identifiant en departage (rang de dotation).
static func compare_cells_with_id(a: Vector2i, a_id: String, b: Vector2i, b_id: String) -> int:
	var by_coords := compare_cell_coords(a, b)
	if by_coords != 0:
		return by_coords
	if a_id == b_id:
		return 0
	return -1 if a_id < b_id else 1


## Ordre canonique d'une liste de cles de cases.
static func sorted_cell_keys(keys: Array[String]) -> Array[String]:
	var sorted: Array[String] = []
	sorted.assign(keys)
	sorted.sort_custom(
		func(a: String, b: String) -> bool:
			return compare_cell_coords(parse_cell_key(a), parse_cell_key(b)) < 0
	)
	return sorted


## Les cases a `reach` pas de Manhattan ou moins, sans la case de depart,
## dans l'ordre canonique. `reach = 1` : les 4 voisins orthogonaux.
static func diamond_cells(x: int, y: int, reach: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var distance: int = absi(int(dx)) + absi(int(dy))
			if distance == 0 or distance > reach:
				continue
			cells.append(Vector2i(x + dx, y + dy))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return compare_cell_coords(a, b) < 0)
	return cells


## Les 4 voisins orthogonaux, dans l'ordre de l'ancien code : +x, -x, +y, -y.
static func orthogonal_neighbors(x: int, y: int) -> Array[Vector2i]:
	return [
		Vector2i(x + 1, y),
		Vector2i(x - 1, y),
		Vector2i(x, y + 1),
		Vector2i(x, y - 1),
	]
