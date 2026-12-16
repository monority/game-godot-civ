class_name Primitive
extends RefCounted
## Fabrique de primitives du rendu : materiaux mats, maillages basse
## definition et lots `MultiMeshInstance3D` (un nœud par famille).


static func material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func cylinder(
	bottom_radius: float,
	top_radius: float,
	height: float,
	sides: int = 6,
) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom_radius
	mesh.top_radius = top_radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


static func cone(radius: float, height: float, sides: int = 6) -> CylinderMesh:
	return cylinder(radius, 0.0, height, sides)


static func prism(size: Vector3) -> PrismMesh:
	var mesh := PrismMesh.new()
	mesh.size = size
	return mesh


static func sphere(radius: float, segments: int = 8) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(2, segments / 2)
	return mesh


## Lot d'instances d'un meme maillage et d'une meme couleur.
static func multi(
	mesh: Mesh,
	color: Color,
	transforms: Array[Transform3D],
) -> MultiMeshInstance3D:
	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = mesh
	multi_mesh.instance_count = transforms.size()
	for index in transforms.size():
		multi_mesh.set_instance_transform(index, transforms[index])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi_mesh
	node.material_override = material(color)
	return node


## Ajoute a `parent` un lot nomme, saute s'il n'y a aucune instance.
static func add_group(
	parent: Node3D,
	group_name: String,
	mesh: Mesh,
	color: Color,
	transforms: Array[Transform3D],
) -> void:
	if transforms.is_empty():
		return
	var node := multi(mesh, color, transforms)
	node.name = group_name
	parent.add_child(node)


## Transform d'une forme posee a (x, y, z), avec une echelle uniforme.
static func placed(x: float, y: float, z: float, scale: float = 1.0) -> Transform3D:
	return Transform3D(
		Basis.IDENTITY.scaled(Vector3(scale, scale, scale)),
		Vector3(x, y, z),
	)
