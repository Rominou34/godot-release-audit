extends Node

const Runner = preload("res://addons/release_audit/core/audit_runner.gd")


func _ready() -> void:
	var root := ProjectSettings.globalize_path("res://../literal_cases").simplify_path()
	var report = Runner.new().run(root)
	var found := {}
	for finding in report.findings:
		if finding.rule in ["broken-autoload", "broken-script-resource", "missing-input-action"]:
			var key: String = "%s:%s:%s" % [finding.file_path, finding.line, finding.rule]
			found[key] = found.get(key, 0) + 1
	var expected := {
		"project.godot:0:broken-autoload": 1,
		"usage.gd:6:missing-input-action": 1,
		"usage.gd:8:missing-input-action": 1,
		"usage.gd:10:broken-script-resource": 1,
	}
	if found != expected:
		printerr("Expected ", expected, ", got ", found)
		get_tree().quit(1)
		return
	print("Literal and autoload checks passed")
	get_tree().quit(0)
