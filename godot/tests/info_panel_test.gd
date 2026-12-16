extends "res://tests/test_case.gd"
## Panneau d'information : textes de la colonie (satisfaction, eau, saison),
## ligne de production d'un batiment, selection sur une case et signature du
## decor.


func test_info_copy_colony_lines() -> void:
	var state := GameOpening.build(OpeningContent.DEFAULT_CENTER_CELL.x, OpeningContent.DEFAULT_CENTER_CELL.y)
	state.satisfaction = 72
	equal(InfoCopy.satisfaction_line(state), "Satisfaction : 72/100 (correct)", "satisfaction correcte")
	state.satisfaction = 40
	equal(InfoCopy.satisfaction_line(state), "Satisfaction : 40/100 (précaire)", "satisfaction precaire")
	state.satisfaction = 90
	equal(InfoCopy.satisfaction_line(state), "Satisfaction : 90/100 (prospère)", "satisfaction prospere")
	state.water_pressure = 0
	equal(InfoCopy.water_line(state), "Eau : pression 0/100 (normale)", "eau normale")
	state.water_pressure = 60
	equal(InfoCopy.water_line(state), "Eau : pression 60/100 (crise)", "eau en crise")
	state.water_pressure = 75
	equal(InfoCopy.water_line(state), "Eau : pression 75/100 (grave)", "eau grave")
	state.water_pressure = 100
	equal(InfoCopy.water_line(state), "Eau : pression 100/100 (critique)", "eau critique")
	equal(InfoCopy.season_line(0), "Saison : Printemps (30 ticks restants)", "printemps au tick 0")
	equal(InfoCopy.season_line(29), "Saison : Printemps (1 tick restant)", "dernier tick du printemps")
	equal(InfoCopy.season_line(30), "Saison : Été (30 ticks restants)", "ete au tick 30")
	equal(InfoCopy.season_line(60), "Saison : Automne (30 ticks restants)", "automne au tick 60")
	equal(InfoCopy.season_line(95), "Saison : Hiver (25 ticks restants)", "hiver au tick 95")


func test_info_copy_site_lines() -> void:
	var state := GameState.new()
	var well := Building.create_building("w", "well", 0, 0)
	state.buildings["w"] = well
	well.construction_ticks_left = 3
	well.status = "underConstruction"
	equal(InfoCopy.building_title(well), "Puits — en chantier", "titre puits en chantier")
	equal(
		InfoCopy.activity_line(state, well, Activity.UNDER_CONSTRUCTION),
		"En attente d'un manœuvre (rang 1 sur 1)",
		"sans main libre : en attente",
	)
	state.population = 2
	equal(
		InfoCopy.activity_line(state, well, Activity.UNDER_CONSTRUCTION),
		"En construction (3 ticks restants)",
		"chantier avec ticks restants",
	)
	well.travel_ticks_left = 2
	equal(
		InfoCopy.activity_line(state, well, Activity.UNDER_CONSTRUCTION),
		"Matériaux en route (2 ticks restants)",
		"materiaux en route",
	)
	well.travel_ticks_left = 0
	well.priority = true
	equal(
		InfoCopy.activity_line(state, well, Activity.UNDER_CONSTRUCTION),
		"Prioritaire · En construction (3 ticks restants)",
		"chantier prioritaire",
	)
	well.priority = false
	state.population = 1
	var extra := Building.create_building("w2", "well", 1, 0)
	state.buildings["w2"] = extra
	equal(
		InfoCopy.activity_line(state, extra, Activity.UNDER_CONSTRUCTION),
		"En attente d'un manœuvre (rang 2 sur 2)",
		"second chantier en attente",
	)
	state.buildings.erase("w2")
	well.priority = false
	well.status = "operational"
	well.travel_ticks_left = 0
	state.population = 2


func test_info_copy_operational_lines() -> void:
	var state := GameState.new()
	var well := Building.create_building("w", "well", 0, 0)
	state.buildings["w"] = well
	well.status = "operational"
	equal(InfoCopy.building_title(well), "Puits — opérationnel", "titre puits operationnel")
	well.active = false
	equal(InfoCopy.building_title(well), "Puits — arrêté", "titre puits arrete")
	equal(
		InfoCopy.activity_line(state, well, Activity.INACTIVE),
		"Bâtiment au repos",
		"batiment au repos",
	)
	well.status = "operational"
	equal(
		InfoCopy.activity_line(state, well, Activity.NO_WORKERS),
		"Aucun travailleur disponible",
		"sans ouvrier",
	)
	equal(
		InfoCopy.activity_line(state, well, Activity.INSUFFICIENT_INPUT),
		"Matière première insuffisante",
		"matiere insuffisante",
	)
	equal(
		InfoCopy.activity_line(state, well, Activity.DISCONNECTED),
		"Connexion logistique manquante",
		"hors reseau",
	)
	equal(
		InfoCopy.activity_line(state, well, Activity.NO_TOOLS),
		"Outils épuisés",
		"outils epuises",
	)
	equal(
		InfoCopy.activity_line(state, well, Activity.OPERATIONAL),
		"Opérationnel",
		"operationnel",
	)
	var house := Building.create_building("h", "residence", 0, 0)
	state.buildings["h"] = house
	equal(
		InfoCopy.activity_line(state, house, Activity.NO_WORKERS),
		"Aucun poste de travail.",
		"maison sans poste de travail",
	)


func test_info_panel_shows_colony_and_selected_building() -> void:
	var state := GameOpening.build(OpeningContent.DEFAULT_CENTER_CELL.x, OpeningContent.DEFAULT_CENTER_CELL.y)
	var center := OpeningContent.DEFAULT_CENTER_CELL
	state.satisfaction = 72
	state.water_pressure = 0
	state.tick = 5
	var panel := InfoPanel.new()
	panel.setup()
	panel.set_colony(state)
	equal(
		(panel.colony_lines["satisfaction"] as Label).text,
		"Satisfaction : 72/100 (correct)",
		"ligne satisfaction du panneau",
	)
	equal(
		(panel.colony_lines["water"] as Label).text,
		"Eau : pression 0/100 (normale)",
		"ligne eau du panneau",
	)
	equal(
		(panel.colony_lines["season"] as Label).text,
		"Saison : Printemps (25 ticks restants)",
		"ligne saison du panneau",
	)
	panel.set_building(state, "")
	equal(panel.building_title.text, InfoCopy.NO_BUILDING, "sans selection : titre")
	equal(panel.building_line.text, InfoCopy.SELECT_HINT, "sans selection : invite")
	var well := Building.create_building("w1", "well", center.x - 1, center.y)
	well.status = "operational"
	state.buildings["w1"] = well
	state.population = 0
	panel.set_building(state, "w1")
	equal(panel.building_title.text, "Puits — opérationnel", "titre du puits selectionne")
	equal(
		panel.building_line.text,
		"Aucun travailleur disponible",
		"raison affichee : aucune main libre",
	)
	state.population = 1
	panel.set_building(state, "w1")
	equal(panel.building_line.text, "Opérationnel", "raison affichee : operationnel")
	panel.set_building(state, "inconnu")
	equal(panel.building_title.text, InfoCopy.NO_BUILDING, "identifiant inconnu : invite")
	panel.free()


func test_inspector_finds_building_and_signature_tracks_changes() -> void:
	var state := GameOpening.build(12, 12)
	var center := OpeningContent.DEFAULT_CENTER_CELL
	equal(Inspector.building_at(state, center), Building.COLONY_CENTER_ID, "Centre trouve sur sa case")
	equal(Inspector.building_at(state, Vector2i(0, 0)), "", "case libre : aucun batiment")
	equal(Inspector.cell_of(state, Building.COLONY_CENTER_ID), center, "case du Centre")
	equal(Inspector.cell_of(state, "inconnu"), Inspector.NO_CELL, "batiment inconnu : aucune case")
	equal(Inspector.cell_of(state, ""), Inspector.NO_CELL, "identifiant vide : aucune case")
	var before := WorldSignature.of(state)
	var well := Building.create_building("w1", "well", 11, 12)
	state.buildings["w1"] = well
	equal(Inspector.cell_of(state, "w1"), Vector2i(11, 12), "case d'un batiment pose")
	var site := WorldSignature.of(state)
	check(site != before, "la signature change quand un batiment est pose")
	well.status = "operational"
	check(WorldSignature.of(state) != site, "la signature change quand le statut change")
	var build_site := Building.create_building("w2", "well", 10, 12)
	build_site.status = "underConstruction"
	build_site.construction_ticks_left = 3
	state.buildings["w2"] = build_site
	var running := WorldSignature.of(state)
	build_site.construction_ticks_left = 2
	check(WorldSignature.of(state) != running, "la signature change quand le chantier avance")
	var waiting := WorldSignature.of(state)
	build_site.priority = true
	check(WorldSignature.of(state) != waiting, "la signature change quand la priorite change")
