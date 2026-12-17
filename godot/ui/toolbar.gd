class_name Toolbar
extends CanvasLayer
## Barre d'outils du joueur : stocks en haut a gauche, ligne de statut et
## boutons en bas (sept batiments de l'age 1 dans l'ordre du catalogue,
## touches 1 a 7 ; Route, touche R ; Annuler, touche Echap ; Inventaire,
## touche I). Le panneau Inventaire s'ouvre sous le panneau d'information.

signal tool_changed(tool: String)

const NONE := ""
const ROAD := "road"

var active_tool := NONE
var buttons: Dictionary = {}
var cancel_button: Button
var resource_bar: ResourceBar
var time_bar: TimeBar
var info_panel: InfoPanel
var inventory_panel: InventoryPanel
var inventory_button: Button
var inventory_open := false
var status_label: Label
var _layout: MarginContainer
var _state: GameState


## Les batiments de l'age 1 posables, dans l'ordre du catalogue (le Centre
## est pose par l'ouverture et ne se pose qu'une fois).
static func building_tools() -> Array[String]:
	return BuildingCatalog.age_one_tools()


func _ready() -> void:
	set_process_unhandled_key_input(true)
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
	_state = state
	resource_bar.set_values(
		state.resources.food,
		state.resources.water,
		state.resources.wood,
		state.resources.stone,
		state.population,
		state.herbs,
	)
	if inventory_open:
		inventory_panel.set_state(state)


## Ouvre ou ferme le panneau Inventaire ; a l'ouverture, il lit le dernier
## etat recu par `set_resources`.
func toggle_inventory() -> void:
	inventory_open = not inventory_open
	inventory_panel.visible = inventory_open
	inventory_button.set_pressed_no_signal(inventory_open)
	if inventory_open and _state != null:
		inventory_panel.set_state(_state)


## Touche I (sans modificateur, hors repetition) : bascule l'inventaire.
static func is_inventory_key(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	return key.pressed and not key.echo and key.physical_keycode == KEY_I


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_inventory_key(event):
		return
	toggle_inventory()
	if get_viewport() != null:
		get_viewport().set_input_as_handled()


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
	row.add_child(_spacer())
	_build_time_controls(row)
	var info_row := HBoxContainer.new()
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(info_row)
	info_row.add_child(_spacer())
	info_panel = InfoPanel.new()
	info_panel.name = "InfoPanel"
	info_panel.setup()
	info_row.add_child(info_panel)
	_build_inventory(column)


func _build_time_controls(row: HBoxContainer) -> void:
	time_bar = TimeBar.new()
	time_bar.name = "TimeBar"
	time_bar.setup()
	row.add_child(time_bar)
	inventory_button = Button.new()
	inventory_button.name = "InventoryButton"
	inventory_button.text = "Inventaire (I)"
	inventory_button.focus_mode = Control.FOCUS_NONE
	inventory_button.toggle_mode = true
	inventory_button.add_theme_font_size_override("font_size", 13)
	inventory_button.pressed.connect(toggle_inventory)
	row.add_child(inventory_button)


func _build_inventory(column: VBoxContainer) -> void:
	var inventory_row := HBoxContainer.new()
	inventory_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(inventory_row)
	inventory_row.add_child(_spacer())
	inventory_panel = InventoryPanel.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.setup()
	inventory_panel.visible = false
	inventory_row.add_child(inventory_panel)


static func _spacer() -> Control:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spacer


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
		var definition: Dictionary = BuildingCatalog.definition(type)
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
	# Neuf outils plus Route et Annuler doivent tenir sur 1280 px sans
	# pousser le panneau d'information hors de l'ecran.
	button.add_theme_font_size_override("font_size", 13)
	return button


func _on_tool_pressed(tool: String) -> void:
	select_tool(NONE if active_tool == tool else tool)
