class_name Network
extends RefCounted
## Acces par route — portage de `src/domain/network/network.ts`.
## L'adjacence est orthogonale : une case accede au reseau quand une de ses
## quatre voisines porte une route. La case elle-meme ne compte pas.

## Vrai quand une des quatre cases voisines de (x, y) est dans `cells`.
## `cells` est un ensemble de cles canoniques ("x,y" -> true).
static func is_adjacent_to_cells(cells: Dictionary, x: int, y: int) -> bool:
	return (
		cells.has(Cells.cell_key(x - 1, y))
		or cells.has(Cells.cell_key(x + 1, y))
		or cells.has(Cells.cell_key(x, y - 1))
		or cells.has(Cells.cell_key(x, y + 1))
	)


## Forme ponctuelle : rassemble les cases de route elle-meme. Preferer
## `is_adjacent_to_cells` dans une boucle.
static func is_adjacent_to_road(roads: Dictionary, x: int, y: int) -> bool:
	return is_adjacent_to_cells(Road.all_road_cells(roads), x, y)
