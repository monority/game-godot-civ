extends "res://tests/test_case.gd"
## Barre d'outils (outils de l'age 1, selection, stocks, statut) et textes
## joueur des refus et des poses.


func test_toolbar_lists_age_one_tools_and_selection() -> void:
	same_check(
		Toolbar.building_tools(),
		[
			"residence", "gatheringHut", "huntingCamp", "waterSource", "lumberCamp", "quarry",
			"depot", "campfire", "healer",
		],
		"neuf batiments de l'age 1 : source d'eau a la place du puits",
	)
	var toolbar := Toolbar.new()
	toolbar.setup()
	equal(toolbar.buttons.size(), 10, "neuf batiments et la route")
	for type in Toolbar.building_tools():
		var button := toolbar.tool_button(type)
		check(button != null, "bouton present : %s" % type)
		if button != null:
			var name: String = BuildingCatalog.definition(type)["display_name"]
			check(button.text.contains(name), "libelle du bouton : %s" % type)
	var changes: Array[String] = []
	toolbar.tool_changed.connect(func(tool: String) -> void: changes.append(tool))
	var residence := toolbar.tool_button("residence")
	check(residence != null, "bouton maison")
	if residence != null:
		residence.pressed.emit()
	equal(toolbar.active_tool, "residence", "maison choisie par le bouton")
	equal(changes, ["residence"] as Array[String], "signal emis une fois")
	if residence != null:
		check(residence.button_pressed, "bouton maison allume")
	var road := toolbar.tool_button(Toolbar.ROAD)
	check(road != null, "bouton route")
	if road != null:
		road.pressed.emit()
	equal(toolbar.active_tool, Toolbar.ROAD, "route choisie")
	equal(toolbar.tool_button("residence").button_pressed, false, "maison eteinte")
	if road != null:
		road.pressed.emit()
	equal(toolbar.active_tool, Toolbar.NONE, "second clic annule")
	toolbar.select_tool("inconnu")
	equal(toolbar.active_tool, Toolbar.NONE, "outil inconnu refuse")
	toolbar.select_tool("well")
	toolbar.clear_selection()
	equal(toolbar.active_tool, Toolbar.NONE, "annuler vide la selection")
	check(toolbar.cancel_button != null, "bouton annuler")
	if toolbar.cancel_button != null:
		toolbar.select_tool("quarry")
		toolbar.cancel_button.pressed.emit()
		equal(toolbar.active_tool, Toolbar.NONE, "bouton annuler vide la selection")
	toolbar.set_status("Pose reussie.")
	equal(toolbar.status_label.text, "Pose reussie.", "ligne de statut")
	toolbar.free()


func test_action_copy_speaks_french() -> void:
	for reason in Placement.PLACEMENT_REFUSALS + Placement.ROAD_REFUSALS:
		var line := ActionCopy.refusal_line(reason)
		check(line != reason, "refus traduit : %s" % reason)
		check(not line.is_empty(), "refus non vide : %s" % reason)
	equal(ActionCopy.placed_line("residence"), "Pose reussie : Maison.", "pose maison")
	equal(ActionCopy.road_placed_line(1), "Route posee : 1 case.", "une case")
	equal(ActionCopy.road_placed_line(3), "Route posee : 3 cases.", "trois cases")
	equal(ActionCopy.price_label("residence"), "3 bois", "prix maison")
	equal(ActionCopy.price_label("huntingCamp"), "2 bois, 1 pierre", "prix camp de chasseurs")
	equal(ActionCopy.price_label("lumberCamp"), "2 pierre", "prix camp de bucherons")
	check(ActionCopy.price_label("well") == "5 bois", "puits TS sans pierre a l'age 1")
	check(ActionCopy.tool_line(Toolbar.NONE) == ActionCopy.NO_TOOL_HINT, "aide sans outil")
	equal(ActionCopy.tool_line(Toolbar.ROAD), ActionCopy.ROAD_HINT, "aide route")
	equal(ActionCopy.price_label("waterSource"), "2 bois", "prix de la source d'eau")
	check(
		ActionCopy.tool_line("waterSource").contains("Source d'eau"),
		"aide source d'eau avec son nom et son prix",
	)
	equal(ActionCopy.price_label("healer"), "5 bois, 1 pierre", "prix du guerisseur")
	check(ActionCopy.NO_TOOL_HINT.contains("1-9"), "aide des neuf outils")


func test_resource_bar_shows_age_one_resources() -> void:
	var bar := ResourceBar.new()
	bar.setup()
	for key in ["population", "food", "water", "wood", "stone", "herbs"]:
		check(bar.value_labels.has(key), "compteur present : %s" % key)
	equal(bar.value_labels.size(), 6, "six compteurs")
	bar.set_values(7, 3, 30, 2, 5, 4)
	equal(bar.value_labels["food"].text, "7", "nourriture")
	equal(bar.value_labels["water"].text, "3", "eau")
	equal(bar.value_labels["wood"].text, "30", "bois")
	equal(bar.value_labels["stone"].text, "2", "pierre")
	equal(bar.value_labels["population"].text, "5", "habitants")
	equal(bar.value_labels["herbs"].text, "4", "herbes")
	bar.free()
	var toolbar := Toolbar.new()
	toolbar.setup()
	check(toolbar.resource_bar != null, "barre de ressources dans la barre d'outils")
	if toolbar.resource_bar == null:
		toolbar.free()
		return
	var state := GameState.new()
	state.population = 5
	state.resources.food = 12
	state.resources.water = 4
	state.resources.wood = 27
	state.resources.stone = 1
	state.herbs = 3
	toolbar.set_resources(state)
	var labels: Dictionary = toolbar.resource_bar.value_labels
	equal(labels["population"].text, "5", "habitants depuis l'etat")
	equal(labels["food"].text, "12", "nourriture depuis l'etat")
	equal(labels["water"].text, "4", "eau depuis l'etat")
	equal(labels["wood"].text, "27", "bois depuis l'etat")
	equal(labels["stone"].text, "1", "pierre depuis l'etat")
	equal(labels["herbs"].text, "3", "herbes depuis l'etat")
	toolbar.free()


func test_time_bar_shows_tick_season_and_speed() -> void:
	var bar := TimeBar.new()
	bar.setup()
	bar.set_tick(0)
	equal(bar.label.text, "Tick 0 · Printemps", "tick zero au printemps")
	bar.set_tick(95)
	equal(bar.label.text, "Tick 95 · Hiver", "tick 95 en hiver")
	var speeds: Array[int] = []
	bar.speed_changed.connect(func(value: int) -> void: speeds.append(value))
	for value in [0, 1, 2, 4]:
		check(bar.button_for(value) != null, "bouton vitesse present : %d" % value)
		if bar.button_for(value) != null:
			check(bar.button_for(value).text.contains(str(TimeBar.LABELS[value])), "libelle vitesse %d" % value)
	bar.button_for(2).pressed.emit()
	equal(speeds, [2] as Array[int], "vitesse 2x emise")
	equal(bar.speed, 2, "vitesse courante 2x")
	bar.button_for(0).pressed.emit()
	equal(speeds, [2, 0] as Array[int], "pause emise")
	check(not bar.button_for(2).button_pressed, "ancien bouton eteint")
	bar.set_speed(4)
	equal(bar.speed, 4, "vitesse reglee")
	check(bar.button_for(4).button_pressed, "bouton 4x allume")
	bar.free()
	var toolbar := Toolbar.new()
	toolbar.setup()
	check(toolbar.time_bar != null, "barre de temps dans la barre d'outils")
	if toolbar.time_bar != null:
		toolbar.set_time(12)
		equal(toolbar.time_bar.label.text, "Tick 12 · Printemps", "heure mise a jour par la barre d'outils")
	toolbar.free()
