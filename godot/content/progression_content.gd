class_name ProgressionContent
extends RefCounted
## Ages et jalons — portage de `src/content/progression.ts`.
## Un age existe quand il a ses jalons : `max_age` lit la table, jamais une
## seconde constante.

const STARTING_AGE := 1

## Cles texte ("1", "2", "3") comme dans le JSON de l'ancien code.
const AGE_NAMES: Dictionary = {
	"1": "Âge de la Fondation",
	"2": "Âge de l'Expansion",
	"3": "Âge de la Prospérité",
}

## Champs d'un jalon : id, label, dimension, threshold, building_type,
## resource, ticks (champs optionnels a "" ou 0 quand ils ne servent pas).
const AGE_MILESTONES: Dictionary = {
	"1": [
		{
			id = "pop28", label = "24 habitants", dimension = "population",
			threshold = 24, building_type = "", resource = "", ticks = 0,
		},
		{
			id = "granier200", label = "Nourriture 200", dimension = "stock",
			threshold = 200, building_type = "", resource = "food", ticks = 0,
		},
		{
			id = "satCorrect", label = "Satisfaction 70 % tenue 30 ticks",
			dimension = "satisfaction", threshold = 70, building_type = "",
			resource = "", ticks = 30,
		},
		{
			id = "tech1", label = "1 technologie", dimension = "techs",
			threshold = 1, building_type = "", resource = "", ticks = 0,
		},
	],
	"2": [
		{
			id = "pop50", label = "50 habitants", dimension = "population",
			threshold = 50, building_type = "", resource = "", ticks = 0,
		},
		{
			id = "satProspere", label = "Satisfaction 85 % tenue 60 ticks",
			dimension = "satisfaction", threshold = 85, building_type = "",
			resource = "", ticks = 60,
		},
		{
			id = "tech2", label = "2 technologies", dimension = "techs",
			threshold = 2, building_type = "", resource = "", ticks = 0,
		},
	],
	"3": [
		{
			id = "pop20", label = "Population 20", dimension = "population",
			threshold = 20, building_type = "", resource = "", ticks = 0,
		},
		{
			id = "food75", label = "Nourriture 75", dimension = "stock",
			threshold = 75, building_type = "", resource = "food", ticks = 0,
		},
		{
			id = "bld30", label = "30 bâtiments opérationnels",
			dimension = "buildings", threshold = 30, building_type = "",
			resource = "", ticks = 0,
		},
		{
			id = "housing20", label = "20 couchages", dimension = "housing",
			threshold = 20, building_type = "", resource = "", ticks = 0,
		},
	],
}


## Dernier age qui a des jalons.
static func max_age() -> int:
	var highest := 0
	for key in AGE_MILESTONES:
		highest = maxi(highest, int(key))
	return highest
