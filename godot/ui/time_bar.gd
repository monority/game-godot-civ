class_name TimeBar
extends PanelContainer
## Controle du temps : libelle « Tick N · Saison » et boutons Pause, 1x, 2x,
## 4x. La barre ne fait pas avancer la simulation : elle emet la vitesse
## choisie (`speed_changed`), la scene principale possede l'horloge.

signal speed_changed(speed: int)

const SPEEDS: Array = [0, 1, 2, 4]
const LABELS: Dictionary = {0: "Pause", 1: "1×", 2: "2×", 4: "4×"}

var speed := 1
var buttons: Dictionary = {}
var label: Label


func setup() -> void:
	if not buttons.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	label = Label.new()
	label.name = "Time"
	label.text = "Tick 0 · Printemps"
	label.add_theme_font_size_override("font_size", 15)
	row.add_child(label)
	for value in SPEEDS:
		var button := Button.new()
		button.name = "Speed%d" % int(value)
		button.text = str(LABELS[value])
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.button_pressed = int(value) == speed
		button.pressed.connect(_on_pressed.bind(int(value)))
		row.add_child(button)
		buttons[int(value)] = button


## Met le libelle a jour : numero de tick et saison courante.
func set_tick(tick: int) -> void:
	var season := Season.current_season(tick)
	label.text = "Tick %d · %s" % [tick, str(season["label"])]


## Allume le bouton de la vitesse donnee (0 = pause).
func set_speed(value: int) -> void:
	if not SPEEDS.has(value):
		value = 1
	speed = value
	for key in buttons:
		var button: Button = buttons[key]
		button.set_pressed_no_signal(int(key) == speed)


func button_for(value: int) -> Button:
	return buttons.get(value) as Button


func _on_pressed(value: int) -> void:
	set_speed(value)
	speed_changed.emit(speed)
