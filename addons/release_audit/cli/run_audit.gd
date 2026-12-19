extends SceneTree

const AuditRunner = preload("res://addons/release_audit/core/audit_runner.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var format := "text"
	if "--format=json" in arguments:
		format = "json"
	for argument in arguments:
		if argument.begins_with("--locale="):
			AuditLocalizer.set_locale(argument.trim_prefix("--locale="))

	var report = AuditRunner.new().run(ProjectSettings.globalize_path("res://").simplify_path())
	if format == "json":
		print(JSON.stringify(report.to_dictionary(), "\t"))
	else:
		print(report.to_text())

	quit(1 if report.has_errors() else 0)
