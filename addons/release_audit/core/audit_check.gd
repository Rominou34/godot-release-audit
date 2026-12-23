@tool
extends RefCounted

const Finding = preload("res://addons/release_audit/core/audit_finding.gd")
const Localizer = preload("res://addons/release_audit/core/audit_localizer.gd")


## Override in each check. Paths are relative to project_root. Append findings to report.
func run(_project_root: String, _files: Array[String], _report) -> void:
	push_error("Audit check must implement run()")


## Only literal project paths can be verified without a Godot import database.
func resource_exists(root: String, path: String) -> bool:
	if not path.begins_with("res://"):
		return true
	var absolute_path := root.path_join(path.trim_prefix("res://"))
	return FileAccess.file_exists(absolute_path) or DirAccess.dir_exists_absolute(absolute_path)
