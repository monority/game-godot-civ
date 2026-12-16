extends "res://tests/test_case.gd"
## Gardes de structure du projet Godot : fichiers <= 300 lignes, fonctions
## <= 60 lignes, rendu Compatibility, fenetre 1280x800, dossier principal.

const MAX_FILE_LINES := 300
const MAX_FUNCTION_LINES := 60
const LAYERS: Array[String] = ["content", "domain", "application", "render", "ui"]
## Sens unique : ui -> render -> application -> domain -> content.
const ALLOWED: Dictionary = {
	"content": ["content"],
	"domain": ["content", "domain"],
	"application": ["content", "domain", "application"],
	"render": ["content", "domain", "render"],
	"ui": ["content", "domain", "application", "render", "ui"],
}


func test_layers_exist() -> void:
	for layer in LAYERS:
		check(DirAccess.dir_exists_absolute("res://" + layer), "dossier absent : %s" % layer)


func test_project_settings() -> void:
	var config := ConfigFile.new()
	equal(config.load("res://project.godot"), OK, "project.godot illisible")
	equal(
		config.get_value("rendering", "renderer/rendering_method"),
		"gl_compatibility",
		"rendu attendu : gl_compatibility",
	)
	equal(config.get_value("display", "window/size/viewport_width"), 1280, "largeur fenetre")
	equal(config.get_value("display", "window/size/viewport_height"), 800, "hauteur fenetre")
	var scene: String = config.get_value("application", "run/main_scene")
	check(ResourceLoader.exists(scene), "scene principale absente : %s" % scene)


func test_files_and_functions_are_small() -> void:
	for path in _gd_files("res://"):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		if lines.size() > 0 and lines[lines.size() - 1] == "":
			lines.resize(lines.size() - 1)
		check(lines.size() <= MAX_FILE_LINES, "%s : %d lignes" % [path, lines.size()])
		_check_functions(path, lines)


func _check_functions(path: String, lines: PackedStringArray) -> void:
	var start := -1
	for index in lines.size() + 1:
		var text := lines[index] if index < lines.size() else ""
		var is_func := text.begins_with("func ") or text.begins_with("static func ")
		var leaves := start >= 0 and index > start and text != "" and not text.begins_with("\t") and not text.begins_with(" ")
		if leaves:
			_report_function(path, lines, start, index)
			start = -1
		if is_func and start < 0:
			start = index
	if start >= 0:
		_report_function(path, lines, start, lines.size())


func _report_function(path: String, lines: PackedStringArray, start: int, end: int) -> void:
	var length := end - start
	var name := lines[start].trim_prefix("static ").trim_prefix("func ").split("(")[0]
	check(length <= MAX_FUNCTION_LINES, "%s:%s : %d lignes" % [path, name, length])


func test_layers_do_not_import_upward() -> void:
	for layer in LAYERS:
		for path in _gd_files("res://" + layer):
			var regex := RegEx.create_from_string("res://(content|domain|application|render|ui|tests)/")
			var text := FileAccess.get_file_as_string(path)
			for found in regex.search_all(text):
				var target: String = found.get_string(1)
				var allowed: Array = ALLOWED[layer]
				check(allowed.has(target), "%s cite %s (couche %s)" % [path, target, layer])


func _gd_files(root: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return found
	for name in dir.get_files():
		if name.ends_with(".gd"):
			found.append(root.path_join(name) if root != "res://" else "res://" + name)
	for name in dir.get_directories():
		if name == ".godot" or name.begins_with("."):
			continue
		found.append_array(_gd_files(root.path_join(name) if root != "res://" else "res://" + name))
	return found
