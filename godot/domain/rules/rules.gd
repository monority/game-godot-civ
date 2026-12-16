class_name Rules
extends RefCounted
## Les regles d'une partie — portage de `src/domain/rules/rules.ts` et de la
## difficulte livree `standard` (`src/content/difficulties.ts`).
##
## En TypeScript, `difficulties.ts` (content) compose les constantes des
## modules de loi. En Godot, `content` ne peut pas citer `domain` : les valeurs
## livrees vivent donc ici, seul endroit qui decide « a quel point c'est dur ».
## Les modules de loi liront les regles de l'etat (`state.rules`), jamais une
## constante de module.

const STANDARD_STORAGE: Dictionary = {
	"food_base_capacity": 600,
	"water_base_capacity": 600,
	"food_per_warehouse": 600,
	"water_per_warehouse": 400,
	"material_base_capacity": 150,
	"material_per_depot": 150,
	"material_per_large_depot": 450,
}
const STANDARD_SATISFACTION: Dictionary = {
	"decay_per_tick": 2,
	"recovery_per_tick": 1,
	"discontent_threshold": 50,
	"departure_ticks": 90,
}
const STANDARD_NEEDS: Dictionary = {
	"comfort_population_per_park": 10,
}
const STANDARD_WATER: Dictionary = {
	"pressure_max": 100,
	"pressure_gain_at_blackout": 4,
	"pressure_recovery_per_tick": 1,
	"crisis_max_ticks": 10,
}


## Regles d'une difficulte, en copie : l'etat possede ses regles et ne partage
## pas les dictionnaires du contenu.
## Rend `null` pour une identite inconnue (l'ancien code lève).
static func resolve(difficulty_id: String = DifficultyContent.DEFAULT_DIFFICULTY) -> Variant:
	if not DifficultyContent.is_id(difficulty_id):
		return null
	return {
		"storage": STANDARD_STORAGE.duplicate(),
		"satisfaction": STANDARD_SATISFACTION.duplicate(),
		"needs": STANDARD_NEEDS.duplicate(),
		"water": STANDARD_WATER.duplicate(),
	}
