class_name Toolbar
extends CanvasLayer
## Barre d'outils du joueur : stocks en haut a gauche, ligne de statut et
## boutons en bas (sept batiments de l'age 1 dans l'ordre du catalogue,
## touches 1 a 7 ; Route, touche R ; Annuler, touche Echap).

signal tool_changed(tool: String)

const NONE := ""
const ROAD := "road"

var active_tool := NONE
var buttons: Dictionary = {}
var cancel_button: Button
var resource_bar: ResourceBar
var time_bar: TimeBar
var info_panel: InfoPanel
var status_label: Label
var _layout: MarginContainer


## Les batiments de l'age 1 posables, dans l'ordre du catalogue (le Centre
## est pose par l'ouverture et ne se pose qu'une fois).
static func building_tools() -> Array[String]:
	var tools: Array[String] = []
	for type in BuildingContent.DEFINITIONS:
		var definition: Dictionary = BuildingContent.DEFINITIONS[type]
		var age_one := int(definition["required_age"]) <= ProgressionContent.STARTING_AGE
		var open := str(definition["requires_tech"]) == ""
		if age_one and open and type != "colonyCenter":
			tools.append(type)
	return tools


func _ready() -> void:
	setup()


func setup() -> void:
	if _layout != null:
		return
	_layout = MarginContainer.new()
	_layout.name = "Layout"
	_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		_layout.add_theme_constant_override(side, 12)
	add_child(_layout)
	_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(column)
	_build_resources(column)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	_build_bar(column)


func select_tool(tool: String) -> void:
	var valid := tool == NONE or tool == ROAD or building_tools().has(tool)
	active_tool = tool if valid else NONE
	for key in buttons:
		var button: Button = buttons[key]
		button.set_pressed_no_signal(key == active_tool)
	tool_changed.emit(active_tool)


func clear_selection() -> void:
	select_tool(NONE)


func set_status(text: String) -> void:
	status_label.text = text


func set_time(tick: int) -> void:
	time_bar.set_tick(tick)


func set_resources(state: GameState) -> void:
	resource_bar.set_values(
		state.resources.food,
		state.resources.water,
		state.resources.wood,
		state.resources.stone,
		state.population,
	)


func tool_button(tool: String) -> Button:
	return buttons.get(tool) as Button


func _build_resources(column: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	resource_bar = ResourceBar.new()
	resource_bar.name = "Resources"
	resource_bar.setup()
	row.add_child(resource_bar)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	time_bar = TimeBar.new()
	time_bar.name = "TimeBar"
	time_bar.setup()
	row.add_child(time_bar)
	var info_row := HBoxContainer.new()
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(info_row)
	var info_spacer := Control.new()
	info_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(info_spacer)
	info_panel = InfoPanel.new()
	info_panel.name = "InfoPanel"
	info_panel.setup()
	info_row.add_child(info_panel)


func _build_bar(column: VBoxContainer) -> void:
	var panel := PanelContainer.new()
	column.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	status_label = Label.new()
	status_label.name = "Status"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status_label)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(bar)
	var tools := building_tools()
	for index in tools.size():
		var type := tools[index]
		var definition: Dictionary = BuildingContent.DEFINITIONS[type]
		var button := _make_button("%d %s" % [index + 1, definition["display_name"]])
		button.pressed.connect(_on_tool_pressed.bind(type))
		bar.add_child(button)
		buttons[type] = button
	var road_button := _make_button("R Route")
	road_button.pressed.connect(_on_tool_pressed.bind(ROAD))
	bar.add_child(road_button)
	buttons[ROAD] = road_button
	cancel_button = _make_button("Échap Annuler")
	cancel_button.pressed.connect(clear_selection)
	bar.add_child(cancel_button)


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	return button


func _on_tool_pressed(tool: String) -> void:
	select_tool(NONE if active_tool == tool else tool)
