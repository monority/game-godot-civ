class_name Governor
extends RefCounted
## Gouverneur de base, age 1 : il joue un village avec les memes commandes
## que le joueur (`Commands`), sans aucune regle nouvelle. Un tour = un audit
## de sante (`GameAudit`), puis une pose lue sur les manques de la colonie
## (`ColonyReads`) sur la meilleure case (`SiteFinder`). Deterministe.

## Plafond de l'age 1 : la porte de l'age 1 est 10 habitants, donc un puits.
const MAX_POPULATION := 10
const NO_CELL := Vector2i(-1, -1)

var max_population := MAX_POPULATION
var last_action := ""
var last_reason := ""


func _init(population_cap: int = MAX_POPULATION) -> void:
	max_population = maxi(1, population_cap)


## Joue un tour : audite, demande le meilleur choix a `GovernorScore`, puis
## pose le chemin de routes d'acces et le batiment. Rend {ok, action, type,
## cell, roads, reason} ; `action` = "idle" sans manque.
func play_turn(state: GameState) -> Dictionary:
	var problems := GameAudit.check(state)
	if not problems.is_empty():
		return _remember(false, "audit", "", NO_CELL, [], problems[0])
	var choice := GovernorScore.choose(state, max_population)
	if choice == null:
		return _remember(true, "idle", "", NO_CELL, [], "")
	if choice.abandon_id != "":
		state.buildings.erase(choice.abandon_id)
		return _remember(true, choice.action, choice.type, choice.cell, [], "")
	var site := choice.site
	var placed := _place(state, choice.type, site)
	if bool(placed["ok"]):
		return _remember(true, choice.action, choice.type, site.cell, site.road_cells, "")
	return _remember(
		false, choice.action, choice.type, site.cell, site.road_cells, str(placed["reason"])
	)


## Pose le chemin de routes d'acces puis le batiment sur la case choisie.
func _place(state: GameState, type: String, site: SiteFinder.Site) -> Dictionary:
	if not site.road_cells.is_empty():
		var cells: Array[String] = []
		for cell in site.road_cells:
			cells.append(Cells.cell_key(cell.x, cell.y))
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
	roads: Array,
	reason: String,
) -> Dictionary:
	last_action = action
	last_reason = reason
	return {
		"ok": ok, "action": action, "type": type, "cell": cell, "roads": roads, "reason": reason,
	}
