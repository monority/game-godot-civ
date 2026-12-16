class_name WaterContent
extends RefCounted
## Libelles de la jauge d'eau — portage de `src/content/water.ts`.
## Le domaine rend un code, ce fichier est la seule table qui le traduit.

const PRESSURE_LEVEL_LABELS: Dictionary = {
	"normal": "normal",
	"tension": "tension",
	"crisis": "crise",
	"grave": "grave",
	"critical": "critique",
}


## Libelle d'un niveau de pression. Un niveau inconnu rend "" (limite dite :
## l'ancien code rend `undefined`).
static func pressure_level_label(level: String) -> String:
	return PRESSURE_LEVEL_LABELS.get(level, "")
