class_name InventoryPanel
extends PanelContainer
## Panneau Inventaire de l'age 1 : stock global, resume et activites des
## habitants, contenu des batiments. Aucune regle ici : les lignes viennent
## de `ColonyInventory` et `InventoryCopy`.

const LINE_SIZE := 13
const TITLE_SIZE := 16
const HEADER_SIZE := 14
const TEXT := Color(0.86, 0.88, 0.89)
const MUTED := Color(0.72, 0.76, 0.78)
const HEADER := Color(0.86, 0.78, 0.60)

var stock_label: Label
var summary_label: Label
var villager_section: VBoxContainer
var building_section: VBoxContainer
## Textes affiches dans les deux sections, exposes pour les tests.
var villager_lines: Array[String] = []
var building_lines: Array[String] = []


## Construit le panneau : titre, stock, section habitants, section batiments.
func setup() -> void:
	if stock_label != null:
		return
	custom_minimum_size = Vector2(380, 450)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.name = "Content"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	scroll.add_child(column)
	column.add_child(_make_title("Inventaire", TITLE_SIZE, TEXT))
	stock_label = _make_line(TEXT)
	column.add_child(stock_label)
	column.add_child(HSeparator.new())
	column.add_child(_make_title(InventoryCopy.HEADER_VILLAGERS, HEADER_SIZE, HEADER))
	summary_label = _make_line(MUTED)
	column.add_child(summary_label)
	villager_section = _section("Villagers", column)
	column.add_child(HSeparator.new())
	column.add_child(_make_title(InventoryCopy.HEADER_BUILDINGS, HEADER_SIZE, HEADER))
	building_section = _section("Buildings", column)


## Remplit le panneau depuis l'etat : stock, resume, habitants, batiments.
func set_state(state: GameState) -> void:
	stock_label.text = InventoryCopy.stock_line(state)
	summary_label.text = InventoryCopy.summary_line(state)
	villager_lines = _villager_texts(state)
	building_lines = _building_texts(state)
	_fill(villager_section, villager_lines)
	_fill(building_section, building_lines)


func _villager_texts(state: GameState) -> Array[String]:
	var lines: Array[String] = []
	for row in ColonyInventory.villagers(state):
		lines.append(InventoryCopy.villager_line(row))
	if lines.is_empty():
		lines.append(InventoryCopy.EMPTY_VILLAGERS)
	return lines


func _building_texts(state: GameState) -> Array[String]:
	var lines: Array[String] = []
	for row in ColonyInventory.buildings(state):
		lines.append(InventoryCopy.building_line(state, row))
	if lines.is_empty():
		lines.append(InventoryCopy.EMPTY_BUILDINGS)
	return lines


func _section(section_name: String, column: VBoxContainer) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = section_name
	section.add_theme_constant_override("separation", 2)
	column.add_child(section)
	return section


func _make_title(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_line(color: Color = TEXT) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", LINE_SIZE)
	label.add_theme_color_override("font_color", color)
	return label


func _fill(container: VBoxContainer, lines: Array[String]) -> void:
	for child in container.get_children():
		child.free()
	for line in lines:
		var label := _make_line()
		label.text = line
		container.add_child(label)
