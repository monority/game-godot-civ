class_name MarkerView
extends Node3D
## Reperes des gisements vivants : cueillette (rouge), gibier (jeton ambre),
## pierre (petit rocher gris). Le bois n'a pas de repere : la foret le montre.

const FORAGE_COLOR := Color(0.761, 0.231, 0.290)
const GAME_COLOR := Color(0.851, 0.643, 0.255)
const STONE_COLOR := Color(0.541, 0.557, 0.565)

var forage_count := 0
var game_count := 0
var stone_count := 0


func build(state: GameState) -> void:
	var forage: Array[Transform3D] = []
	var game: Array[Transform3D] = []
	for key in state.food_deposits:
		var deposit: Deposit = state.food_deposits[key]
		if deposit.remaining <= 0:
			continue
		var cell := Cells.parse_cell_key(str(key))
		var center := Vector3(cell.x + 0.5, 0.17, cell.y + 0.5)
		if deposit.kind == "game":
			game.append(Transform3D(Basis.IDENTITY, Vector3(center.x, 0.28, center.z)))
		else:
			forage.append(Transform3D(Basis.IDENTITY, center))
	forage_count = forage.size()
	game_count = game.size()
	_add_group("Forage", Primitive.sphere(0.13, 8), FORAGE_COLOR, forage)
	_add_group("Game", Primitive.sphere(0.19, 8), GAME_COLOR, game)
	_build_stone(state)


func _build_stone(state: GameState) -> void:
	var stone: Array[Transform3D] = []
	for key in state.stone_deposits:
		var deposit: Deposit = state.stone_deposits[key]
		if deposit.remaining <= 0:
			continue
		var cell := Cells.parse_cell_key(str(key))
		stone.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(1.0, 0.8, 1.0)),
			Vector3(cell.x + 0.5, 0.18, cell.y + 0.5),
		))
	stone_count = stone.size()
	_add_group("Stone", Primitive.sphere(0.22, 6), STONE_COLOR, stone)


func _add_group(
	group_name: String,
	mesh: Mesh,
	color: Color,
	transforms: Array[Transform3D],
) -> void:
	if transforms.is_empty():
		return
	var node := Primitive.multi(mesh, color, transforms)
	node.name = group_name
	add_child(node)
