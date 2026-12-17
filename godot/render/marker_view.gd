class_name MarkerView
extends Node3D
## Reperes des gisements vivants : cueillette en buisson a baies, gibier en
## cerf (corps, cou, tete, pattes, bois, queue), pierre en tas de rochers.
## Le bois n'a pas de repere : la foret le montre. Tout est deterministe par
## cle de case (et graine du monde).

const BUSH_DARK := Color(0.173, 0.408, 0.192)
const BUSH_LIGHT := Color(0.286, 0.545, 0.247)
const BERRY_COLOR := Color(0.82, 0.22, 0.24)
const DEER_BODY := Color(0.62, 0.43, 0.26)
const DEER_DARK := Color(0.42, 0.29, 0.17)
const DEER_LIGHT := Color(0.87, 0.80, 0.64)
const STONE_LIGHT := Color(0.58, 0.60, 0.61)
const STONE_DARK := Color(0.43, 0.45, 0.46)

var forage_count := 0
var berry_count := 0
var game_count := 0
var stone_count := 0


func build(state: GameState) -> void:
	var dark_bushes: Array[Transform3D] = []
	var light_bushes: Array[Transform3D] = []
	var berries: Array[Transform3D] = []
	var bodies: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var necks: Array[Transform3D] = []
	var legs: Array[Transform3D] = []
	var antlers: Array[Transform3D] = []
	var tails: Array[Transform3D] = []
	var seed := state.world.seed if state.world != null else ""
	var bushes := 0
	for key in state.food_deposits:
		var deposit: Deposit = state.food_deposits[key]
		if deposit.remaining <= 0:
			continue
		var cell := Cells.parse_cell_key(str(key))
		var base := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		if deposit.kind == "game":
			_add_deer(base, str(key), seed, bodies, heads, necks, legs, antlers, tails)
		else:
			_add_bush(base, str(key), dark_bushes, light_bushes, berries)
			bushes += 1
	forage_count = bushes
	berry_count = berries.size()
	game_count = bodies.size()
	_build_food(dark_bushes, light_bushes, berries, bodies, heads, necks, legs, antlers, tails)
	_build_stone(state)


func _build_food(
	dark_bushes: Array[Transform3D],
	light_bushes: Array[Transform3D],
	berries: Array[Transform3D],
	bodies: Array[Transform3D],
	heads: Array[Transform3D],
	necks: Array[Transform3D],
	legs: Array[Transform3D],
	antlers: Array[Transform3D],
	tails: Array[Transform3D],
) -> void:
	Primitive.add_group(self, "Forage", Primitive.sphere(0.18, 7), BUSH_DARK, dark_bushes)
	Primitive.add_group(self, "ForageLight", Primitive.sphere(0.15, 7), BUSH_LIGHT, light_bushes)
	Primitive.add_group(self, "ForageBerries", Primitive.sphere(0.036, 6), BERRY_COLOR, berries)
	Primitive.add_group(self, "Game", Primitive.sphere(0.18, 8), DEER_BODY, bodies)
	Primitive.add_group(self, "GameHeads", Primitive.sphere(0.095, 7), DEER_BODY, heads)
	Primitive.add_group(self, "GameNecks", Primitive.cylinder(0.055, 0.045, 0.24, 5), DEER_BODY, necks)
	Primitive.add_group(self, "GameLegs", Primitive.cylinder(0.028, 0.022, 0.28, 5), DEER_DARK, legs)
	Primitive.add_group(self, "GameAntlers", Primitive.cylinder(0.013, 0.008, 0.16, 4), DEER_LIGHT, antlers)
	Primitive.add_group(self, "GameTails", Primitive.sphere(0.045, 6), DEER_LIGHT, tails)


## Buisson : deux masses vertes, une masse claire et quatre baies rouges.
func _add_bush(
	base: Vector3,
	key: String,
	dark: Array[Transform3D],
	light: Array[Transform3D],
	berries: Array[Transform3D],
) -> void:
	var rng := Rng.new(Rng.hash_string("bush|%s" % key))
	var yaw := rng.next() * TAU
	dark.append(_pose(base, 0.0, Vector3(0.0, 0.13, 0.0), 0.0, Vector3(1.0, 0.72, 1.0)))
	dark.append(_pose(base, 0.0, Vector3(-0.10, 0.14, -0.06), 0.5, Vector3(0.85, 0.7, 0.85)))
	light.append(_pose(base, 0.0, Vector3(0.10, 0.17, 0.07), yaw, Vector3(0.9, 0.72, 0.9)))
	for index in 4:
		var angle := rng.next() * TAU
		var radius := 0.08 + rng.next() * 0.11
		var height := 0.16 + rng.next() * 0.13
		var local := Vector3(cos(angle) * radius, height, sin(angle) * radius)
		berries.append(_pose(base, 0.0, local, 0.0, Vector3.ONE))


## Cap du cerf : huit directions, tirage deterministe (graine, case).
static func deer_yaw(key: String, seed: String) -> float:
	var rng := Rng.new(Rng.hash_string("%s|deer|%s" % [seed, key]))
	return float(floori(rng.next() * 8.0)) * PI * 0.25


## Transform du corps du cerf : pose longue, au-dessus du sol.
static func deer_body_transform(base: Vector3, key: String, seed: String) -> Transform3D:
	return _pose(base, deer_yaw(key, seed), Vector3(0.0, 0.42, 0.0), 0.0, Vector3(1.45, 0.85, 0.8))


## Cerf : corps allonge, cou incline, tete, quatre pattes, deux bois et tines.
func _add_deer(
	base: Vector3,
	key: String,
	seed: String,
	bodies: Array[Transform3D],
	heads: Array[Transform3D],
	necks: Array[Transform3D],
	legs: Array[Transform3D],
	antlers: Array[Transform3D],
	tails: Array[Transform3D],
) -> void:
	var yaw := deer_yaw(key, seed)
	bodies.append(deer_body_transform(base, key, seed))
	heads.append(_pose(base, yaw, Vector3(0.34, 0.63, 0.0), 0.0, Vector3(1.15, 0.95, 0.85)))
	var neck_rot := Basis(Vector3(0, 0, 1), -0.65)
	necks.append(_pose_rot(base, yaw, Vector3(0.25, 0.52, 0.0), neck_rot, Vector3.ONE))
	for side_x in [-0.16, 0.16]:
		for side_z in [-0.08, 0.08]:
			var local := Vector3(side_x, 0.16, side_z)
			legs.append(_pose(base, yaw, local, 0.0, Vector3.ONE))
	for side in [-1.0, 1.0]:
		var upright := Vector3(0.35, 0.78, side * 0.055)
		antlers.append(_pose(base, yaw, upright, 0.0, Vector3.ONE))
		var tine := Vector3(0.35, 0.82, side * 0.10)
		var tine_rot := Basis(Vector3(1, 0, 0), side * 0.8)
		antlers.append(_pose_rot(base, yaw, tine, tine_rot, Vector3.ONE))
	tails.append(_pose(base, yaw, Vector3(-0.27, 0.44, 0.0), 0.0, Vector3(0.8, 1.0, 0.8)))


func _build_stone(state: GameState) -> void:
	var big: Array[Transform3D] = []
	var small: Array[Transform3D] = []
	var seed := state.world.seed if state.world != null else ""
	for key in state.stone_deposits:
		var deposit: Deposit = state.stone_deposits[key]
		if deposit.remaining <= 0:
			continue
		var cell := Cells.parse_cell_key(str(key))
		var base := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		var rng := Rng.new(Rng.hash_string("%s|rock|%s" % [seed, str(key)]))
		var yaw := rng.next() * TAU
		big.append(_pose(base, yaw, Vector3(0.0, 0.14, 0.0), 0.0, Vector3(1.0, 0.72, 0.9)))
		small.append(_pose(base, yaw, Vector3(0.16, 0.10, 0.08), 0.2, Vector3(0.75, 0.65, 0.8)))
		small.append(_pose(base, yaw, Vector3(-0.11, 0.08, 0.13), -0.3, Vector3(0.62, 0.55, 0.7)))
	stone_count = big.size()
	Primitive.add_group(self, "Stone", Primitive.sphere(0.2, 6), STONE_LIGHT, big)
	Primitive.add_group(self, "StoneSmall", Primitive.sphere(0.14, 6), STONE_DARK, small)


static func _pose(
	base: Vector3,
	yaw: float,
	local: Vector3,
	spin: float,
	scale: Vector3,
) -> Transform3D:
	return _pose_rot(base, yaw, local, Basis(Vector3.UP, spin), scale)


static func _pose_rot(
	base: Vector3,
	yaw: float,
	local: Vector3,
	rot: Basis,
	scale: Vector3,
) -> Transform3D:
	var yaw_basis := Basis(Vector3.UP, yaw)
	var basis := yaw_basis * rot * Basis.IDENTITY.scaled(scale)
	return Transform3D(basis, base + yaw_basis * local)
