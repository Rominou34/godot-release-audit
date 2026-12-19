class_name ReleaseAuditRunner
extends RefCounted

const AuditFinding = preload("res://addons/release_audit/core/audit_finding.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")
const AuditReport = preload("res://addons/release_audit/core/audit_report.gd")

const AUDITED_EXTENSIONS := ["tscn", "tres", "gdshader"]
const IGNORED_DIRECTORIES := [".git", ".godot", ".import"]

var resource_path_pattern := RegEx.new()


func _init() -> void:
	resource_path_pattern.compile("res://[^\\\"'\\]\\)\\}]+")


func run(project_root: String):
	var report := AuditReport.new()
	var project_file := project_root.path_join("project.godot")
	if not FileAccess.file_exists(project_file):
		report.add_finding(AuditFinding.new(
			AuditFinding.Severity.ERROR,
			"invalid-project-root",
			AuditLocalizer.text("invalid_project_root"),
			project_root,
		))
		return report

	_check_project_configuration(project_root, report)

	var files: Array[String] = []
	_collect_files(project_root, files)
	report.scanned_files = files.size()

	for absolute_path in files:
		var extension := absolute_path.get_extension().to_lower()
		if extension in AUDITED_EXTENSIONS:
			_check_resource_references(project_root, absolute_path, report)

	return report


func _check_project_configuration(project_root: String, report) -> void:
	var config := ConfigFile.new()
	var load_error := config.load(project_root.path_join("project.godot"))
	if load_error != OK:
		report.add_finding(AuditFinding.new(
			AuditFinding.Severity.ERROR,
			"invalid-project-config",
			AuditLocalizer.text("invalid_project_config"),
			"project.godot",
		))
		return

	var main_scene := str(config.get_value("application", "run/main_scene", ""))
	if main_scene.is_empty():
		report.add_finding(AuditFinding.new(
			AuditFinding.Severity.WARNING,
			"missing-main-scene",
			AuditLocalizer.text("missing_main_scene"),
			"project.godot",
		))
	elif not _resource_exists(project_root, main_scene):
		report.add_finding(AuditFinding.new(
			AuditFinding.Severity.ERROR,
			"broken-main-scene",
			AuditLocalizer.text("broken_main_scene", {"path": main_scene}),
			"project.godot",
		))


func _collect_files(directory_path: String, files: Array[String]) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return

	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if entry.begins_with(".") or entry in IGNORED_DIRECTORIES:
			entry = directory.get_next()
			continue

		var absolute_path := directory_path.path_join(entry)
		if directory.current_is_dir():
			_collect_files(absolute_path, files)
		else:
			files.append(absolute_path)
		entry = directory.get_next()
	directory.list_dir_end()


func _check_resource_references(
	project_root: String,
	absolute_path: String,
	report,
) -> void:
	var file := FileAccess.open(absolute_path, FileAccess.READ)
	if file == null:
		report.add_finding(AuditFinding.new(
			AuditFinding.Severity.ERROR,
			"unreadable-resource",
			AuditLocalizer.text("unreadable_resource"),
			_relative_path(project_root, absolute_path),
		))
		return

	var line_number := 0
	while not file.eof_reached():
		line_number += 1
		var line := file.get_line()
		for resource_match in resource_path_pattern.search_all(line):
			var resource_path := resource_match.get_string()
			if not _resource_exists(project_root, resource_path):
				report.add_finding(AuditFinding.new(
					AuditFinding.Severity.ERROR,
					"broken-resource-path",
					AuditLocalizer.text("broken_resource_path", {"path": resource_path}),
					_relative_path(project_root, absolute_path),
					line_number,
				))


func _resource_exists(project_root: String, resource_path: String) -> bool:
	if not resource_path.begins_with("res://"):
		return true

	var absolute_path := project_root.path_join(resource_path.trim_prefix("res://"))
	return FileAccess.file_exists(absolute_path) or DirAccess.dir_exists_absolute(absolute_path)


func _relative_path(project_root: String, absolute_path: String) -> String:
	return absolute_path.trim_prefix(project_root.path_join(""))
