@tool
extends "res://addons/release_audit/checks/scene_node_check.gd"

var header_pattern := RegEx.create_from_string('^\\[gd_resource\\s+.*script_class="([^"]+)"')
var assignment_pattern := RegEx.create_from_string('^(\\w+)\\s*=\\s*ExtResource\\("([^"]+)"\\)')


func run(project_root: String, files: Array[String], report) -> void:
	root = project_root
	var config := ConfigFile.new()
	if config.load(root.path_join("release_audit.cfg")) != OK or not config.has_section("scene_types"):
		return
	for path in files:
		if path.get_extension().to_lower() == "gd":
			_index_script(path)
	for key in config.get_section_keys("scene_types"):
		var value = config.get_value("scene_types", key)
		if key.count(".") != 1 or key.get_slice(".", 0).is_empty() or key.get_slice(".", 1).is_empty() or not value is String or (not classes.has(value) and not ClassDB.class_exists(value)):
			report.add_finding(Finding.new(Finding.Severity.ERROR, "invalid-scene-type-rule", Localizer.text("invalid_scene_type_rule", {"rule": key}), "release_audit.cfg"))
	for path in files:
		if path.get_extension().to_lower() == "tres":
			_check_resource_types(path, config, report)


func _check_resource_types(path: String, config: ConfigFile, report) -> void:
	var lines := FileAccess.get_file_as_string(root.path_join(path)).split("\n")
	if lines.is_empty():
		return
	var header := header_pattern.search(lines[0])
	if header == null:
		return
	var resource_class := header.get_string(1)
	var refs := {}
	var in_resource := false
	for i in lines.size():
		var line: String = lines[i]
		if line.begins_with("[ext_resource "):
			var attrs := _attributes(line)
			if attrs.has("id") and attrs.has("path"):
				refs[attrs.id] = str(attrs.path).trim_prefix("res://")
		elif line.begins_with("["):
			in_resource = line.strip_edges() == "[resource]"
		elif in_resource:
			var assignment := assignment_pattern.search(line)
			if assignment == null:
				continue
			var property := assignment.get_string(1)
			var rule := _rule_for(config, resource_class, property)
			var scene_path: String = refs.get(assignment.get_string(2), "")
			if rule.is_empty() or scene_path.get_extension().to_lower() != "tscn":
				continue
			var scene := _scene(scene_path, {})
			if scene.is_empty() or not scene.nodes.has(""):
				continue
			if _matches_type(scene.nodes[""], rule) == 0:
				report.add_finding(Finding.new(Finding.Severity.ERROR, "scene-root-type", Localizer.text("scene_root_type", {"class_name": resource_class, "property": property, "scene": scene_path, "expected": rule}), path, i + 1))


func _rule_for(config: ConfigFile, class_name_key: String, property: String) -> String:
	var current := class_name_key
	var visited := {}
	while not current.is_empty() and not visited.has(current):
		visited[current] = true
		var key := current + "." + property
		if config.has_section_key("scene_types", key):
			var value = config.get_value("scene_types", key)
			return value if value is String else ""
		var script: String = classes.get(current, "")
		if not scripts.has(script):
			break
		current = scripts[script].parent
	return ""


# 1 = match, 0 = mismatch, -1 = insufficient information.
func _matches_type(node: Dictionary, expected: String) -> int:
	var script: String = node.script
	var expected_script: String = classes.get(expected, "")
	if expected_script.is_empty() and not ClassDB.class_exists(expected):
		return -1
	var visited := {}
	while not script.is_empty():
		if script == expected_script and not expected_script.is_empty():
			return 1
		if not scripts.has(script) or visited.has(script):
			return -1
		visited[script] = true
		var parent: String = scripts[script].parent
		if classes.has(parent):
			script = classes[parent]
		elif scripts.has(parent):
			script = parent
		elif ClassDB.class_exists(parent):
			return 1 if ClassDB.class_exists(expected) and ClassDB.is_parent_class(parent, expected) else 0
		else:
			return -1
	var type: String = node.type
	if not ClassDB.class_exists(type):
		return -1
	return 1 if ClassDB.class_exists(expected) and ClassDB.is_parent_class(type, expected) else 0
