@tool
extends "res://addons/release_audit/checks/scene_node_check.gd"

var header_pattern := RegEx.create_from_string('^\\[gd_resource\\s+.*script_class="([^"]+)"')
var export_pattern := RegEx.create_from_string('^@export(?:_[A-Za-z0-9_]+(?:\\([^)]*\\))?)?\\s+var\\s+(\\w+)')
var assignment_pattern := RegEx.create_from_string('^([A-Za-z_][A-Za-z0-9_/]*)\\s*=')
var dynamic_pattern := RegEx.create_from_string('^func\\s+_(?:get_property_list|set)\\s*\\(')


func run(project_root: String, files: Array[String], report) -> void:
	root = project_root
	for path in files:
		if path.get_extension().to_lower() == "gd":
			_index_script(path)
	for path in files:
		if path.get_extension().to_lower() == "tres":
			_check_resource(path, report)


func _check_resource(path: String, report) -> void:
	var lines := FileAccess.get_file_as_string(root.path_join(path)).split("\n")
	if lines.is_empty():
		return
	var header := header_pattern.search(lines[0])
	if header == null:
		return
	var known := _known_properties(header.get_string(1))
	if known.is_empty():
		return
	var in_resource := false
	for i in lines.size():
		var line: String = lines[i]
		if line.begins_with("["):
			in_resource = line.strip_edges() == "[resource]"
		elif in_resource:
			var assignment := assignment_pattern.search(line)
			if assignment:
				var property := assignment.get_string(1)
				if not known.has(property) and not property.begins_with("metadata/"):
					report.add_finding(Finding.new(Finding.Severity.WARNING, "stale-resource-property", Localizer.text("stale_resource_property", {"class_name": header.get_string(1), "property": property}), path, i + 1))


func _known_properties(class_name_key: String) -> Dictionary:
	var path: String = classes.get(class_name_key, "")
	var properties := {"script": true}
	var visited := {}
	while not path.is_empty() and scripts.has(path) and not visited.has(path):
		visited[path] = true
		for source_line in FileAccess.get_file_as_string(root.path_join(path)).split("\n"):
			var line: String = source_line.strip_edges()
			if dynamic_pattern.search(line):
				return {}
			if line.begins_with("@export") and not line.begins_with("@export_group") and not line.begins_with("@export_subgroup") and not line.begins_with("@export_category"):
				var declaration := export_pattern.search(line)
				if declaration == null:
					return {}
				properties[declaration.get_string(1)] = true
		var parent: String = scripts[path].parent
		if classes.has(parent):
			path = classes[parent]
		elif scripts.has(parent):
			path = parent
		elif ClassDB.class_exists(parent) and ClassDB.is_parent_class(parent, "Resource"):
			for property in ClassDB.class_get_property_list(parent):
				properties[property.name] = true
			return properties
		else:
			return {}
	return {}
