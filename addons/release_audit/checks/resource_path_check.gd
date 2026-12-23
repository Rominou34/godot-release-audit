@tool
extends "res://addons/release_audit/core/audit_check.gd"

const EXTENSIONS := ["tscn", "tres", "gdshader"]
var resource_path_pattern := RegEx.create_from_string("res://[^\\\"'\\]\\)\\}]+")


## Stream text resources so each missing path points to its source line.
func run(project_root: String, files: Array[String], report) -> void:
	for path in files:
		if path.get_extension().to_lower() in EXTENSIONS:
			_check_file(project_root, path, report)


func _check_file(root: String, path: String, report) -> void:
	var file := FileAccess.open(root.path_join(path), FileAccess.READ)
	if file == null:
		report.add_finding(Finding.new(
			Finding.Severity.ERROR,
			"unreadable-resource",
			Localizer.text("unreadable_resource"),
			path,
		))
		return

	var line_number := 0
	while not file.eof_reached():
		line_number += 1
		for resource_match in resource_path_pattern.search_all(file.get_line()):
			var resource_path := resource_match.get_string()
			if not resource_exists(root, resource_path):
				report.add_finding(Finding.new(
					Finding.Severity.ERROR,
					"broken-resource-path",
					Localizer.text("broken_resource_path", {"path": resource_path}),
					path,
					line_number,
				))
