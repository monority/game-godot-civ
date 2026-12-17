extends Node3D
## Scene principale : ouverture reelle de l'age 1, camera libre autour de la
## carte, survol de la case visee et pose des batiments et des routes par le
## joueur. Les regles vivent dans `Placement` et `Commands`.

var camera: Camera3D
var world_view: WorldView
var preview: PreviewView
var selection: SelectionView
var worker_view: WorkerView
var toolbar: Toolbar

var state: GameState
var rig: CameraRig
var _rotating := false
var _panning := false
var _road := RoadDrawing.new()
var _governor := GovernorRunner.new()
var _last_mouse := Vector2.ZERO
var _has_mouse := false
var clock := RunClock.new()
var _world_signature_cache := ""
var _selection := SelectionController.new()


func _ready() -> void:
	camera = $Camera3D
	world_view = $WorldView
	preview = $PreviewView
	selection = $SelectionView
	worker_view = $WorkerView
	toolbar = $Toolbar
	var cell := OpeningContent.DEFAULT_CENTER_CELL
	state = GameOpening.build(cell.x, cell.y)
	worker_view.bind(state)
	if state.world != null:
		rig = CameraRig.for_world(state.world)
		rig.apply(camera)
	world_view.refresh(state)
	toolbar.setup()
	toolbar.tool_changed.connect(_on_tool_changed)
	toolbar.time_bar.speed_changed.connect(_on_speed_changed)
	toolbar.time_bar.set_speed(clock.speed)
	toolbar.set_status(ActionCopy.tool_line(""))
	_refresh_info()
	_world_signature_cache = WorldSignature.of(state)


func _process(delta: float) -> void:
	if rig == null:
		return
	var right := _axis(KEY_D, KEY_RIGHT) - _axis(KEY_A, KEY_LEFT)
	var forward := _axis(KEY_W, KEY_UP) - _axis(KEY_S, KEY_DOWN)
	if right != 0.0 or forward != 0.0:
		rig.move_ground(right, forward, delta)
		rig.apply(camera)
		if _has_mouse:
			_refresh_preview_at(_last_mouse)
	if _selection.refresh(state, selection, worker_view):
		_refresh_info()
	_advance_time(delta)


func _unhandled_input(event: InputEvent) -> void:
	if state == null or state.world == null or rig == null:
		return
	if event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event)


func _handle_key(event: InputEventKey) -> void:
	var key := event.physical_keycode
	if key == KEY_ESCAPE:
		toolbar.clear_selection()
		_select_building("")
	elif key == KEY_SPACE:
		_toggle_pause()
	elif key == KEY_R:
		toolbar.select_tool(Toolbar.ROAD)
	elif key == KEY_P:
		_toggle_priority()
	elif key == KEY_G:
		_toggle_governor()
	elif key == KEY_C:
		rig.reset()
		rig.apply(camera)
		if _has_mouse:
			_refresh_preview_at(_last_mouse)
	elif key >= KEY_1 and key <= KEY_9:
		var tools := Toolbar.building_tools()
		var index := key - KEY_1
		if index < tools.size():
			toolbar.select_tool(tools[index])


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		rig.zoom(1)
		rig.apply(camera)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		rig.zoom(-1)
		rig.apply(camera)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_rotating = event.pressed
		return
	elif event.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = event.pressed
		return
	elif event.button_index == MOUSE_BUTTON_LEFT:
		_handle_left(event)
		return
	else:
		return
	if _has_mouse:
		_refresh_preview_at(_last_mouse)


func _handle_left(event: InputEventMouseButton) -> void:
	if not event.pressed:
		_finish_road()
		return
	var cell := _cell_at(event.position)
	if cell == CellPicker.NO_CELL:
		return
	var tool := toolbar.active_tool
	if tool == Toolbar.NONE:
		_selection.choose_at(state, event.position, cell, camera, get_viewport().get_visible_rect().size, selection, worker_view)
		_refresh_info()
		return
	if tool == Toolbar.ROAD:
		_start_road(cell)
	else:
		_place_building(tool, cell)


func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	_has_mouse = true
	if _rotating:
		rig.orbit(event.relative.x, event.relative.y)
		rig.apply(camera)
	elif _panning:
		rig.pan_drag(event.relative.x, event.relative.y)
		rig.apply(camera)
	if _road.dragging:
		_add_road_cell(event.position)
	_refresh_preview_at(event.position)


func _start_road(cell: Vector2i) -> void:
	var result := _road.begin(state, cell)
	if not bool(result["ok"]):
		toolbar.set_status(ActionCopy.refusal_line(str(result["reason"])))
		return
	preview.show_cell(cell, true)


func _add_road_cell(screen_pos: Vector2) -> void:
	var cell := _cell_at(screen_pos)
	if cell != CellPicker.NO_CELL:
		_road.add(cell)


func _finish_road() -> void:
	if not _road.dragging:
		return
	var count := _road.path.size()
	var result := _road.finish()
	if not bool(result["ok"]):
		toolbar.set_status(ActionCopy.refusal_line(str(result["reason"])))
		return
	toolbar.set_status(ActionCopy.road_placed_line(count))
	_after_change()


func _place_building(type: String, cell: Vector2i) -> void:
	var result := Commands.place_building(state, type, cell.x, cell.y)
	if not bool(result["ok"]):
		toolbar.set_status(ActionCopy.refusal_line(str(result["reason"])))
		return
	toolbar.clear_selection()
	toolbar.set_status(ActionCopy.placed_line(type))
	_after_change()


func _after_change() -> void:
	world_view.refresh(state)
	_world_signature_cache = WorldSignature.of(state)
	_refresh_info()
	if _has_mouse:
		_refresh_preview_at(_last_mouse)


## Horloge : fait avancer la simulation selon la vitesse choisie, puis met a
## jour la barre des ressources ; le decor n'est reconstruit que s'il change.
func _advance_time(delta: float) -> void:
	worker_view.time_scale = float(maxi(0, clock.speed))
	if not clock.advance(state, delta):
		return
	_refresh_info()
	if _governor.enabled:
		var gov_line := _governor.step(state)
		if gov_line != "":
			toolbar.set_status(gov_line)
			_after_change()
	var signature := WorldSignature.of(state)
	if signature != _world_signature_cache:
		_world_signature_cache = signature
		world_view.refresh(state)


func _on_speed_changed(speed: int) -> void:
	clock.set_speed(speed)


func _toggle_pause() -> void:
	toolbar.time_bar.set_speed(clock.toggle_pause())


## Met a jour la barre des ressources, l'heure et le panneau d'information.
func _refresh_info() -> void:
	toolbar.set_resources(state)
	toolbar.set_time(state.tick)
	toolbar.info_panel.set_colony(state)
	toolbar.info_panel.set_target(state, _selection.target)


## Selectionne un batiment (identifiant vide : aucun), marque sa case dans le
## decor et rafraichit le panneau.
func _select_building(building_id: String) -> void:
	var target := {"type": "building", "id": building_id} if building_id != "" else {}
	_selection.choose(state, target, selection, worker_view)
	_refresh_info()


func _on_tool_changed(tool: String) -> void:
	_road.cancel()
	_select_building("")
	toolbar.set_status(ActionCopy.tool_line(tool))
	if _has_mouse:
		_refresh_preview_at(_last_mouse)
	else:
		preview.clear()


func _refresh_preview_at(screen_pos: Vector2) -> void:
	_last_mouse = screen_pos
	var cell := _cell_at(screen_pos)
	var tool := toolbar.active_tool
	if cell == CellPicker.NO_CELL or tool == Toolbar.NONE:
		preview.clear()
		return
	var result := _hover_validation(tool, cell)
	preview.show_cell(cell, bool(result["ok"]))
	if _road.dragging:
		return
	if bool(result["ok"]):
		toolbar.set_status(ActionCopy.tool_line(tool))
	else:
		toolbar.set_status(ActionCopy.refusal_line(str(result["reason"])))


func _hover_validation(tool: String, cell: Vector2i) -> Dictionary:
	if tool == Toolbar.ROAD:
		return _road.validate(cell)
	return Placement.validate_placement(state, tool, cell.x, cell.y)


## Bascule la priorite du chantier selectionne (touche P) et met a jour la
## file, le decor et le panneau.
func _toggle_priority() -> void:
	var building_id := _selection.selected_building
	if building_id == "":
		return
	var result := Commands.toggle_priority(state, building_id)
	if not bool(result["ok"]):
		toolbar.set_status(ActionCopy.refusal_line(str(result["reason"])))
		return
	toolbar.set_status(ActionCopy.priority_line(building_id, state))
	_after_change()


## Bascule le gouverneur (touche G) : il pose pour la colonie a chaque tick.
func _toggle_governor() -> void:
	toolbar.set_status(_governor.toggle(state))
	_after_change()


func _cell_at(screen_pos: Vector2) -> Vector2i:
	var view := get_viewport().get_visible_rect().size
	return CellPicker.pick_cell(camera, screen_pos, view, state.world)


static func _axis(physical_key: Key, arrow_key: Key) -> float:
	if Input.is_physical_key_pressed(physical_key) or Input.is_key_pressed(arrow_key):
		return 1.0
	return 0.0
