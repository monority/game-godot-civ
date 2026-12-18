class_name BuildingView
extends Node3D
## Decor des batiments de l'age 1 en primitives, pilote par une table de
## formes : murs (boite ou cylindre), toit (prisme, cone ou aucun). Un
## batiment operationnel est complet. Un chantier montre une dalle, un
## echafaudage, un tas de materiaux et des murs qui montent avec le travail
## (`SiteProgress.work_fraction`) ; le toit arrive avec l'operationnel.

## Un chantier garde les couleurs de son type, teintees vers ce gris.
const SITE_TINT := Color(0.52, 0.5, 0.47)
const FOUNDATION_COLOR := Color(0.55, 0.53, 0.5)
const SCAFFOLD_COLOR := Color(0.58, 0.42, 0.24)
const MATERIAL_COLOR := Color(0.64, 0.46, 0.27)
## Poteau d'echafaudage (hauteur 1, echelee par la hauteur du batiment).
const POST_SIZE := Vector3(0.05, 1.0, 0.05)
const BAR_SIZE := Vector3(0.9, 0.045, 0.045)
const FOUNDATION_SIZE := Vector3(0.86, 0.05, 0.86)
const PILE_SIZE := Vector3(0.3, 0.08, 0.18)
## Drapeau des chantiers prioritaires (meme ambre que la selection).
const PRIORITY_COLOR := Color(0.96, 0.78, 0.24)
const POLE_SIZE := Vector3(0.04, 0.52, 0.04)
const FLAG_SIZE := Vector3(0.22, 0.14, 0.03)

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
	campfire = {
		wall = {shape = "cylinder", radius = 0.32, height = 0.1, color = Color(0.5, 0.48, 0.45)},
		roof = {shape = "cone", radius = 0.16, height = 0.36, color = Color(0.96, 0.55, 0.16)},
	},
	healer = {
		wall = {shape = "box", width = 0.5, height = 0.32, color = Color(0.78, 0.76, 0.62)},
		roof = {shape = "prism", width = 0.58, height = 0.24, depth = 0.62, color = Color(0.25, 0.62, 0.42)},
	},
	waterSource = {
		wall = {shape = "cylinder", radius = 0.3, height = 0.08, color = Color(0.25, 0.58, 0.82)},
	},
}

## Nombre de batiments rendus, par type.
var counts: Dictionary = {}
## Nombre de batiments en chantier (non operationnels).
var site_count := 0


func build(state: GameState) -> void:
	_clear()
	counts.clear()
	site_count = 0
	var groups := {}
	var sites: Array[Dictionary] = []
	for building: Building in state.buildings.values():
		_register(building, groups, sites)
	for key in groups:
		var group: Dictionary = groups[key]
		_build_group(str(key), group["spec"], group["bases"])
	if not sites.is_empty():
		_build_sites(sites)


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.free()


func _register(building: Building, groups: Dictionary, sites: Array[Dictionary]) -> void:
	var spec: Dictionary = SPECS.get(building.type, {})
	if spec.is_empty():
		return
	counts[building.type] = int(counts.get(building.type, 0)) + 1
	var base := Vector3(building.x + 0.5, 0.0, building.y + 0.5)
	if SiteProgress.is_site(building):
		site_count += 1
		sites.append({
			"type": building.type,
			"spec": spec,
			"base": base,
			"work": SiteProgress.work_fraction(building),
			"priority": building.priority,
		})
		return
	var key := _prefix(building.type) + "Work"
	if not groups.has(key):
		groups[key] = {"spec": spec, "bases": []}
	groups[key]["bases"].append(base)


func _build_group(prefix: String, spec: Dictionary, bases: Array) -> void:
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
	Primitive.add_group(self, prefix + "Walls", _wall_mesh(wall), wall["color"], walls)
	if roof.is_empty():
		return
	Primitive.add_group(self, prefix + "Roofs", _roof_mesh(roof), roof["color"], roofs)


## Decor commun des chantiers : dalle, tas de materiaux, echafaudage, puis
## les murs de chaque type qui montent avec le travail.
func _build_sites(sites: Array[Dictionary]) -> void:
	var foundations: Array[Transform3D] = []
	var piles: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	var bars: Array[Transform3D] = []
	var poles: Array[Transform3D] = []
	var flags: Array[Transform3D] = []
	var walls := {}
	for site in sites:
		var base: Vector3 = site["base"]
		var spec: Dictionary = site["spec"]
		var height := float(spec["wall"]["height"])
		foundations.append(Transform3D(Basis.IDENTITY, Vector3(base.x, 0.03, base.z)))
		_add_pile(base, piles)
		_add_scaffold(base, height, posts, bars)
		_add_site_wall(site, walls)
		if bool(site["priority"]):
			_add_flag(base, height, poles, flags)
	Primitive.add_group(
		self, "SiteFoundations", Primitive.box(FOUNDATION_SIZE), FOUNDATION_COLOR, foundations,
	)
	Primitive.add_group(
		self, "SiteScaffolds", Primitive.box(POST_SIZE), SCAFFOLD_COLOR, posts,
	)
	Primitive.add_group(
		self, "SiteScaffoldBars", Primitive.box(BAR_SIZE), SCAFFOLD_COLOR, bars,
	)
	Primitive.add_group(
		self, "SiteMaterials", Primitive.box(PILE_SIZE), MATERIAL_COLOR, piles,
	)
	Primitive.add_group(
		self, "SitePriorityPoles", Primitive.box(POLE_SIZE), PRIORITY_COLOR, poles,
	)
	Primitive.add_group(
		self, "SitePriorityFlags", Primitive.box(FLAG_SIZE), PRIORITY_COLOR, flags,
	)
	for type_name in walls:
		var group: Dictionary = walls[type_name]
		var wall: Dictionary = group["spec"]["wall"]
		var transforms: Array[Transform3D] = group["transforms"]
		Primitive.add_group(
			self,
			_prefix(str(type_name)) + "SiteWalls",
			_wall_mesh(wall),
			_paint(wall["color"], false),
			transforms,
		)


static func _add_pile(base: Vector3, piles: Array[Transform3D]) -> void:
	var spot := Vector3(base.x + 0.3, 0.06, base.z - 0.3)
	piles.append(Transform3D(Basis.IDENTITY, spot))
	piles.append(Transform3D(Basis(Vector3.UP, 0.35), spot + Vector3(0.02, 0.08, 0.02)))


static func _add_scaffold(
	base: Vector3,
	height: float,
	posts: Array[Transform3D],
	bars: Array[Transform3D],
) -> void:
	var post_height := height + 0.34
	var post_basis := Basis.IDENTITY.scaled(Vector3(1.0, post_height, 1.0))
	var top := post_height - 0.06
	for side_x in [-0.42, 0.42]:
		for side_z in [-0.42, 0.42]:
			posts.append(Transform3D(
				post_basis,
				Vector3(base.x + side_x, post_height * 0.5, base.z + side_z),
			))
	var along_x := Basis.IDENTITY
	var along_z := Basis(Vector3.UP, PI * 0.5)
	for side in [-0.42, 0.42]:
		bars.append(Transform3D(along_x, Vector3(base.x, top, base.z + side)))
		bars.append(Transform3D(along_z, Vector3(base.x + side, top, base.z)))


## Drapeau au-dessus de l'echafaudage d'un chantier prioritaire.
static func _add_flag(
	base: Vector3,
	height: float,
	poles: Array[Transform3D],
	flags: Array[Transform3D],
) -> void:
	var bottom := height + 0.34
	poles.append(Transform3D(Basis.IDENTITY, Vector3(base.x - 0.3, bottom + 0.26, base.z)))
	flags.append(Transform3D(Basis.IDENTITY, Vector3(base.x - 0.17, bottom + 0.45, base.z)))


## Transform d'un mur de chantier : hauteur `wall_height` fois `work`,
## pose sur la dalle.
static func site_wall_transform(base: Vector3, wall_height: float, work: float) -> Transform3D:
	var scaled := Basis.IDENTITY.scaled(Vector3(1.0, work, 1.0))
	return Transform3D(scaled, Vector3(base.x, wall_height * work * 0.5, base.z))


static func _add_site_wall(site: Dictionary, walls: Dictionary) -> void:
	var work := float(site["work"])
	if work <= 0.01:
		return
	var type_name: String = str(site["type"])
	if not walls.has(type_name):
		var fresh: Array[Transform3D] = []
		walls[type_name] = {"spec": site["spec"], "transforms": fresh}
	var spec: Dictionary = site["spec"]
	var base: Vector3 = site["base"]
	var transforms: Array[Transform3D] = walls[type_name]["transforms"]
	transforms.append(
		site_wall_transform(base, float(spec["wall"]["height"]), work),
	)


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
