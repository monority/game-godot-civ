class_name OpeningContent
extends RefCounted
## Ouvertures livrees — portage de `src/content/openings.ts`.
## `D2_OPENING` est la colonie de depart de l'ancien code (tests, bancs) ;
## `START_KIT` est le village vide ou le joueur pose son Centre.

const D2_OPENING: Dictionary = {
	population = 10, residences = 10, wells = 5, parks = 1,
	food = 60, water = 40, wood = 12, planks = 0,
}

const START_KIT: Dictionary = {
	population = 5, food = 0, water = 0, wood = 30, planks = 0,
}

## Case de pose du Centre pour la scene de l'age 1, tant qu'il n'y a pas
## encore d'entree joueur : libre sur la carte, pres d'une cueillette.
const DEFAULT_CENTER_CELL := Vector2i(12, 12)
