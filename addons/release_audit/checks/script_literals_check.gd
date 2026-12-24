@tool
extends "res://addons/release_audit/core/audit_check.gd"

const INPUT_METHODS := [
	"is_action_pressed", "is_action_just_pressed", "is_action_just_released",
	"get_action_strength", "get_action_raw_strength", "action_press", "action_release",
]
const INPUT_MULTI_METHODS := {"get_axis": 2, "get_vector": 4}


func run(project_root: String, files: Array[String], report) -> void:
	var config := ConfigFile.new()
	var has_config := config.load(project_root.path_join("project.godot")) == OK
	var actions := config.get_section_keys("input") if has_config and config.has_section("input") else PackedStringArray()
	for path in files:
		if path.get_extension().to_lower() != "gd":
			continue
		var file := FileAccess.open(project_root.path_join(path), FileAccess.READ)
		if file == null:
			continue
		var tokens := _tokens(file.get_as_text())
		for i in tokens.size():
			if i + 3 < tokens.size() and tokens[i].value in ["load", "preload"] and (i == 0 or tokens[i - 1].value != ".") and tokens[i + 1].value == "(" and tokens[i + 2].kind == "string" and tokens[i + 3].value == ")":
				var resource: String = tokens[i + 2].value
				if resource.begins_with("res://") and not FileAccess.file_exists(project_root.path_join(resource.trim_prefix("res://"))):
					report.add_finding(Finding.new(Finding.Severity.ERROR, "broken-script-resource", Localizer.text("broken_script_resource", {"path": resource}), path, tokens[i].line))
			if has_config and i + 4 < tokens.size() and tokens[i].value == "Input" and (i == 0 or tokens[i - 1].value != ".") and tokens[i + 1].value == "." and tokens[i + 3].value == "(":
				var method: String = tokens[i + 2].value
				var count: int = 1 if method in INPUT_METHODS else INPUT_MULTI_METHODS.get(method, 0)
				var cursor := i + 4
				for argument in count:
					if cursor < tokens.size() and tokens[cursor].value == "&":
						cursor += 1
					if cursor + 1 >= tokens.size() or tokens[cursor].kind != "string" or tokens[cursor + 1].value not in [",", ")"]:
						break
					var action: String = tokens[cursor].value
					if not action.begins_with("ui_") and not actions.has(action):
						report.add_finding(Finding.new(Finding.Severity.WARNING, "missing-input-action", Localizer.text("missing_input_action", {"action": action}), path, tokens[cursor].line))
					if tokens[cursor + 1].value == ")":
						break
					cursor += 2


# Tokenize enough GDScript to ignore comments and strings that are not arguments.
# Escaped or multiline string contents are left opaque rather than guessed.
func _tokens(source: String) -> Array:
	var tokens := []
	var i := 0
	var line := 1
	while i < source.length():
		var c := source[i]
		if c == "\n":
			line += 1
			i += 1
		elif c == "#":
			while i < source.length() and source[i] != "\n":
				i += 1
		elif c == "\"" or c == "'":
			var start_line := line
			var triple := source.substr(i, 3) == c.repeat(3)
			var delimiter := c.repeat(3) if triple else c
			i += delimiter.length()
			var value := ""
			var opaque := triple
			while i < source.length() and source.substr(i, delimiter.length()) != delimiter:
				if source[i] == "\\" and i + 1 < source.length():
					opaque = true
					i += 2
					continue
				if source[i] == "\n":
					line += 1
				value += source[i]
				i += 1
			i += delimiter.length()
			tokens.append({"kind": "opaque" if opaque else "string", "value": value, "line": start_line})
		elif c.is_valid_identifier() or c.is_valid_int():
			var start := i
			while i < source.length() and (source[i].is_valid_identifier() or source[i].is_valid_int()):
				i += 1
			tokens.append({"kind": "identifier", "value": source.substr(start, i - start), "line": line})
		elif c in [" ", "\t", "\r"]:
			i += 1
		else:
			tokens.append({"kind": "symbol", "value": c, "line": line})
			i += 1
	return tokens
