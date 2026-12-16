class_name ResidenceContent
extends RefCounted
## L'echelle des maisons — portage de `src/content/residence.ts`.
## Une maison dort 4, 5 puis 6 habitants, un palier par age.

const LEVELS: Array = [
	{"level": 1, "housing": 4},
	{"level": 2, "housing": 5},
	{"level": 3, "housing": 6},
]

## Palier d'une maison neuve, et dernier palier atteignable.
const STARTING_LEVEL := 1


static func max_level() -> int:
	return LEVELS.size()


## Definition d'un palier, ou `null` quand le palier n'existe pas.
static func level_definition(level: int) -> Variant:
	for definition in LEVELS:
		if definition["level"] == level:
			return definition
	return null
