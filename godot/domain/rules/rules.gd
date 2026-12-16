class_name Rules
extends RefCounted
## Les regles d'une partie — portage adapte de `src/domain/rules/rules.ts`
## et de la difficulte livree `standard` (`src/content/difficulties.ts`).
##
## En TypeScript, `difficulties.ts` (content) compose les constantes des
## modules de loi. En Godot, `content` ne peut pas citer `domain` : chaque
## groupe porte ici la valeur standard, et les modules de loi liront ces
## objets, jamais une constante de module.
##
## Un `Rules.new()` est deja complet : ses groupes sont neufs a chaque fois,
## donc une partie ne partage rien avec une autre.

class StorageRules:
	extends RefCounted

	var food_base_capacity := 600
	var water_base_capacity := 600
	var food_per_warehouse := 600
	var water_per_warehouse := 400
	var material_base_capacity := 150
	var material_per_depot := 150
	var material_per_large_depot := 450

	func to_dict() -> Dictionary:
		return {
			"food_base_capacity": food_base_capacity,
			"water_base_capacity": water_base_capacity,
			"food_per_warehouse": food_per_warehouse,
			"water_per_warehouse": water_per_warehouse,
			"material_base_capacity": material_base_capacity,
			"material_per_depot": material_per_depot,
			"material_per_large_depot": material_per_large_depot,
		}


class SatisfactionRules:
	extends RefCounted

	var decay_per_tick := 2
	var recovery_per_tick := 1
	var discontent_threshold := 50
	var departure_ticks := 90

	func to_dict() -> Dictionary:
		return {
			"decay_per_tick": decay_per_tick,
			"recovery_per_tick": recovery_per_tick,
			"discontent_threshold": discontent_threshold,
			"departure_ticks": departure_ticks,
		}


class NeedsRules:
	extends RefCounted

	var comfort_population_per_park := 10

	func to_dict() -> Dictionary:
		return {"comfort_population_per_park": comfort_population_per_park}


class WaterRules:
	extends RefCounted

	var pressure_max := 100
	var pressure_gain_at_blackout := 4
	var pressure_recovery_per_tick := 1
	var crisis_max_ticks := 10

	func to_dict() -> Dictionary:
		return {
			"pressure_max": pressure_max,
			"pressure_gain_at_blackout": pressure_gain_at_blackout,
			"pressure_recovery_per_tick": pressure_recovery_per_tick,
			"crisis_max_ticks": crisis_max_ticks,
		}


var storage := StorageRules.new()
var satisfaction := SatisfactionRules.new()
var needs := NeedsRules.new()
var water := WaterRules.new()


## Regles d'une difficulte, neuves a chaque appel.
## Rend `null` pour une identite inconnue (l'ancien code leve).
static func resolve(difficulty_id: String = DifficultyContent.DEFAULT_DIFFICULTY) -> Rules:
	if not DifficultyContent.is_id(difficulty_id):
		return null
	return Rules.new()


## Vue en dictionnaire, pour la comparaison a l'oracle TypeScript.
func to_dict() -> Dictionary:
	return {
		"storage": storage.to_dict(),
		"satisfaction": satisfaction.to_dict(),
		"needs": needs.to_dict(),
		"water": water.to_dict(),
	}
