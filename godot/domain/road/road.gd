class_name Road
extends RefCounted
## Routes de la colonie — portage de `src/domain/road/road.ts`.
## Une route est une liste de cases persistee ; le cout de pose vit dans les
## commandes, pas ici.

var id := ""
## Cles canoniques, triees par y puis x.
var cells: Array[String] = []


## Cree une route : copie les cases et les trie dans l'ordre canonique.
static func create(id_value: String, cells_value: Array[String]) -> Road:
	var road := Road.new()
	road.id = id_value
	road.cells = Cells.sorted_cell_keys(cells_value)
	return road


## Ensemble des cases occupees par toutes les routes ("x,y" -> true).
static func all_road_cells(roads: Dictionary) -> Dictionary:
	var occupied := {}
	for road: Road in roads.values():
		for key in road.cells:
			occupied[key] = true
	return occupied


## Cases ou un ouvrier peut marcher pour rejoindre un poste : les routes
## posees, PLUS la case de chaque Centre et les huit cases de son carre
## (le Centre est le premier noeur du village, Step167-bis). Un poste pose
## autour du Centre travaille donc sans route ; une route reste le seul
## chemin vers un poste eloigne.
static func access_cells(roads: Dictionary, centers: Array[Vector2i]) -> Dictionary:
	var cells := all_road_cells(roads)
	for center in centers:
		cells[Cells.cell_key(center.x, center.y)] = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				cells[Cells.cell_key(center.x + dx, center.y + dy)] = true
	return cells
