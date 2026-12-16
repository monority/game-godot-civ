class_name PriceContent
extends RefCounted
## Prix des batiments selon l'age — portage de `src/content/prices.ts`.
## Trois lecteurs (validation, paiement, etiquette de palette) passent ici.

## Batiments dont le bois devient des PLANCHES a partir de l'age 2.
const PLANKS_AT_AGE_2: Array = [
	"residence",
	"farm",
	"gatheringHut",
	"lumberCamp",
	"well",
	"park",
]

## Batiments dont la PIERRE n'arrive qu'a l'age 2 (le puits).
const STONE_FROM_AGE_2: Array = ["well"]


## Bois et planches d'un batiment a l'age donne.
static func building_material_cost(type: String, age: int) -> Dictionary:
	var definition: Dictionary = BuildingContent.DEFINITIONS[type]
	if age >= 2 and PLANKS_AT_AGE_2.has(type):
		return {"wood": 0, "planks": definition["wood_cost"]}
	return {"wood": definition["wood_cost"], "planks": definition["plank_cost"]}


## Pierre d'un batiment a l'age donne.
static func building_stone_cost(type: String, age: int) -> int:
	if age < 2 and STONE_FROM_AGE_2.has(type):
		return 0
	return BuildingContent.DEFINITIONS[type]["stone_cost"]
