@tool
extends "res://addons/release_audit/core/audit_check.gd"
const CALLBACKS := ["_ready", "_enter_tree", "_exit_tree", "_process", "_physics_process",
	"_input", "_shortcut_input", "_unhandled_input", "_unhandled_key_input"]

var classes := {}
var parents := {}
var methods := {}

# Inspect source without loading or executing project scripts. Keep line numbers intact.
var literals := RegEx.create_from_string("(?s)\"\"\".*?\"\"\"|'''.*?'''|\"(?:\\\\.|[^\"\\\\])*\"|'(?:\\\\.|[^'\\\\])*'|#[^\\n]*")
var declaration := RegEx.create_from_string("^class_name\\s+(\\w+)")
var inheritance := RegEx.create_from_string("^(?:class_name\\s+\\w+\\s+)?extends\\s+([\"'])(.*?)\\1|^(?:class_name\\s+\\w+\\s+)?extends\\s+(\\w+)")
var callback := RegEx.create_from_string("^func\\s+(\\w+)\\s*\\(([^)]*)\\)[^:]*:(.*)")
var super_call := RegEx.create_from_string("\\bsuper\\s*(?:\\.\\s*(\\w+)\\s*)?\\(")


## Index before resolving inheritance so children can appear before their parents.
func run(project_root: String, files: Array[String], report) -> void:
	for path in files:
		if path.get_extension().to_lower() == "gd":
			index_script(path, FileAccess.get_file_as_string(project_root.path_join(path)))
	check(report)


func index_script(path: String, source: String) -> void:
	var original := source.split("\n")
	var code := ""
	var offset := 0
	for token in literals.search_all(source):
		code += source.substr(offset, token.get_start() - offset)
		if not token.get_string().begins_with("#"):
			code += "''" + "\n".repeat(token.get_string().count("\n"))
		offset = token.get_end()
	code += source.substr(offset)

	methods[path] = {}
	var current := ""
	var lines := code.split("\n")
	for i in lines.size():
		var line := lines[i]
		if line.strip_edges().is_empty():
			continue
		if not line.begins_with(" ") and not line.begins_with("\t"):
			current = ""
			var named := declaration.search(line)
			if named:
				classes[named.get_string(1)] = path
			var base := inheritance.search(original[i])
			if base:
				var target := base.get_string(2)
				if target.is_empty():
					parents[path] = base.get_string(3)
				elif target.begins_with("res://"):
					parents[path] = target.trim_prefix("res://").simplify_path()
				else:
					parents[path] = path.get_base_dir().path_join(target).simplify_path()
			var signature := callback.search(line)
			if not signature or not signature.get_string(1) in CALLBACKS:
				continue
			current = signature.get_string(1)
			var args := signature.get_string(2).get_slice(":", 0).strip_edges()
			methods[path][current] = {"line": i + 1, "args": args, "active": false, "calls_base": false}
			line = signature.get_string(3)
		if current.is_empty() or line.strip_edges() in ["", "pass"]:
			continue
		methods[path][current].active = true
		for call_match in super_call.search_all(line):
			if call_match.get_string(1) in ["", current]:
				methods[path][current].calls_base = true


func check(report) -> void:
	for path in methods:
		for method in methods[path]:
			var info: Dictionary = methods[path][method]
			if info.calls_base:
				continue
			var base := _declaring_ancestor(path, method)
			if base.is_empty() or not methods[base][method].active:
				continue
			report.add_finding(Finding.new(
				Finding.Severity.WARNING,
				"missing-super-callback",
				Localizer.text("missing_super_callback", {"method": method, "base": base, "args": info.args}),
				path, info.line,
			))


## Only the closest declaration is reachable via super. Stop on unresolved or cyclic bases.
func _declaring_ancestor(path: String, method: String) -> String:
	var visited := {}
	while parents.has(path):
		visited[path] = true
		var base: String = parents[path]
		path = classes.get(base, base)
		if visited.has(path) or not methods.has(path):
			break
		if methods[path].has(method):
			return path
	return ""
