@tool
extends "res://addons/release_audit/core/audit_check.gd"

# This check only reports paths it can resolve from serialized scene structure.
var classes := {}
var scripts := {}
var scenes := {}
var root := ""
var class_pattern := RegEx.create_from_string("^\\s*class_name\\s+(\\w+)")
var extends_pattern := RegEx.create_from_string("^\\s*extends\\s+(?:[\"']([^\"']+)[\"']|(\\w+))")
var lookup_pattern := RegEx.create_from_string("^\\s*@onready\\s+var\\s+\\w+\\s*(?::\\s*(\\w+))?\\s*:?=\\s*\\$(?:\"([^\"]+)\"|([A-Za-z0-9_./]+))")
var attribute_pattern := RegEx.create_from_string("(\\w+)=(?:\"([^\"]*)\"|ExtResource\\(\"([^\"]+)\"\\))")
var script_assignment := RegEx.create_from_string("^script\\s*=\\s*ExtResource\\(\"([^\"]+)\"\\)")


func run(project_root: String, files: Array[String], report) -> void:
	root = project_root
	for path in files:
		if path.get_extension().to_lower() == "gd":
			_index_script(path)
	for path in files:
		if path.get_extension().to_lower() == "tscn":
			var scene: Dictionary = _scene(path, {})
			if scene.is_empty():
				continue
			for node_path in scene.nodes:
				var node: Dictionary = scene.nodes[node_path]
				var script: String = node.get("script", "")
				var visited := {}
				while scripts.has(script) and not visited.has(script):
					visited[script] = true
					for lookup in scripts[script].lookups:
						_check_lookup(path, scene, node_path, script, lookup, report)
					var parent: String = scripts[script].parent
					script = classes.get(parent, parent)


func _index_script(path: String) -> void:
	var info := {"parent": "", "lookups": []}
	var lines := FileAccess.get_file_as_string(root.path_join(path)).split("\n")
	for i in lines.size():
		var line: String = lines[i]
		var named := class_pattern.search(line)
		if named:
			classes[named.get_string(1)] = path
		var base := extends_pattern.search(line)
		if base:
			var target := base.get_string(1)
			if target.is_empty():
				info.parent = base.get_string(2)
			elif target.begins_with("res://"):
				info.parent = target.trim_prefix("res://").simplify_path()
			else:
				info.parent = path.get_base_dir().path_join(target).simplify_path()
		var match_lookup := lookup_pattern.search(line)
		if match_lookup:
			var node_path := match_lookup.get_string(2)
			if node_path.is_empty():
				node_path = match_lookup.get_string(3)
			info.lookups.append({"path": node_path, "type": match_lookup.get_string(1), "line": i + 1})
	scripts[path] = info


func _attributes(line: String) -> Dictionary:
	var result := {}
	for attribute in attribute_pattern.search_all(line):
		result[attribute.get_string(1)] = attribute.get_string(2) if not attribute.get_string(2).is_empty() else attribute.get_string(3)
	return result


func _scene(path: String, visiting: Dictionary) -> Dictionary:
	if scenes.has(path):
		return scenes[path]
	if visiting.has(path) or not FileAccess.file_exists(root.path_join(path)):
		return {}
	visiting[path] = true
	var refs := {}
	var nodes := {}
	var unknown: Array[String] = []
	var current := ""
	var has_node := false
	for line in FileAccess.get_file_as_string(root.path_join(path)).split("\n"):
		if line.begins_with("[ext_resource "):
			var attrs := _attributes(line)
			if attrs.has("id") and attrs.has("path"):
				refs[attrs.id] = str(attrs.path).trim_prefix("res://")
		elif line.begins_with("[node "):
			var attrs := _attributes(line)
			if not attrs.has("name"):
				unknown.append("")
				continue
			var is_root := not has_node
			has_node = true
			var parent: String = attrs.get("parent", ".")
			current = "" if is_root else (str(attrs.name) if parent == "." else parent.path_join(attrs.name))
			if attrs.has("instance"):
				var dependency: String = refs.get(attrs.instance, "")
				if dependency.get_extension().to_lower() != "tscn":
					unknown.append(current)
				else:
					var nested := _scene(dependency, visiting)
					if nested.is_empty():
						unknown.append(current)
					else:
						for unknown_path in nested.unknown:
							unknown.append(current if unknown_path == "" else (unknown_path if current == "" else current.path_join(unknown_path)))
						for nested_path in nested.nodes:
							var combined: String = current if nested_path == "" else (nested_path if current == "" else current.path_join(nested_path))
							nodes[combined] = nested.nodes[nested_path].duplicate()
			if not nodes.has(current):
				nodes[current] = {"type": attrs.get("type", ""), "script": ""}
			elif attrs.has("type"):
				nodes[current].type = attrs.type
		elif line.begins_with("["):
			current = "\u0001"
		elif nodes.has(current):
			var assignment := script_assignment.search(line)
			if assignment:
				nodes[current].script = refs.get(assignment.get_string(1), "")
			elif line.strip_edges() == "script = null":
				nodes[current].script = ""
			elif line.strip_edges().begins_with("script ="):
				# An inline or otherwise unresolved script replaces any inherited one.
				nodes[current].script = "<unknown>"
	visiting.erase(path)
	if not has_node:
		return {}
	var result := {"nodes": nodes, "unknown": unknown}
	scenes[path] = result
	return result


func _check_lookup(scene_path: String, scene: Dictionary, owner: String, script: String, lookup: Dictionary, report) -> void:
	var path: String = lookup.path
	if path.begins_with("/") or path.begins_with("%") or ".." in path.split("/"):
		return
	var target := path if owner.is_empty() else owner.path_join(path)
	target = target.simplify_path().trim_prefix("./")
	var values := {"script": script, "line": lookup.line, "node": path}
	if not scene.nodes.has(target):
		for unknown_path in scene.unknown:
			if unknown_path.is_empty() or target == unknown_path or target.begins_with(unknown_path + "/"):
				return
		report.add_finding(Finding.new(Finding.Severity.ERROR, "missing-scene-node", Localizer.text("missing_scene_node", values), scene_path))
		return
	var expected: String = lookup.type
	var actual: String = scene.nodes[target].type
	if not expected.is_empty() and not actual.is_empty() and ClassDB.class_exists(expected) and ClassDB.class_exists(actual) and not ClassDB.is_parent_class(actual, expected):
		values.expected = expected
		values.actual = actual
		report.add_finding(Finding.new(Finding.Severity.ERROR, "scene-node-type", Localizer.text("scene_node_type", values), scene_path))
