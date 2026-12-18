class_name PreviewView
extends Node3D
## Dalle de survol : la case visee par la souris, verte si la pose est
## acceptee, rouge sinon. Une seule dalle, affichee ou cachee.

const VALID_COLOR := Color(0.29, 0.72, 0.36)
const INVALID_COLOR := Color(0.8, 0.27, 0.23)

var visible_cell := Vector2i(-1, -1)
var is_valid := false
var _tile: MeshInstance3D


func show_cell(cell: Vector2i, valid: bool) -> void:
	visible_cell = cell
	is_valid = valid
	var tile := _ensure_tile()
	var material := tile.material_override as StandardMaterial3D
	material.albedo_color = VALID_COLOR if valid else INVALID_COLOR
	tile.position = Vector3(cell.x + 0.5, 0.05, cell.y + 0.5)
	tile.visible = true


func clear() -> void:
	visible_cell = CellPicker.NO_CELL
	is_valid = false
	if _tile != null:
		_tile.visible = false


func _ensure_tile() -> MeshInstance3D:
	if _tile == null:
		_tile = MeshInstance3D.new()
		_tile.name = "Cell"
		_tile.mesh = Primitive.box(Vector3(0.92, 0.04, 0.92))
		_tile.material_override = Primitive.material(VALID_COLOR)
		_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_tile)
	return _tile
