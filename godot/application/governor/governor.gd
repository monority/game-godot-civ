class_name Governor
extends RefCounted
## Gouverneur de base, age 1 : il joue un village avec les memes commandes
## que le joueur (`Commands`), sans aucune regle nouvelle. Un tour = un audit
## de sante (`GameAudit`), puis une pose lue sur les manques de la colonie
## (`ColonyReads`) sur la meilleure case (`SiteFinder`). Deterministe.

const MAX_POPULATION := 16
## Terre a portee visee par personne : en dessous, un nouveau poste sort
## avant l'epuisement (environ 10 ticks de repas).
const FOOD_GROUND_PER_PERSON := 10
const NO_CELL := Vector2i(-1, -1)

var max_population := MAX_POPULATION
var last_action := ""
var last_reason := ""


func _init(population_cap: int = MAX_POPULATION) -> void:
	max_population = maxi(1, population_cap)


## Joue un tour : audite, puis essaie chaque manque dans l'ordre et pose la
## route d'acces si besoin puis le batiment du premier manque qui a une case.
## Rend {ok, action, type, cell, road, reason} ; `action` = "idle" sans manque.
func play_turn(state: GameState) -> Dictionary:
	var problems := GameAudit.check(state)
	if not problems.is_empty():
		return _remember(false, "audit", "", NO_CELL, NO_CELL, problems[0])
	for step in _steps():
		if not bool(step["wanted"].call(state)):
			continue
		for type in step["types"]:
			var site := SiteFinder.find(state, type)
			if site == null:
				continue
			var placed := _place(state, type, site)
			if bool(placed["ok"]):
				return _remember(true, str(step["name"]), type, site.cell, site.road_cell, "")
			return _remember(
				false, str(step["name"]), type, site.cell, site.road_cell, str(placed["reason"])
			)
	return _remember(true, "idle", "", NO_CELL, NO_CELL, "")


## Ordre des manques : nourriture, eau, toit, pierre (carriere), bois (camp).
func _steps() -> Array[Dictionary]:
	return [
		{"name": "food", "types": ["gatheringHut", "huntingCamp"], "wanted": _wants_food},
		{"name": "water", "types": ["well"], "wanted": _wants_water},
		{"name": "housing", "types": ["residence"], "wanted": _wants_housing},
		{"name": "stone", "types": ["quarry"], "wanted": _wants_quarry},
		{"name": "wood", "types": ["lumberCamp"], "wanted": _wants_lumber_camp},
		{"name": "fire", "types": ["campfire"], "wanted": _wants_campfire},
	]


## Population que la colonie doit pouvoir nourrir, loger et abreuver : la
## population du moment plus une place de croissance, bornee au plafond.
func _target_population(state: GameState) -> int:
	return mini(state.population + 1, max_population)


func _wants_food(state: GameState) -> bool:
	if ColonyReads.food_supply_per_tick(state) < _target_population(state):
		return true
	var reserve := state.population * FOOD_GROUND_PER_PERSON
	return ColonyReads.food_ground_left(state) < reserve


func _wants_water(state: GameState) -> bool:
	return ColonyReads.planned_water_per_tick(state) < _target_population(state)


func _wants_housing(state: GameState) -> bool:
	return ColonyReads.planned_beds(state) < _target_population(state)


func _wants_quarry(state: GameState) -> bool:
	return ColonyReads.count_type(state, "quarry") == 0


func _wants_lumber_camp(state: GameState) -> bool:
	return ColonyReads.count_type(state, "lumberCamp") == 0


func _wants_campfire(state: GameState) -> bool:
	return ColonyReads.count_type(state, "campfire") == 0


## Pose la route d'acces puis le batiment sur la case choisie.
func _place(state: GameState, type: String, site: SiteFinder.Site) -> Dictionary:
	if site.road_cell != SiteFinder.NO_CELL:
		var cells: Array[String] = [Cells.cell_key(site.road_cell.x, site.road_cell.y)]
		var road_result := Commands.place_roads(state, cells)
		if not bool(road_result["ok"]):
			return {"ok": false, "reason": str(road_result["reason"])}
	var placed := Commands.place_building(state, type, site.cell.x, site.cell.y)
	if not bool(placed["ok"]):
		return {"ok": false, "reason": str(placed["reason"])}
	return {"ok": true, "reason": ""}


func _remember(
	ok: bool,
	action: String,
	type: String,
	cell: Vector2i,
	road: Vector2i,
	reason: String,
) -> Dictionary:
	last_action = action
	last_reason = reason
	return {
		"ok": ok, "action": action, "type": type, "cell": cell, "road": road, "reason": reason,
	}
