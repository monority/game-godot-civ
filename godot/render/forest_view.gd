class_name ForestView
extends Node3D
## Foret libre : les arbres sont places hors grille dans des ellipses de
## `WorldContent.WORLD_CONFIG["forests"]`, par un tirage deterministe.
## Les cellules de bois restent invisibles : le decor seulement montre la foret.

const EDGE_MARGIN := 0.2
const ATTEMPT_FACTOR := 8
const TRUNK_COLOR := Color(0.298, 0.204, 0.133)
const FOLIAGE_DARK := Color(0.106, 0.373, 0.196)
const FOLIAGE_LIGHT := Color(0.157, 0.459, 0.243)

var tree_count := 0


## Positions et tailles des arbres : une position libre par place prevue,
## hors cases bloquees et a `EDGE_MARGIN` des bords. Meme graine, meme foret.
static func tree_spots(world: World, forests: Array) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	for zone_index in forests.size():
		var zone: Dictionary = forests[zone_index]
		var rng := Rng.new(Rng.hash_string("%s|forest|%d" % [world.seed, zone_index]))
		var wanted := int(zone.get("trees", 0))
		var attempts := 0
		var placed := 0
		while placed < wanted and attempts < wanted * ATTEMPT_FACTOR:
			attempts += 1
			var angle := rng.next() * TAU
			var radius := sqrt(rng.next())
			var x := float(zone["x"]) + cos(angle) * radius * float(zone["radius_x"])
			var y := float(zone["y"]) + sin(angle) * radius * float(zone["radius_y"])
			if x < EDGE_MARGIN or y < EDGE_MARGIN:
				continue
			if x > float(world.width) - EDGE_MARGIN or y > float(world.height) - EDGE_MARGIN:
				continue
			if world.is_blocked(floori(x), floori(y)):
				continue
			var size := 0.8 + rng.next() * 0.5
			spots.append({"x": x, "y": y, "size": size})
			placed += 1
	return spots


func build(state: GameState, forests: Array) -> void:
	tree_count = 0
	if state.world == null:
		return
	var spots := tree_spots(state.world, forests)
	var trunks: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	var light: Array[Transform3D] = []
	var skirts_dark: Array[Transform3D] = []
	var skirts_light: Array[Transform3D] = []
	for index in spots.size():
		var spot: Dictionary = spots[index]
		var x := float(spot["x"])
		var y := float(spot["y"])
		var size := float(spot["size"])
		var scale := Vector3(size, size, size)
		trunks.append(Transform3D(Basis.IDENTITY.scaled(scale), Vector3(x, 0.175 * size, y)))
		var canopy := Transform3D(Basis.IDENTITY.scaled(scale), Vector3(x, 0.62 * size, y))
		var skirt := Transform3D(Basis.IDENTITY.scaled(scale), Vector3(x, 0.36 * size, y))
		if index % 2 == 0:
			dark.append(canopy)
			skirts_dark.append(skirt)
		else:
			light.append(canopy)
			skirts_light.append(skirt)
	tree_count = spots.size()
	Primitive.add_group(self, "Trunks", Primitive.cylinder(0.07, 0.045, 0.35, 5), TRUNK_COLOR, trunks)
	Primitive.add_group(self, "SkirtsDark", Primitive.cone(0.28, 0.42, 6), FOLIAGE_DARK, skirts_dark)
	Primitive.add_group(self, "SkirtsLight", Primitive.cone(0.28, 0.42, 6), FOLIAGE_LIGHT, skirts_light)
	Primitive.add_group(self, "CanopyDark", Primitive.cone(0.32, 0.7, 6), FOLIAGE_DARK, dark)
	Primitive.add_group(self, "CanopyLight", Primitive.cone(0.32, 0.7, 6), FOLIAGE_LIGHT, light)
