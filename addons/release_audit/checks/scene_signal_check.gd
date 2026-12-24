@tool
extends "res://addons/release_audit/checks/scene_node_check.gd"

var member_pattern := RegEx.create_from_string("^(?:static\\s+)?(func|signal)\\s+(\\w+)")
var script_members := {}


func run(project_root: String, files: Array[String], report) -> void:
	root = project_root
	for path in files:
		if path.get_extension().to_lower() == "gd":
			_index_script(path)
			_index_members(path)
	for path in files:
		if path.get_extension().to_lower() != "tscn":
			continue
		var scene := _scene(path, {})
		if scene.is_empty():
			continue
		var lines := FileAccess.get_file_as_string(root.path_join(path)).split("\n")
		for i in lines.size():
			if not lines[i].begins_with("[connection "):
				continue
			var attrs := _attributes(lines[i])
			if not (attrs.has("from") and attrs.has("to") and attrs.has("signal") and attrs.has("method")):
				continue
			var source := _connection_node(scene, attrs.from)
			var target := _connection_node(scene, attrs.to)
			for endpoint in [[source, attrs.from], [target, attrs.to]]:
				if endpoint[0] == "missing":
					report.add_finding(Finding.new(Finding.Severity.ERROR, "missing-signal-node", Localizer.text("missing_signal_node", {"node": endpoint[1]}), path, i + 1))
			if source == "known":
				_check_member(scene, attrs.from, attrs.signal, true, path, i + 1, report)
			if target == "known":
				_check_member(scene, attrs.to, attrs.method, false, path, i + 1, report)


func _connection_node(scene: Dictionary, path: String) -> String:
	if path.begins_with("/") or "%" in path or ".." in path.split("/"):
		return "unknown"
	var normalized := "" if path == "." else path.simplify_path().trim_prefix("./")
	if scene.nodes.has(normalized):
		return "known"
	for subtree in scene.unknown:
		if subtree.is_empty() or normalized == subtree or normalized.begins_with(subtree + "/"):
			return "unknown"
	return "missing"


func _check_member(scene: Dictionary, path: String, member: String, is_signal: bool, file: String, line: int, report) -> void:
	var normalized := "" if path == "." else path.simplify_path().trim_prefix("./")
	var node: Dictionary = scene.nodes[normalized]
	var type: String = node.type
	if not ClassDB.class_exists(type):
		return
	var exists := ClassDB.class_has_signal(type, member) if is_signal else ClassDB.class_has_method(type, member)
	if exists:
		return
	var script: String = node.script
	var visited := {}
	while not script.is_empty():
		if not scripts.has(script) or visited.has(script):
			return
		visited[script] = true
		var info: Dictionary = script_members[script]
		if info.dynamic or info.members.has(("signal:" if is_signal else "func:") + member):
			return
		var parent: String = scripts[script].parent
		if classes.has(parent):
			script = classes[parent]
		elif scripts.has(parent):
			script = parent
		elif ClassDB.class_exists(parent):
			break
		else:
			return
	if not exists:
		var rule := "missing-signal" if is_signal else "missing-signal-method"
		var key := "missing_signal" if is_signal else "missing_signal_method"
		report.add_finding(Finding.new(Finding.Severity.ERROR, rule, Localizer.text(key, {"node": path, "member": member, "type": type}), file, line))


func _index_members(path: String) -> void:
	var info := {"members": {}, "dynamic": false}
	for line in FileAccess.get_file_as_string(root.path_join(path)).split("\n"):
		var declaration := member_pattern.search(line)
		if declaration:
			info.members[declaration.get_string(1) + ":" + declaration.get_string(2)] = true
		if "add_user_signal(" in line or "_get_property_list(" in line:
			info.dynamic = true
	script_members[path] = info
