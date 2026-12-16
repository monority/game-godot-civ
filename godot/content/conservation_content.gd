class_name ConservationContent
extends RefCounted
## Conservation de la nourriture — portage de `src/content/conservation.ts`.
## Part du stock perdue par tick, plus la surcharge de la saison maigre.

const FOOD_SPOILAGE_RATE_PER_TICK := 0.002
const LEAN_SEASON_SPOILAGE_SURCHARGE := 0.002
