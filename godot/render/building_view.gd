class_name BuildingView
extends Node3D
## Decor des batiments de l'ouverture : le Centre de colonie et le depot du
## kit, en primitives. Les autres types viendront avec leurs commandes.

const CENTER_WALL := Color(0.741, 0.651, 0.506)
const CENTER_ROOF := Color(0.647, 0.298, 0.204)
const DEPOT_WALL := Color(0.604, 0.478, 0.322)
const DEPOT_ROOF := Color(0.392, 0.278, 0.173)

var center_count := 0
var depot_count := 0


func build(state: GameState) -> void:
	var centers: Array[Transform3D] = []
	var depots: Array[Transform3D] = []
	for building: Building in state.buildings.values():
		if building.type == "colonyCenter":
			centers.append(Primitive.placed(building.x + 0.5, 0.0, building.y + 0.5))
		elif building.type == "depot":
			depots.append(Primitive.placed(building.x + 0.5, 0.0, building.y + 0.5))
	center_count = centers.size()
	depot_count = depots.size()
	_build_family(
		"Centers", centers,
		0.74, 0.5, CENTER_WALL,
		0.82, 0.36, 0.84, CENTER_ROOF,
	)
	_build_family(
		"Depots", depots,
		0.62, 0.36, DEPOT_WALL,
		0.68, 0.26, 0.7, DEPOT_ROOF,
	)


func _build_family(
	group: String,
	bases: Array[Transform3D],
	wall_width: float,
	wall_height: float,
	wall_color: Color,
	roof_width: float,
	roof_height: float,
	roof_depth: float,
	roof_color: Color,
) -> void:
	if bases.is_empty():
		return
	var walls: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	for base in bases:
		var pos := base.origin
		walls.append(Transform3D(Basis.IDENTITY, Vector3(pos.x, wall_height * 0.5, pos.z)))
		roofs.append(Transform3D(
			Basis.IDENTITY,
			Vector3(pos.x, wall_height + roof_height * 0.5, pos.z),
		))
	Primitive.add_group(
		self, group + "Walls", Primitive.box(Vector3(wall_width, wall_height, wall_width)),
		wall_color, walls,
	)
	Primitive.add_group(
		self, group + "Roofs", Primitive.prism(Vector3(roof_width, roof_height, roof_depth)),
		roof_color, roofs,
	)
