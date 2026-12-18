class_name AgeOneContent
extends RefCounted
## Batiments propres au Godot, age 1, absents du catalogue TS (l'oracle de
## contenu compare `BuildingContent.DEFINITIONS` mot pour mot). Le feu de
## camp : les habitants sans poste s'y rassemblent, il brule du bois et
## remonte un peu la cible de satisfaction. La cabane de guerisseur : elle
## consomme une herbe rare par tick et soigne la colonie.

## Part des unites de cueillette qui deviennent des herbes rares (24 %).
const RARE_GATHER_RATE := 0.24

const DEFINITIONS: Dictionary = {
	waterSource = {
		type = "waterSource", display_name = "Source d'eau", display_name_plural = "Sources d'eau",
		construction_ticks = 1, money_cost = 0, wood_cost = 2, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 1, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
	campfire = {
		type = "campfire", display_name = "Feu de camp", display_name_plural = "Feux de camp",
		construction_ticks = 1, money_cost = 0, wood_cost = 2, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 0, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
	healer = {
		type = "healer", display_name = "Cabane de guérisseur", display_name_plural = "Cabanes de guérisseur",
		construction_ticks = 3, money_cost = 0, wood_cost = 5, plank_cost = 0,
		stone_cost = 1, water_cost = 0, job_capacity = 1, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
}
