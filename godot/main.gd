extends Node3D
## Scene principale : ouverture reelle de l'age 1 en primitives.

@onready var camera: Camera3D = $Camera3D
@onready var world_view: WorldView = $WorldView


func _ready() -> void:
	var cell := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(cell.x, cell.y)
	world_view.build(state)
	if state.world != null:
		_frame_camera(state.world)


func _frame_camera(world: World) -> void:
	var center := Vector3(world.width * 0.5, 0.0, world.height * 0.5)
	camera.position = center + Vector3(0.0, 27.0, 21.0)
	camera.look_at(center, Vector3.UP)
