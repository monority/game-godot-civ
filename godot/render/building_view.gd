class_name BuildingView
extends Node3D
## Decor des batiments de l'age 1 en primitives, pilote par une table de
## formes : murs (boite ou cylindre), toit (prisme, cone ou aucun). Un
## batiment non operationnel est rendu en couleurs de chantier.

## Un chantier garde les couleurs de son type, teintees vers ce gris.le
const SITE_TINT := Color(0.52, 0.5, 0.47)

## Forme de chaque type de l'age 1. `wall` : shape ("box" ou "cylinder"),
## width ou radius, height, color. `roof` (optionnel) : shape ("prism" ou
## "cone"), width ou radius, height, depth (prisme), color.
const SPECS: Dictionary = {
	colonyCenter = {
		wall = {shape = "box", width = 0.74, height = 0.5, color = Color(0.741, 0.651, 0.506)},
		roof = {shape = "prism", width = 0.82, height = 0.36, depth = 0.84, color = Color(0.647, 0.298, 0.204)},
	},
	depot = {
		wall = {shape = "box", width = 0.62, height = 0.36, color = Color(0.604, 0.478, 0.322)},
		roof = {shape = "prism", width = 0.68, height = 0.26, depth = 0.7, color = Color(0.392, 0.278, 0.173)},
	},
	residence = {
		wall = {shape = "box", width = 0.58, height = 0.34, color = Color(0.769, 0.7, 0.565)},
		roof = {shape = "prism", width = 0.68, height = 0.24, depth = 0.66, color = Color(0.678, 0.341, 0.243)},
	},
	gatheringHut = {
		wall = {shape = "box", width = 0.46, height = 0.28, color = Color(0.651, 0.573, 0.416)},
		roof = {shape = "cone", radius = 0.42, height = 0.28, color = Color(0.353, 0.588, 0.302)},
	},
	huntingCamp = {
		wall = {shape = "box", width = 0.44, height = 0.2, color = Color(0.529, 0.404, 0.278)},
		roof = {shape = "prism", width = 0.56, height = 0.26, depth = 0.6, color = Color(0.776, 0.58, 0.322)},
	},
	well = {
		wall = {shape = "cylinder", radius = 0.24, height = 0.26, color = Color(0.557, 0.573, 0.584)},
		roof = {shape = "prism", width = 0.5, height = 0.16, depth = 0.5, color = Color(0.42, 0.302, 0.2)},
	},
	lumberCamp = {
		wall = {shape = "box", width = 0.52, height = 0.3, color = Color(0.573, 0.451, 0.302)},
		roof = {shape = "prism", width = 0.62, height = 0.2, depth = 0.66, color = Color(0.302, 0.463, 0.278)},
	},
	quarry = {
		wall = {shape = "cylinder", radius = 0.3, height = 0.22, color = Color(0.596, 0.612, 0.624)},
	},
}

## Nombre de batiments rendus, par type.
var counts: Dictionary = {}
## Nombre de batiments en chantier (non operationnels).
var site_count := 0


func build(state: GameState) -> void:
	counts.clear()
	site_count = 0
	var groups := {}
	for building: Building in state.buildings.values():
		var spec: Dictionary = SPECS.get(building.type, {})
		if spec.is_empty():
			continue
		var operational := building.status == "operational"
		if not operational:
			site_count += 1
		counts[building.type] = int(counts.get(building.type, 0)) + 1
		var key := _prefix(building.type) + ("Work" if operational else "Site")
		if not groups.has(key):
			groups[key] = {"spec": spec, "work": operational, "bases": []}
		var group: Dictionary = groups[key]
		var bases: Array = group["bases"]
		bases.append(Vector3(building.x + 0.5, 0.0, building.y + 0.5))
	for key in groups:
		var group: Dictionary = groups[key]
		_build_group(
			str(key),
			group["spec"],
			bool(group["work"]),
			group["bases"],
		)


func _build_group(prefix: String, spec: Dictionary, operational: bool, bases: Array) -> void:
	var wall: Dictionary = spec["wall"]
	var wall_height := float(wall["height"])
	var roofs: Array[Transform3D] = []
	var walls: Array[Transform3D] = []
	var roof: Dictionary = spec.get("roof", {})
	var roof_height := float(roof.get("height", 0.0))
	for base: Vector3 in bases:
		walls.append(Transform3D(Basis.IDENTITY, Vector3(base.x, wall_height * 0.5, base.z)))
		if not roof.is_empty():
			roofs.append(Transform3D(
				Basis.IDENTITY,
				Vector3(base.x, wall_height + roof_height * 0.5, base.z),
			))
	var wall_color := _paint(wall["color"], operational)
	Primitive.add_group(self, prefix + "Walls", _wall_mesh(wall), wall_color, walls)
	if roof.is_empty():
		return
	var roof_color := _paint(roof["color"], operational)
	Primitive.add_group(self, prefix + "Roofs", _roof_mesh(roof), roof_color, roofs)


static func _paint(color: Color, operational: bool) -> Color:
	if operational:
		return color
	return color.lerp(SITE_TINT, 0.55)


func _wall_mesh(wall: Dictionary) -> Mesh:
	if wall["shape"] == "cylinder":
		var radius := float(wall["radius"])
		return Primitive.cylinder(radius, radius, float(wall["height"]), 8)
	var width := float(wall["width"])
	return Primitive.box(Vector3(width, float(wall["height"]), width))


func _roof_mesh(roof: Dictionary) -> Mesh:
	if roof["shape"] == "cone":
		return Primitive.cone(float(roof["radius"]), float(roof["height"]), 8)
	return Primitive.prism(Vector3(
		float(roof["width"]),
		float(roof["height"]),
		float(roof["depth"]),
	))


static func _prefix(type: String) -> String:
	return type.substr(0, 1).to_upper() + type.substr(1)
