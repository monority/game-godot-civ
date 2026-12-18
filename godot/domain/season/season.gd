class_name Season
extends RefCounted
## Lectures du calendrier — portage de `src/domain/season/season.ts`.
## La saison est derivee du tick seulement : rien n'est stocke, aucune
## sauvegarde ne la porte. Le jeu ne produit que des ticks positifs ou nuls.

## Index brut dans la table (avant repli sur la longueur du cycle).
static func _season_index(tick: int) -> int:
	return floori(float(tick) / float(SeasonContent.SEASON_LENGTH_TICKS))


## Longueur d'une annee : 30 ticks par saison fois le nombre de saisons.
static func _calendar_size() -> int:
	return SeasonContent.SEASON_LENGTH_TICKS * SeasonContent.SEASONS.size()


## Repli quand la table est vide ou l'index hors bornes : un printemps sans
## feu, une table abimee n'invente pas un cout.
static func _fallback_season() -> Dictionary:
	return {
		"id": "spring",
		"label": "Printemps",
		"ticks": SeasonContent.SEASON_LENGTH_TICKS,
		"lean": false,
		"heating_wood_per_bed_per_tick": 0,
	}


## Definition de la saison du tick : id, label, ticks, lean,
## heating_wood_per_bed_per_tick. L'annee commence au tick 0.
static func current_season(tick: int) -> Dictionary:
	var seasons := SeasonContent.SEASONS
	var index := _season_index(tick)
	if seasons.is_empty() or index < 0:
		return _fallback_season()
	return seasons[index % seasons.size()]


## Vrai en saison maigre (l'hiver) : la recolte ne va que jusqu'a ce que le
## grenier paie.
static func is_lean_season(tick: int) -> bool:
	return current_season(tick)["lean"]


## Ticks restants dans la saison, la saison courante comprise (1..30).
static func ticks_left_in_season(tick: int) -> int:
	return SeasonContent.SEASON_LENGTH_TICKS - (tick % SeasonContent.SEASON_LENGTH_TICKS)


## Ticks avant le debut de la saison maigre : 0 pendant qu'elle court, N quand
## elle est a N ticks. Parcourt le calendrier : une deuxieme saison maigre ou
## un hiver plus long ne demande aucun changement ici.
static func ticks_until_lean_season(tick: int) -> int:
	var year := _calendar_size()
	for ahead in range(year):
		if is_lean_season(tick + ahead):
			return ahead
	return year
