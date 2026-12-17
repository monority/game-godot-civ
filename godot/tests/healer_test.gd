extends "res://tests/test_case.gd"
## Guerisseur, age 1 (mecanique Godot) : cout et chantier, dotation, soin
## avec une herbe rare, bonus de satisfaction, textes et couleurs.

func _healer_state(herbs: int = 0) -> GameState:
	var state := GameState.new()
	state.world = World.create({"seed": "healer", "width": 8, "height": 8, "blocked_cells": []})
	state.population = 5
	state.resources.food = 10
	state.resources.water = 10
	state.resources.wood = 20
	state.resources.stone = 10
	state.herbs = herbs
	var center := Building.create_building(Building.COLONY_CENTER_ID, "colonyCenter", 4, 4)
	center.status = "operational"
	state.buildings[center.id] = center
	return state


func _healer(state: GameState, id: String, x: int, y: int, staffed: bool = true) -> Building:
	var healer := Building.create_building(id, "healer", x, y)
	healer.status = "operational"
	healer.staffed = staffed
	state.buildings[id] = healer
	return healer


func test_healer_placement_costs_wood_and_stone_and_builds() -> void:
	var center := OpeningContent.DEFAULT_CENTER_CELL
	var state := GameOpening.build(center.x, center.y)
	state.resources.stone = 4
	var cell := CellPicker.NO_CELL
	for radius in range(1, 4):
		for candidate in Cells.diamond_cells(center.x, center.y, radius):
			if bool(Placement.validate_placement(state, "healer", candidate.x, candidate.y)["ok"]):
				if cell == CellPicker.NO_CELL:
					cell = candidate
	check(cell != CellPicker.NO_CELL, "case libre pour un guerisseur")
	if cell == CellPicker.NO_CELL:
		return
	var placed := Commands.place_building(state, "healer", cell.x, cell.y)
	check(bool(placed["ok"]), "guerisseur pose : %s" % str(placed.get("reason", "")))
	equal(state.resources.wood, 30, "bois pas encore debite a la pose")
	equal(state.resources.stone, 4, "pierre pas encore debitee a la pose")
	var healer: Building = state.buildings.get("building-1")
	check(healer != null and healer.type == "healer", "batiment guerisseur cree")
	if healer == null:
		return
	check(healer.status == "underConstruction", "le guerisseur commence en chantier")
	equal(healer.construction_ticks_left, 4, "trois ticks de chantier plus le portage")
	Simulation.step_ticks(state, 12)
	equal(state.resources.wood, 25, "prix en bois debite a la prise")
	equal(state.resources.stone, 3, "prix en pierre debite a la prise")
	equal(healer.status, "operational", "guerisseur operationnel apres ses ticks")
	check(healer.staffed, "guerisseur dote")


func test_healer_treats_one_herb_and_raises_satisfaction() -> void:
	var state := _healer_state(2)
	var healer := _healer(state, "healer-1", 1, 1)
	equal(Healer.treat(state), 1, "un soin avec une herbe")
	equal(state.herbs, 1, "une herbe consommee")
	equal(state.healer_treated, 1, "soin marque pour le tick")
	equal(Healer.satisfaction_bonus(state), 6, "bonus du guerisseur")
	var inputs := Needs.Inputs.new()
	inputs.population = 5
	inputs.fed = 5
	inputs.served = 5
	equal(Needs.satisfaction_target(inputs), 57, "cible sans soin")
	inputs.healer_bonus = 6
	equal(Needs.satisfaction_target(inputs), 63, "cible avec un soin")
	state.herbs = 0
	equal(Healer.treat(state), 0, "aucune herbe, aucun soin")
	equal(state.healer_treated, 0, "soin efface")
	equal(Healer.satisfaction_bonus(state), 0, "aucun bonus sans soin")
	state.herbs = 3
	healer.staffed = false
	equal(Healer.treat(state), 0, "guerisseur sans main : aucun soin")
	equal(state.herbs, 3, "herbe intacte sans main")
	var crowded := _healer_state(1)
	_healer(crowded, "healer-2", 2, 1)
	_healer(crowded, "healer-1", 1, 1)
	equal(Healer.treat(crowded), 1, "un seul soin par tick")
	equal(crowded.herbs, 0, "une seule herbe prise")
	var ticked := _healer_state(1)
	_healer(ticked, "healer-1", 1, 1)
	Simulation.step_simulation(ticked)
	equal(ticked.herbs, 0, "le tick a consomme l'herbe")
	equal(ticked.healer_treated, 1, "le tick a soigne")
	equal(Satisfaction.satisfaction_percent(ticked, 5, 5), 63, "cible du tick avec le soin")


func test_healer_copy_lines_and_colors() -> void:
	equal(ActionCopy.price_label("healer"), "5 bois, 1 pierre", "prix du guerisseur")
	equal(
		ActionCopy.placed_line("healer"),
		"Pose reussie : Cabane de guérisseur.",
		"pose du guerisseur",
	)
	var state := _healer_state(1)
	var healer := _healer(state, "healer-1", 1, 1)
	equal(
		InfoCopy.building_title(healer),
		"Cabane de guérisseur — opérationnel",
		"titre du guerisseur",
	)
	equal(
		InfoCopy.activity_line(state, healer, Activity.OPERATIONAL),
		"Guérisseur : soigne avec 1 herbe (+6 satisfaction).",
		"ligne de soin avec une herbe",
	)
	var panel := InfoPanel.new()
	panel.setup()
	equal(
		panel._line_color(state, healer, Activity.OPERATIONAL),
		InfoPanel.OK,
		"couleur verte quand il soigne",
	)
	state.herbs = 0
	state.healer_treated = 1
	equal(
		InfoCopy.activity_line(state, healer, Activity.OPERATIONAL),
		"Guérisseur : soigne avec 1 herbe (+6 satisfaction).",
		"ligne de soin juste apres le tick",
	)
	state.healer_treated = 0
	equal(
		InfoCopy.activity_line(state, healer, Activity.OPERATIONAL),
		"Guérisseur : attend des herbes.",
		"ligne sans herbe",
	)
	equal(
		panel._line_color(state, healer, Activity.OPERATIONAL),
		InfoPanel.WARN,
		"couleur orange sans herbe",
	)
	equal(
		InfoCopy.activity_line(state, healer, Activity.NO_WORKERS),
		"Aucun travailleur disponible",
		"guerisseur sans main",
	)
	panel.free()
