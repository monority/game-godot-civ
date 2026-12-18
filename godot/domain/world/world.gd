class_name World
extends RefCounted
## Le monde de la partie — portage de `src/domain/world/world.ts`.
## La carte est deterministe : memes parametres, meme graine, memes obstacles.
## Les cases bloquees viennent de la configuration (massifs) puis d'un tirage
## d'obstacles (`floor(largeur x hauteur x 0,06)`).

var seed := ""
var width := 0
var height := 0
## Toutes les cases non praticables, cle "x,y" -> true.
var blocked_cells := {}


## Cree un monde depuis une configuration : seed, width, height et
## blocked_cells optionnel (liste de cles "x,y"). Rend `null` avec une erreur
## si la taille est invalide ou une case bloquee hors bornes (l'ancien code
## leve).
static func create(config: Dictionary) -> World:
	var width_value := int(config.get("width", 0))
	var height_value := int(config.get("height", 0))
	if width_value < 1 or height_value < 1:
		push_error("taille de monde invalide : %d x %d" % [width_value, height_value])
		return null
	var world := World.new()
	world.seed = str(config.get("seed", ""))
	world.width = width_value
	world.height = height_value
	var explicit: Array = config.get("blocked_cells", [])
	for key in explicit:
		var cell := Cells.parse_cell_key(str(key))
		if not world.in_bounds(cell.x, cell.y):
			push_error("case bloquee hors bornes : %s" % str(key))
			return null
		world.blocked_cells[str(key)] = true
	var rng := Rng.new(Rng.hash_string(world.seed) ^ 0x5e2d)
	var obstacle_count := floori(float(width_value * height_value) * 0.06)
	for _index in range(obstacle_count):
		var x := floori(rng.next() * float(width_value))
		var y := floori(rng.next() * float(height_value))
		world.blocked_cells[Cells.cell_key(x, y)] = true
	return world


## Vrai quand la case est sur la carte.
func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


## Vrai quand la case est un obstacle ou une case de massif.
func is_blocked(x: int, y: int) -> bool:
	return blocked_cells.has(Cells.cell_key(x, y))
