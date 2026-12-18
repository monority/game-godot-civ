class_name Progression
extends RefCounted
## Debut du portage de `src/domain/progression/progression.ts` : technologies
## acquises et niveau d'un effet. Les jalons, les ages et leurs portes
## viendront avec les lots suivants.


## Vrai quand la technologie est dans la liste des technologies recherchees.
static func has_tech(researched_techs: Array[String], tech_id: String) -> bool:
	return researched_techs.has(tech_id)


## Nombre de technologies recherchees qui portent l'effet donne (cumul additif).
## Un identifiant absent du catalogue est ignore, comme dans l'ancien code.
static func tech_level(researched_techs: Array[String], effect: String) -> int:
	var level := 0
	for tech_id in researched_techs:
		if not TechContent.DEFINITIONS.has(tech_id):
			continue
		if TechContent.DEFINITIONS[tech_id]["effect"] == effect:
			level += 1
	return level
