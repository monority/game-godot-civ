class_name PersonMesh
extends RefCounted
## Jetons humains de l'age 1 en primitives : ouvrier (casque jaune et
## marteau), ouvrier charge (`worker:wood`, `worker:stone`, `worker:planks` :
## casque, marteau et sac), porteur (sac colore par marchandise) ou habitant
## (tunique).

const BODY_COLOR := Color(0.3, 0.72, 0.82)
const SKIN_COLOR := Color(0.87, 0.69, 0.52)
const HELMET_COLOR := Color(0.98, 0.82, 0.22)
const HAMMER_COLOR := Color(0.62, 0.63, 0.66)
const VILLAGER_COLOR := Color(0.79, 0.55, 0.4)
## Couleur du sac porte, selon la marchandise.
const PACK_COLORS: Dictionary = {
	"wood": Color(0.52, 0.36, 0.2),
	"water": Color(0.25, 0.55, 0.88),
	"food": Color(0.35, 0.66, 0.3),
	"stone": Color(0.55, 0.58, 0.6),
	"planks": Color(0.72, 0.58, 0.38),
}


## Cree le jeton de `kind` (`worker`, `worker:<charge>`, `villager`, `wood`,
## `water`, `food`, `stone`, `planks`) et l'ajoute a `parent`.
static func make(parent: Node3D, kind: String) -> Node3D:
	var worker := kind == "worker" or kind.begins_with("worker:")
	var villager := kind == "villager"
	var token := Node3D.new()
	token.name = "Worker" if worker else ("Villager" if villager else "Carrier")
	token.set_meta("kind", kind)
	parent.add_child(token)
	var body_color := VILLAGER_COLOR if villager else BODY_COLOR
	Primitive.add_group(
		token, "Body", Primitive.cylinder(0.14, 0.12, 0.36, 6), body_color,
		[Primitive.placed(0.0, 0.18, 0.0)],
	)
	Primitive.add_group(
		token, "Head", Primitive.sphere(0.1, 6), SKIN_COLOR,
		[Primitive.placed(0.0, 0.46, 0.0)],
	)
	if worker:
		_add_tools(token)
		if kind != "worker":
			_add_pack(token, kind.trim_prefix("worker:"))
	elif not villager:
		_add_pack(token, kind)
	return token


static func _add_pack(token: Node3D, kind: String) -> void:
	var color: Color = PACK_COLORS.get(kind, PACK_COLORS["wood"])
	Primitive.add_group(
		token, "Pack", Primitive.box(Vector3(0.2, 0.22, 0.14)), color,
		[Primitive.placed(0.0, 0.3, -0.16)],
	)


static func _add_tools(token: Node3D) -> void:
	Primitive.add_group(
		token, "Helmet", Primitive.cone(0.14, 0.13, 6), HELMET_COLOR,
		[Primitive.placed(0.0, 0.58, 0.0)],
	)
	var hammer := Primitive.multi(
		Primitive.box(Vector3(0.06, 0.22, 0.06)),
		HAMMER_COLOR,
		[Primitive.placed(0.2, 0.36, 0.0)],
	)
	hammer.name = "Hammer"
	token.add_child(hammer)
