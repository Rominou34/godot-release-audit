@tool
class_name ReleaseAuditRunner
extends RefCounted

const AuditFinding = preload("res://addons/release_audit/core/audit_finding.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")
const AuditReport = preload("res://addons/release_audit/core/audit_report.gd")

const CHECKS := [
	preload("res://addons/release_audit/checks/project_config_check.gd"),
	preload("res://addons/release_audit/checks/script_literals_check.gd"),
	preload("res://addons/release_audit/checks/resource_path_check.gd"),
	preload("res://addons/release_audit/checks/callback_check.gd"),
	preload("res://addons/release_audit/checks/scene_node_check.gd"),
	preload("res://addons/release_audit/checks/scene_signal_check.gd"),
	preload("res://addons/release_audit/checks/scene_type_check.gd"),
	preload("res://addons/release_audit/checks/stale_resource_property_check.gd"),
	preload("res://addons/release_audit/checks/required_resource_check.gd"),
]


## Discover files once. Fresh check instances keep indexes local to each audit.
func run(project_root: String):
	var report := AuditReport.new()
	if not FileAccess.file_exists(project_root.path_join("project.godot")):
		report.add_finding(AuditFinding.new(
			AuditFinding.Severity.ERROR,
			"invalid-project-root",
			AuditLocalizer.text("invalid_project_root"),
			project_root,
		))
		return report

	var files: Array[String] = []
	_collect_files(project_root, "", files)
	report.scanned_files = files.size()
	files.make_read_only()
	for check_script in CHECKS:
		check_script.new().run(project_root, files, report)
	return report


func _collect_files(root: String, folder: String, files: Array[String]) -> void:
	var directory := DirAccess.open(root.path_join(folder))
	if directory == null:
		return

	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var path := folder.path_join(entry)
			if directory.current_is_dir():
				_collect_files(root, path, files)
			else:
				files.append(path)
		entry = directory.get_next()
	directory.list_dir_end()
