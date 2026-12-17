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
	var indent := 0
	for index in lines.size() + 1:
		var text := lines[index] if index < lines.size() else ""
		var stripped := text.lstrip(" \t")
		var line_indent := text.length() - stripped.length()
		var is_func := stripped.begins_with("func ") or stripped.begins_with("static func ")
		var leaves := (
			start >= 0 and index > start and stripped != "" and line_indent <= indent
		)
		if leaves:
			_report_function(path, lines, start, index)
			start = -1
		if is_func and start < 0:
			start = index
			indent = line_indent
	if start >= 0:
		_report_function(path, lines, start, lines.size())


func _report_function(path: String, lines: PackedStringArray, start: int, end: int) -> void:
	var length := end - start
	var name := lines[start].strip_edges().trim_prefix("static ").trim_prefix("func ").split("(")[0]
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


func test_layers_do_not_use_upward_classes() -> void:
	var owners := _class_layers()
	var patterns := {}
	for name in owners:
		patterns[name] = RegEx.create_from_string("\\b%s\\b" % name)
	for layer in LAYERS:
		for path in _gd_files("res://" + layer):
			var code := _code_without_strings(FileAccess.get_file_as_string(path))
			for name in owners:
				if (ALLOWED[layer] as Array).has(owners[name]):
					continue
				var found: RegExMatch = (patterns[name] as RegEx).search(code)
				check(
					found == null,
					"%s cite %s (couche %s)" % [path, name, owners[name]],
				)


## Nom de classe global -> couche qui le declare.
func _class_layers() -> Dictionary:
	var owners := {}
	var regex := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for layer in LAYERS:
		for path in _gd_files("res://" + layer):
			var text := FileAccess.get_file_as_string(path)
			for found in regex.search_all(text):
				owners[found.get_string(1)] = layer
	return owners


## Code sans commentaires ni chaines : un libelle ne cite aucune classe.
func _code_without_strings(text: String) -> String:
	var kept_text := ""
	for line in text.split("\n"):
		var kept := ""
		var quote := ""
		var escaped := false
		for index in line.length():
			var ch := line[index]
			if quote != "":
				if escaped:
					escaped = false
				elif ch == "\\":
					escaped = true
				elif ch == quote:
					quote = ""
				continue
			if ch == "#":
				break
			if ch == "\"" or ch == "'":
				quote = ch
				continue
			kept += ch
		kept_text += kept + "\n"
	return kept_text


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
