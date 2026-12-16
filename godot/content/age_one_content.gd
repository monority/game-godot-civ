class_name AgeOneContent
extends RefCounted
## Batiments propres au Godot, age 1, absents du catalogue TS (l'oracle de
## contenu compare `BuildingContent.DEFINITIONS` mot pour mot). Le feu de
## camp : les habitants sans poste s'y rassemblent, il brule du bois et
## remonte un peu la cible de satisfaction.

const DEFINITIONS: Dictionary = {
	campfire = {
		type = "campfire", display_name = "Feu de camp", display_name_plural = "Feux de camp",
		construction_ticks = 1, money_cost = 0, wood_cost = 2, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 0, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
}
