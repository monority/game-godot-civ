class_name HeatingContent
extends RefCounted
## Chauffage des maisons — portage de `src/content/heating.ts`.
## Le coffre est compte par LIT : 8 bûches par habitant et par age.

const HOUSE_CHEST_WOOD_BY_AGE: Array = [32, 40, 48]

const WOOD_PER_CARRIER_PER_TICK := 4
const HOUSES_PER_CARRIER := 4
const POPULATION_PER_CARRIER := 6
const HEATING_SATISFACTION_BONUS := 10
