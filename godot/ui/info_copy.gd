class_name InfoCopy
extends RefCounted
## Textes du panneau d'information (age 1) : etat de la colonie
## (satisfaction, pression de l'eau, saison) et ligne de production d'un
## batiment. Aucune regle ici : les bandes viennent des lois (`Satisfaction`,
## `Water`, `Activity`).

const SELECT_HINT := "Clique un bâtiment, un habitant ou un gisement pour voir son état."
const NO_BUILDING := "Aucun élément sélectionné."

const ACTIVITY_LABELS: Dictionary = {
	"operational": "Opérationnel",
	"no_workers": "Aucun travailleur disponible",
	"insufficient_input": "Matière première insuffisante",
	"disconnected": "Connexion logistique manquante",
	"inactive": "Bâtiment au repos",
	"under_construction": "En construction",
	"no_tools": "Outils épuisés",
}

const SATISFACTION_LABELS: Dictionary = {
	"precaire": "précaire",
	"fragile": "fragile",
	"correct": "correct",
	"prospere": "prospère",
}

const WATER_LABELS: Dictionary = {
	"normal": "normale",
	"tension": "tension",
	"crisis": "crise",
	"grave": "grave",
	"critical": "critique",
}


## « Satisfaction : 72/100 (correct) » avec la bande de la jauge.
static func satisfaction_line(state: GameState) -> String:
	var threshold := state.rules.satisfaction.discontent_threshold
	var palier := Satisfaction.satisfaction_palier(state.satisfaction, threshold)
	return "Satisfaction : %d/100 (%s)" % [
		state.satisfaction,
		str(SATISFACTION_LABELS.get(palier, palier)),
	]


## « Eau : pression 0/100 (normale) » avec la bande de la jauge.
static func water_line(state: GameState) -> String:
	var level := Water.pressure_level(state.water_pressure, state.rules)
	return "Eau : pression %d/100 (%s)" % [
		state.water_pressure,
		str(WATER_LABELS.get(level, level)),
	]


## « Saison : Printemps (23 ticks restants) ».
static func season_line(tick: int) -> String:
	var season := Season.current_season(tick)
	var left := Season.ticks_left_in_season(tick)
	var rest := "1 tick restant" if left == 1 else "%d ticks restants" % left
	return "Saison : %s (%s)" % [str(season["label"]), rest]


## « Puits — opérationnel » / « en chantier » / « arrêté ».
static func building_title(building: Building) -> String:
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	var name := str(definition.get("display_name", building.type))
	var status := "opérationnel"
	if building.status != "operational":
		status = "en chantier"
	elif not building.active:
		status = "arrêté"
	return "%s — %s" % [name, status]


## Ligne de production d'un batiment a partir de la raison de la loi `Activity`.
## Un chantier dit sa place dans la file (`ConstructionQueue`) et le temps qui
## reste ; un batiment sans poste de travail (maison, depot, Centre) ne dit
## pas « aucun travailleur » : il n'a simplement pas de poste.
static func activity_line(state: GameState, building: Building, reason: String) -> String:
	if reason == Activity.UNDER_CONSTRUCTION:
		return _site_line(state, building)
	if building.type == "campfire":
		if Campfire.is_lit(state, building):
			return "Feu allumé : rassemble les habitants sans poste (satisfaction +%d)." % Campfire.BONUS_PER_FIRE
		return "Feu éteint : il faut du bois."
	if building.type == "healer" and reason == Activity.OPERATIONAL:
		if Healer.is_ready(state):
			return "Guérisseur : soigne avec %d herbe (+%d satisfaction)." % [
				Healer.HERBS_PER_TREATMENT, Healer.BONUS,
			]
		return "Guérisseur : attend des herbes."
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	var capacity := int(definition.get("job_capacity", 0))
	if capacity <= 0 and reason != Activity.INACTIVE:
		return "Aucun poste de travail."
	return str(ACTIVITY_LABELS.get(reason, reason))


## Ligne d'un chantier : prioritaire, en attente d'un manoeuvre (avec son rang
## dans la file), materiaux en route ou construction avec ses ticks restants.
static func _site_line(state: GameState, building: Building) -> String:
	var prefix := "Prioritaire · " if building.priority else ""
	var rank := ConstructionQueue.rank_of(state, building.id)
	if rank > 0 and rank > Manoeuvres.manoeuvre_count(state):
		var total := ConstructionQueue.size(state)
		return "%sEn attente d'un manœuvre (rang %d sur %d)" % [prefix, rank, total]
	if SiteMaterials.waiting(state, building):
		return prefix + "En attente de matériaux"
	if building.travel_ticks_left > 0:
		return prefix + "Matériaux en route (%s)" % _ticks_rest(building.travel_ticks_left)
	var label := str(ACTIVITY_LABELS.get(Activity.UNDER_CONSTRUCTION, Activity.UNDER_CONSTRUCTION))
	return prefix + "%s (%s)" % [label, _ticks_rest(maxi(0, building.construction_ticks_left))]


static func _ticks_rest(count: int) -> String:
	return "1 tick restant" if count == 1 else "%d ticks restants" % count
