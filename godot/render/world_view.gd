class_name WorldView
extends Node3D
## Assemble le decor du monde de l'age 1 : sol et massifs, foret libre,
## batiments, reperes des gisements.

var terrain: TerrainView
var forest: ForestView
var buildings: BuildingView
var markers: MarkerView


func build(state: GameState) -> void:
	if state.world == null:
		return
	var config := WorldContent.WORLD_CONFIG
	terrain = TerrainView.new()
	terrain.name = "Terrain"
	terrain.build(state.world, config["blocked_cells"])
	add_child(terrain)
	forest = ForestView.new()
	forest.name = "Forest"
	forest.build(state, config["forests"])
	add_child(forest)
	buildings = BuildingView.new()
	buildings.name = "Buildings"
	buildings.build(state)
	add_child(buildings)
	markers = MarkerView.new()
	markers.name = "Markers"
	markers.build(state)
	add_child(markers)
