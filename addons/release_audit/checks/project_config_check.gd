@tool
extends "res://addons/release_audit/core/audit_check.gd"


## Missing configuration is advisory. Unreadable settings or a broken path are errors.
func run(project_root: String, _files: Array[String], report) -> void:
	var config := ConfigFile.new()
	if config.load(project_root.path_join("project.godot")) != OK:
		report.add_finding(Finding.new(
			Finding.Severity.ERROR,
			"invalid-project-config",
			Localizer.text("invalid_project_config"),
			"project.godot",
		))
		return

	var main_scene := str(config.get_value("application", "run/main_scene", ""))
	if main_scene.is_empty():
		report.add_finding(Finding.new(
			Finding.Severity.WARNING,
			"missing-main-scene",
			Localizer.text("missing_main_scene"),
			"project.godot",
		))
	elif not resource_exists(project_root, main_scene):
		report.add_finding(Finding.new(
			Finding.Severity.ERROR,
			"broken-main-scene",
			Localizer.text("broken_main_scene", {"path": main_scene}),
			"project.godot",
		))

	if not config.has_section("autoload"):
		return
	for singleton in config.get_section_keys("autoload"):
		var value := str(config.get_value("autoload", singleton, ""))
		var path := value.trim_prefix("*")
		if path.begins_with("res://") and not FileAccess.file_exists(project_root.path_join(path.trim_prefix("res://"))):
			report.add_finding(Finding.new(
				Finding.Severity.ERROR,
				"broken-autoload",
				Localizer.text("broken_autoload", {"name": singleton, "path": path}),
				"project.godot",
			))
