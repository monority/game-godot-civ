class_name SelectionView
extends Node3D
## Repere du batiment selectionne : un cadre ambre au sol autour de la case et
## un jeton au-dessus du batiment. Un seul repere, deplace ou masque ; aucun
## nœud n'est recree apres la premiere selection.

const COLOR := Color(0.98, 0.78, 0.25)
const FRAME_THICKNESS := 0.16
const FRAME_HEIGHT := 0.05
const FRAME_Y := 0.04
const PIN_Y := 1.4
const PIN_RADIUS := 0.2
const PIN_HEIGHT := 0.45

## Case marquee, ou `CellPicker.NO_CELL` quand rien n'est selectionne.
var visible_cell := CellPicker.NO_CELL
var _shown := false
var _marker: Node3D


func show_cell(cell: Vector2i) -> void:
	visible_cell = cell
	_place(Vector3(cell.x + 0.5, 0.0, cell.y + 0.5))


## Repere centre sur un point du sol (habitant en mouvement).
func show_point(point: Vector3) -> void:
	visible_cell = CellPicker.NO_CELL
	_place(Vector3(point.x, 0.0, point.z))


func clear() -> void:
	visible_cell = CellPicker.NO_CELL
	_shown = false
	if _marker != null:
		_marker.visible = false


func is_shown() -> bool:
	return _shown


func _place(point: Vector3) -> void:
	_shown = true
	var marker := _ensure_marker()
	marker.position = point
	marker.visible = true


func _ensure_marker() -> Node3D:
	if _marker != null:
		return _marker
	_marker = Node3D.new()
	_marker.name = "Marker"
	add_child(_marker)
	var span := 1.0 + FRAME_THICKNESS * 2.0
	Primitive.add_group(
		_marker,
		"Frame",
		Primitive.box(Vector3(span, FRAME_HEIGHT, FRAME_THICKNESS)),
		COLOR,
		_frame_transforms(),
	)
	var pin := MeshInstance3D.new()
	pin.name = "Pin"
	pin.mesh = Primitive.cone(PIN_RADIUS, PIN_HEIGHT, 4)
	pin.material_override = Primitive.material(COLOR)
	pin.position = Vector3(0.0, PIN_Y, 0.0)
	pin.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(pin)
	return _marker


static func _frame_transforms() -> Array[Transform3D]:
	var half := 0.5 + FRAME_THICKNESS * 0.5
	var turned := Basis(Vector3.UP, PI * 0.5)
	var transforms: Array[Transform3D] = []
	for z in [-half, half]:
		transforms.append(Transform3D(Basis.IDENTITY, Vector3(0.0, FRAME_Y, z)))
	for x in [-half, half]:
		transforms.append(Transform3D(turned, Vector3(x, FRAME_Y, 0.0)))
	return transforms
