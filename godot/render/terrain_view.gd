class_name TerrainView
extends Node3D
## Decor du sol : plaque de fond, damier, pics des massifs, rochers des
## obstacles tires. Compteurs exposes pour les tests.

const GROUND_COLOR := Color(0.133, 0.208, 0.173)
const LIGHT_TILE := Color(0.153, 0.231, 0.188)
const DARK_TILE := Color(0.122, 0.184, 0.153)
const MOUNTAIN_COLOR := Color(0.290, 0.318, 0.333)
const OBSTACLE_COLOR := Color(0.224, 0.259, 0.302)

var mountain_count := 0
var obstacle_count := 0


func build(world: World, mountain_keys: Array) -> void:
	_build_ground(world)
	_build_tiles(world)
	var mountains := {}
	for key in mountain_keys:
		mountains[str(key)] = true
	_build_mountains(world, mountains)
	_build_obstacles(world, mountains)


func _build_ground(world: World) -> void:
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = Primitive.box(Vector3(world.width, 0.2, world.height))
	ground.material_override = Primitive.material(GROUND_COLOR)
	ground.position = Vector3(world.width * 0.5, -0.1, world.height * 0.5)
	add_child(ground)


func _build_tiles(world: World) -> void:
	var light: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	for y in world.height:
		for x in world.width:
			var transform := Primitive.placed(x + 0.5, 0.01, y + 0.5)
			if (x + y) % 2 == 0:
				light.append(transform)
			else:
				dark.append(transform)
	var mesh := Primitive.box(Vector3(0.96, 0.02, 0.96))
	var light_node := Primitive.multi(mesh, LIGHT_TILE, light)
	light_node.name = "TilesLight"
	add_child(light_node)
	var dark_node := Primitive.multi(mesh, DARK_TILE, dark)
	dark_node.name = "TilesDark"
	add_child(dark_node)


func _build_mountains(world: World, mountains: Dictionary) -> void:
	var transforms: Array[Transform3D] = []
	for key in mountains:
		var cell := Cells.parse_cell_key(str(key))
		var rng := Rng.new(Rng.hash_string("%s|mountain|%s" % [world.seed, str(key)]))
		var height := 1.1 + rng.next() * 0.9
		var width := 0.85 + rng.next() * 0.25
		transforms.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(width, height, width)),
			Vector3(cell.x + 0.5, height * 0.5, cell.y + 0.5),
		))
	mountain_count = transforms.size()
	if mountain_count == 0:
		return
	var node := Primitive.multi(Primitive.cone(0.62, 1.0, 6), MOUNTAIN_COLOR, transforms)
	node.name = "Mountains"
	add_child(node)


func _build_obstacles(world: World, mountains: Dictionary) -> void:
	var transforms: Array[Transform3D] = []
	var small: Array[Transform3D] = []
	for key in world.blocked_cells:
		if mountains.has(str(key)):
			continue
		var cell := Cells.parse_cell_key(str(key))
		var rng := Rng.new(Rng.hash_string("%s|obstacle|%s" % [world.seed, str(key)]))
		var size := 0.75 + rng.next() * 0.35
		var base := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		transforms.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(size, size, size)),
			base + Vector3(0.0, 0.16 * size, 0.0),
		))
		small.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(size * 0.55, size * 0.4, size * 0.55)),
			base + Vector3(0.24 * size, 0.07 * size, 0.2 * size),
		))
		small.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(size * 0.5, size * 0.35, size * 0.5)),
			base + Vector3(-0.24 * size, 0.06 * size, 0.18 * size),
		))
	obstacle_count = transforms.size()
	if obstacle_count == 0:
		return
	var mesh := Primitive.sphere(0.3, 6)
	mesh.height = 0.42
	var node := Primitive.multi(mesh, OBSTACLE_COLOR, transforms)
	node.name = "Obstacles"
	add_child(node)
	var extra := Primitive.multi(mesh, OBSTACLE_COLOR.darkened(0.18), small)
	extra.name = "ObstaclesSmall"
	add_child(extra)
