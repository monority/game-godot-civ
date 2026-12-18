class_name RoadView
extends Node3D
## Dalles plates des routes posees : une boite basse par case de route, sur
## le damier.

const ROAD_COLOR := Color(0.62, 0.53, 0.38)
const ROAD_HEIGHT := 0.05

var road_cell_count := 0


func build(state: GameState) -> void:
	var transforms: Array[Transform3D] = []
	for road: Road in state.roads.values():
		for key in road.cells:
			var cell := Cells.parse_cell_key(key)
			transforms.append(Transform3D(
				Basis.IDENTITY,
				Vector3(cell.x + 0.5, 0.02 + ROAD_HEIGHT * 0.5, cell.y + 0.5),
			))
	road_cell_count = transforms.size()
	Primitive.add_group(
		self,
		"RoadCells",
		Primitive.box(Vector3(0.82, ROAD_HEIGHT, 0.82)),
		ROAD_COLOR,
		transforms,
	)
