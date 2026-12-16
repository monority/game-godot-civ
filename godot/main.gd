extends Node3D
## Scene principale : apercu de la carte de l'age 1 en primitives.

@onready var camera: Camera3D = $Camera3D
@onready var world_view: WorldView = $WorldView


func _ready() -> void:
	var state := PreviewState.build()
	world_view.build(state)
	if state.world != null:
		_frame_camera(state.world)


func _frame_camera(world: World) -> void:
	var center := Vector3(world.width * 0.5, 0.0, world.height * 0.5)
	camera.position = center + Vector3(0.0, 27.0, 21.0)
	camera.look_at(center, Vector3.UP)
