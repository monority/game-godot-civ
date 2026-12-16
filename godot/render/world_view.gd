class_name WorldView
extends Node3D
## Assemble le decor du monde de l'age 1 : sol et massifs, foret libre,
## batiments, routes, reperes des gisements. `refresh` vide la vue avant de
## la reconstruire : poser un batiment ne laisse aucun ancien nœud.

var terrain: TerrainView
var forest: ForestView
var buildings: BuildingView
var roads: RoadView
var markers: MarkerView


func refresh(state: GameState) -> void:
	_clear()
	if state.world == null:
		return
	var config := WorldContent.WORLD_CONFIG
	terrain = TerrainView.new()
	_attach(terrain, "Terrain")
	terrain.build(state.world, config["blocked_cells"])
	forest = ForestView.new()
	_attach(forest, "Forest")
	forest.build(state, config["forests"])
	buildings = BuildingView.new()
	_attach(buildings, "Buildings")
	buildings.build(state)
	roads = RoadView.new()
	_attach(roads, "Roads")
	roads.build(state)
	markers = MarkerView.new()
	_attach(markers, "Markers")
	markers.build(state)


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	terrain = null
	forest = null
	buildings = null
	roads = null
	markers = null


func _attach(node: Node3D, node_name: String) -> void:
	node.name = node_name
	add_child(node)
