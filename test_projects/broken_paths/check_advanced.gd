extends SceneTree

const Runner = preload("res://addons/release_audit/core/audit_runner.gd")


func _init() -> void:
	var root := ProjectSettings.globalize_path("res://../advanced_cases").simplify_path()
	var report = Runner.new().run(root)
	var found := {}
	for finding in report.findings:
		var key: String = finding.file_path + ":" + finding.rule
		found[key] = found.get(key, 0) + 1
	var expected := {
		"broken.tres:scene-root-type": 1,
		"broken.tres:stale-resource-property": 1,
		"release_audit.cfg:invalid-scene-type-rule": 1,
		"signals.tscn:missing-signal": 1,
		"signals.tscn:missing-signal-method": 1,
		"signals.tscn:missing-signal-node": 1,
		"script_signals.tscn:missing-signal-method": 1,
		"script_signals.tscn:missing-signal": 1,
	}
	if found != expected:
		printerr(report.to_text())
		printerr("Expected ", expected, ", got ", found)
		quit(1)
		return
	print("Advanced static checks passed")
	quit(0)
