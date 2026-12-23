extends SceneTree

const SceneCheck = preload("res://addons/release_audit/checks/scene_node_check.gd")
const ResourceCheck = preload("res://addons/release_audit/checks/required_resource_check.gd")
const Report = preload("res://addons/release_audit/core/audit_report.gd")
const Runner = preload("res://addons/release_audit/core/audit_runner.gd")


func _init() -> void:
	var root := ProjectSettings.globalize_path("res://../runtime_cases").simplify_path()
	var files: Array[String] = ["base.gd", "child.gd", "weapon_data.gd", "child_data.gd", "base.tscn", "inherited.tscn", "broken.tscn", "missing.tres", "child_missing.tres", "valid.tres"]
	var report := Report.new()
	SceneCheck.new().run(root, files, report)
	ResourceCheck.new().run(root, files, report)
	var counts := {}
	for finding in report.findings:
		var key: String = finding.file_path + ":" + finding.rule
		counts[key] = counts.get(key, 0) + 1
	var expected := {
		"broken.tscn:missing-scene-node": 2,
		"broken.tscn:scene-node-type": 1,
		"missing.tres:required-property-missing": 2,
		"child_missing.tres:required-property-missing": 1,
		"missing.tres:recommended-property-missing": 1,
		"child_missing.tres:recommended-property-missing": 1,
	}
	print(report.to_text())
	if counts != expected:
		printerr("Expected ", expected, ", got ", counts)
		quit(1)
		return
	var integrated_report = Runner.new().run(root)
	var integrated_counts := {}
	for finding in integrated_report.findings:
		if finding.rule in ["missing-scene-node", "scene-node-type", "required-property-missing", "recommended-property-missing"]:
			var key: String = finding.file_path + ":" + finding.rule
			integrated_counts[key] = integrated_counts.get(key, 0) + 1
	if integrated_counts != expected:
		printerr("Runner did not produce the expected findings: ", integrated_counts)
		quit(1)
		return
	for finding in report.findings:
		if finding.rule == "recommended-property-missing" and finding.severity_label(finding.severity) != "warning":
			printerr("Recommended properties must produce warnings")
			quit(1)
			return
	var invalid_report := Report.new()
	var invalid_root := ProjectSettings.globalize_path("res://../invalid_config").simplify_path()
	ResourceCheck.new().run(invalid_root, [], invalid_report)
	if invalid_report.findings.size() != 1 or invalid_report.findings[0].rule != "invalid-audit-config":
		printerr("Invalid configuration was not reported")
		quit(1)
		return
	quit(0)
