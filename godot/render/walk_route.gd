class_name WalkRoute
extends RefCounted
## Chemin a pied du decor (aucune regle de jeu) : un trajet entre deux cases
## de batiments par des cases libres (ni batiment, ni case bloquee, ni
## gisement), dans l'ordre canonique des voisins. Rend les cases traversees,
## de la porte de depart au bord du batiment d'arrivee ; vide si aucun trajet
## d'au moins deux cases n'existe.

## Chemin entre deux batiments ; vide si le trajet est impossible ou trivial.
static func between(
	state: GameState,
	from_cell: Vector2i,
	to_cell: Vector2i,
) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if state == null or state.world == null or from_cell == to_cell:
		return empty
	var free := _free_cells(state)
	var starts := _doors(free, from_cell)
	var goals := {}
	for goal in _doors(free, to_cell):
		goals[goal] = true
	if starts.is_empty() or goals.is_empty():
		return empty
	var parents := {}
	var depth := {}
	var queue: Array[Vector2i] = []
	for start in starts:
		parents[start] = start
		depth[start] = 0
		queue.append(start)
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if goals.has(cell) and int(depth[cell]) >= 1:
			return _trace(parents, cell)
		for neighbor in Cells.diamond_cells(cell.x, cell.y, 1):
			if not free.has(neighbor) or parents.has(neighbor):
				continue
			parents[neighbor] = cell
			depth[neighbor] = int(depth[cell]) + 1
			queue.append(neighbor)
	return empty


## Cases libres : dans les bornes, sans case bloquee, batiment ni gisement.
static func _free_cells(state: GameState) -> Dictionary:
	var taken := {}
	for building: Building in state.buildings.values():
		taken[Cells.cell_key(building.x, building.y)] = true
	var free := {}
	for y in range(state.world.height):
		for x in range(state.world.width):
			var key := Cells.cell_key(x, y)
			if state.world.is_blocked(x, y) or taken.has(key):
				continue
			if (
				state.wood_deposits.has(key)
				or state.stone_deposits.has(key)
				or state.food_deposits.has(key)
			):
				continue
			free[Vector2i(x, y)] = true
	return free


## Voisins orthogonaux libres d'une case, en ordre canonique.
static func _doors(free: Dictionary, cell: Vector2i) -> Array[Vector2i]:
	var doors: Array[Vector2i] = []
	for neighbor in Cells.diamond_cells(cell.x, cell.y, 1):
		if free.has(neighbor):
			doors.append(neighbor)
	return doors


static func _trace(parents: Dictionary, goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var step := goal
	while true:
		path.append(step)
		var parent: Vector2i = parents[step]
		if parent == step:
			break
		step = parent
	path.reverse()
	return path


## Position et cap d'un marcheur a cet instant : le long du chemin s'il y en
## a un, sinon aller-retour droit entre les deux cases (ancien trajet).
static func pose(trip: Dictionary, index: int, elapsed: float, speed: float) -> Dictionary:
	var path: Array = trip.get("path", [])
	if path.size() >= 2:
		return _pose_on_path(path, index, elapsed, speed)
	var home: Vector2i = trip["home"]
	var target: Vector2i = trip["target"]
	var start := Vector3(home.x + 0.5, 0.0, home.y + 0.5)
	var finish := Vector3(target.x + 0.5, 0.0, target.y + 0.5)
	var span := start.distance_to(finish)
	if span < 0.01:
		return {"position": start, "heading": 0.0}
	var leg := span / speed
	var t := fposmod(elapsed + float(index) * 0.7, leg * 2.0)
	var progress := t / leg if t <= leg else 2.0 - t / leg
	var side := Vector3(0.0, 0.0, 0.14 if index % 2 == 0 else -0.14)
	var point := start.lerp(finish, progress) + side
	point.y = absf(sin(elapsed * 9.0 + float(index))) * 0.03
	var heading := atan2(finish.x - start.x, finish.z - start.z)
	return {"position": point, "heading": heading if t <= leg else heading + PI}


static func _pose_on_path(path: Array, index: int, elapsed: float, speed: float) -> Dictionary:
	var points: Array[Vector3] = []
	for item in path:
		var cell: Vector2i = item
		points.append(Vector3(cell.x + 0.5, 0.0, cell.y + 0.5))
	var total := 0.0
	for step in range(1, points.size()):
		total += points[step - 1].distance_to(points[step])
	if total < 0.01:
		return {"position": points[0], "heading": 0.0}
	var cycle := total / speed * 2.0
	var t := fposmod(elapsed + float(index) * 0.7, cycle)
	var forward := t <= cycle * 0.5
	var walked := t * speed if forward else (cycle - t) * speed
	var sample := _point_at(points, walked)
	var position: Vector3 = sample["position"]
	var direction: Vector3 = sample["direction"]
	var side := Vector3(direction.z, 0.0, -direction.x) * (0.1 if index % 2 == 0 else -0.1)
	var point := position + side
	point.y = absf(sin(elapsed * 9.0 + float(index))) * 0.03
	var heading := atan2(direction.x, direction.z)
	return {"position": point, "heading": heading if forward else heading + PI}


static func _point_at(points: Array[Vector3], distance: float) -> Dictionary:
	var left := maxf(0.0, distance)
	for step in range(1, points.size()):
		var a := points[step - 1]
		var b := points[step]
		var span := a.distance_to(b)
		if span < 0.0001:
			continue
		if left <= span or step == points.size() - 1:
			var direction := (b - a).normalized()
			var ratio := clampf(left / span, 0.0, 1.0)
			return {"position": a.lerp(b, ratio), "direction": direction}
		left -= span
	return {"position": points[points.size() - 1], "direction": Vector3(0.0, 0.0, 1.0)}
