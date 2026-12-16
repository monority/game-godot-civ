class_name ResourceBar
extends PanelContainer
## Barre des ressources de l'age 1 : habitants, nourriture, eau, bois, pierre,
## herbes rares.
## Chaque compteur a sa pastille de couleur (celle du repere sur la carte),
## son libelle et sa valeur en gros chiffres. L'argent, les planches et les
## outils restent caches : ils valent toujours zero a l'age 1.

const ITEMS: Array = [
	{"key": "population", "label": "Habitants", "color": Color(0.86, 0.78, 0.60)},
	{"key": "food", "label": "Nourriture", "color": Color(0.761, 0.231, 0.29)},
	{"key": "water", "label": "Eau", "color": Color(0.31, 0.62, 0.82)},
	{"key": "wood", "label": "Bois", "color": Color(0.36, 0.56, 0.32)},
	{"key": "stone", "label": "Pierre", "color": Color(0.62, 0.65, 0.68)},
	{"key": "herbs", "label": "Herbes", "color": Color(0.55, 0.82, 0.48)},
]

## Valeurs courantes par cle (`population`, `food`, `water`, `wood`, `stone`,
## `herbs`).
var values: Dictionary = {}
## Libelles de valeur par cle, exposes pour les tests.
var value_labels: Dictionary = {}


func setup() -> void:
	if not value_labels.is_empty():
		return
	var row := HBoxContainer.new()
	row.name = "Counters"
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	for item in ITEMS:
		row.add_child(_build_counter(item))


func set_values(
	food: int, water: int, wood: int, stone: int, population: int, herbs: int
) -> void:
	_set_value("population", population)
	_set_value("food", food)
	_set_value("water", water)
	_set_value("wood", wood)
	_set_value("stone", stone)
	_set_value("herbs", herbs)


func _set_value(key: String, value: int) -> void:
	values[key] = value
	var label: Label = value_labels[key]
	label.text = str(value)


func _build_counter(item: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = str(item["key"])
	box.add_theme_constant_override("separation", 0)
	var caption := Label.new()
	caption.text = str(item["label"])
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", Color(0.72, 0.76, 0.78))
	box.add_child(caption)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	box.add_child(line)
	var swatch := ColorRect.new()
	swatch.name = "Swatch"
	swatch.custom_minimum_size = Vector2(12, 12)
	swatch.color = item["color"]
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(swatch)
	var value := Label.new()
	value.name = "Value"
	value.text = "0"
	value.add_theme_font_size_override("font_size", 22)
	line.add_child(value)
	values[item["key"]] = 0
	value_labels[item["key"]] = value
	return box
