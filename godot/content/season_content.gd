class_name SeasonContent
extends RefCounted
## Les saisons — portage de `src/content/seasons.ts`.
## Quatre saisons de 30 ticks, une seule maigre (l'hiver).
##
## Champs d'une saison : id, label, ticks, lean,
## heating_wood_per_bed_per_tick (0 hors hiver).

const SEASON_LENGTH_TICKS := 30

const SEASONS: Array = [
	{
		id = "spring", label = "Printemps", ticks = SEASON_LENGTH_TICKS,
		lean = false, heating_wood_per_bed_per_tick = 0,
	},
	{
		id = "summer", label = "Été", ticks = SEASON_LENGTH_TICKS,
		lean = false, heating_wood_per_bed_per_tick = 0,
	},
	{
		id = "autumn", label = "Automne", ticks = SEASON_LENGTH_TICKS,
		lean = false, heating_wood_per_bed_per_tick = 0,
	},
	{
		id = "winter", label = "Hiver", ticks = SEASON_LENGTH_TICKS,
		lean = true, heating_wood_per_bed_per_tick = 0.25,
	},
]

## Part des fermes au repos en saison maigre, et part du grenier a partir de
## laquelle toute cette part est accordee.
const LEAN_SEASON_IDLE_FARM_SHARE := 0.5
const LEAN_SEASON_AFFORDABLE_STOCK_SHARE := 0.6
