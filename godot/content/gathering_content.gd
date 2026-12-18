class_name GatheringContent
extends RefCounted
## Cueillette et gibier — portage de `src/content/gathering.ts`.
## Un terrain porte une nature : "forage" (absent = cueillette) ou "game".

const FOOD_GROUND_AMOUNT_PER_CELL := 1000
const D2_FOOD_GROUNDS := 5
const GAME_GROUND_AMOUNT_PER_CELL := 800
## Part du troupeau a laisser pour qu'il se reproduise.
const GAME_REPRODUCTION_MIN_SHARE := 0.25
const FOOD_PER_HUNTING_CAMP_PER_TICK := 12
## Gibier mobile : rayon autour de l'aire, periode et chance d'un pas.
const GAME_HERD_RANGE := 2
const GAME_HERD_MOVE_EVERY := 10
const GAME_HERD_MOVE_CHANCE := 0.5
const FOOD_GROUND_REGROWTH_TICKS := 2
const FOOD_GROUND_WINTER_REGROWTH_TICKS := 4
