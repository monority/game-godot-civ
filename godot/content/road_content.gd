class_name RoadContent
extends RefCounted
## Prix des routes — portage de `src/content/roads.ts`.
## La route se paie a partir de l'age 3 (`ROAD_PRICE_START_AGE`).

const ROAD_MONEY_COST_PER_CELL := 5
const ROAD_PRICE_START_AGE := 3


## Prix d'une cellule de route a l'age donne.
## L'ancien code prend un etat `{ age }` ; ici on passe l'age directement.
static func money_cost_per_cell(age: int) -> int:
	return ROAD_MONEY_COST_PER_CELL if age >= ROAD_PRICE_START_AGE else 0
