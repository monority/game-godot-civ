class_name InfoPanel
extends PanelContainer
## Panneau d'information en haut a droite : satisfaction, pression de l'eau,
## saison, puis l'element selectionne (batiment, gisement, foret, habitant) et
## son etat. Les textes viennent d'`InfoCopy` et `SelectionCopy`.

const COLONY_KEYS: Array = ["satisfaction", "water", "season"]
const LINE_SIZE := 15
const MUTED := Color(0.72, 0.76, 0.78)
const OK := Color(0.62, 0.82, 0.58)
const WARN := Color(0.93, 0.76, 0.45)

## Libelles des trois lignes colonies, par cle (`satisfaction`, `water`,
## `season`), exposes pour les tests.
var colony_lines: Dictionary = {}
var building_title: Label
var building_line: Label


func setup() -> void:
	if not colony_lines.is_empty():
		return
	custom_minimum_size = Vector2(300, 0)
	var column := VBoxContainer.new()
	column.name = "Info"
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	for key in COLONY_KEYS:
		var label := Label.new()
		label.name = "Colony_%s" % str(key)
		label.add_theme_font_size_override("font_size", LINE_SIZE)
		column.add_child(label)
		colony_lines[str(key)] = label
	column.add_child(HSeparator.new())
	building_title = Label.new()
	building_title.name = "BuildingTitle"
	building_title.text = InfoCopy.NO_BUILDING
	building_title.add_theme_font_size_override("font_size", LINE_SIZE)
	column.add_child(building_title)
	building_line = Label.new()
	building_line.name = "BuildingLine"
	building_line.text = InfoCopy.SELECT_HINT
	building_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_line.add_theme_font_size_override("font_size", LINE_SIZE)
	building_line.add_theme_color_override("font_color", MUTED)
	column.add_child(building_line)


## Met a jour les trois lignes de la colonie.
func set_colony(state: GameState) -> void:
	(colony_lines["satisfaction"] as Label).text = InfoCopy.satisfaction_line(state)
	(colony_lines["water"] as Label).text = InfoCopy.water_line(state)
	(colony_lines["season"] as Label).text = InfoCopy.season_line(state.tick)


## Met a jour la partie selection ; un identifiant vide ou inconnu revient a
## l'invite de selection.
func set_building(state: GameState, building_id: String) -> void:
	var target := {"type": "building", "id": building_id} if building_id != "" else {}
	set_target(state, target)


## Met a jour la partie selection pour toute cible de la carte.
func set_target(state: GameState, target: Dictionary) -> void:
	var title := SelectionCopy.title(state, target)
	if title == "":
		building_title.text = InfoCopy.NO_BUILDING
		building_line.text = InfoCopy.SELECT_HINT
		building_line.add_theme_color_override("font_color", MUTED)
		return
	building_title.text = title
	building_line.text = SelectionCopy.line(state, target)
	building_line.add_theme_color_override("font_color", _target_color(state, target))


func _target_color(state: GameState, target: Dictionary) -> Color:
	if str(target.get("type", "")) != "building":
		return MUTED
	var building: Building = state.buildings.get(str(target.get("id", "")))
	if building == null:
		return MUTED
	return _line_color(state, building, Activity.building_activity(state, building))


func _line_color(state: GameState, building: Building, reason: String) -> Color:
	if building.type == "campfire":
		return OK if Campfire.is_lit(state, building) else WARN
	if building.type == "healer" and reason == Activity.OPERATIONAL:
		return OK if Healer.is_ready(state) else WARN
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	var capacity := int(definition.get("job_capacity", 0))
	if reason == Activity.OPERATIONAL:
		return OK if capacity > 0 else MUTED
	return WARN
