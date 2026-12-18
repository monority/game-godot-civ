class_name DifficultyContent
extends RefCounted
## Identite et libelles des difficultes — portage de `src/content/difficulties.ts`.
## Les valeurs des regles vivent dans `domain/rules/rules.gd` (`Rules`) :
## la couche `content` ne peut pas citer `domain`.

const DEFAULT_DIFFICULTY := "standard"
const LABELS: Dictionary = {"standard": "Standard"}


## Vrai si la valeur est un identifiant de difficulte connu.
## L'ancien code prend `unknown` ; ici un non-texte rend faux.
static func is_id(value: Variant) -> bool:
	return value is String and LABELS.has(value)
