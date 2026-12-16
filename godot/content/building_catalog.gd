class_name BuildingCatalog
extends RefCounted
## Catalogue unifie des batiments de l'age 1 : les types portes du TS
## (`BuildingContent`) d'abord, puis les types Godot seulement
## (`AgeOneContent`). L'oracle de contenu continue de comparer
## `BuildingContent.DEFINITIONS` seul ; les lecteurs du jeu passent ici.

static func has_type(type: String) -> bool:
	return BuildingContent.DEFINITIONS.has(type) or AgeOneContent.DEFINITIONS.has(type)


## Definition d'un type (catalogue TS puis Godot), {} si le type est inconnu.
static func definition(type: String) -> Dictionary:
	if BuildingContent.DEFINITIONS.has(type):
		return BuildingContent.DEFINITIONS[type]
	return AgeOneContent.DEFINITIONS.get(type, {})


## Types de l'age 1 posables par le joueur : catalogue TS dans son ordre,
## puis types Godot, Centre exclu. La source d'eau naturelle remplace le puits
## a la meme position (touche 4) ; le puits TS reste connu du catalogue pour
## les oracles et les parties portees.
static func age_one_tools() -> Array[String]:
	var tools: Array[String] = []
	for source in [BuildingContent.DEFINITIONS, AgeOneContent.DEFINITIONS]:
		for type in source:
			var definition: Dictionary = source[type]
			var age_one := int(definition["required_age"]) <= ProgressionContent.STARTING_AGE
			var open := str(definition["requires_tech"]) == ""
			if age_one and open and type != "colonyCenter":
				tools.append(type)
	var well_index := tools.find("well")
	var source_index := tools.find("waterSource")
	if well_index >= 0 and source_index >= 0:
		tools.remove_at(source_index)
		tools[well_index] = "waterSource"
	return tools
