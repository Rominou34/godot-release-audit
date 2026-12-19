@tool
extends VBoxContainer

const AuditFinding = preload("res://addons/release_audit/core/audit_finding.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")
const AuditRunner = preload("res://addons/release_audit/core/audit_runner.gd")

var summary_label: Label
var findings_tree: Tree


func _ready() -> void:
	name = "Release Audit"

	var toolbar := HBoxContainer.new()
	var run_button := Button.new()
	run_button.text = AuditLocalizer.text("editor_run_audit")
	run_button.pressed.connect(_run_audit)
	toolbar.add_child(run_button)
	add_child(toolbar)

	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.text = AuditLocalizer.text("editor_initial_summary")
	add_child(summary_label)

	findings_tree = Tree.new()
	findings_tree.columns = 4
	findings_tree.set_column_title(0, AuditLocalizer.text("editor_severity"))
	findings_tree.set_column_title(1, AuditLocalizer.text("editor_rule"))
	findings_tree.set_column_title(2, AuditLocalizer.text("editor_location"))
	findings_tree.set_column_title(3, AuditLocalizer.text("editor_message"))
	findings_tree.set_column_titles_visible(true)
	findings_tree.set_column_expand(3, true)
	findings_tree.set_column_custom_minimum_width(0, 70)
	findings_tree.set_column_custom_minimum_width(1, 150)
	findings_tree.set_column_custom_minimum_width(2, 220)
	findings_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(findings_tree)


func _run_audit() -> void:
	var report = AuditRunner.new().run(ProjectSettings.globalize_path("res://").simplify_path())
	summary_label.text = AuditLocalizer.text("editor_summary", {
		"files": report.scanned_files,
		"errors": report.count_by_severity(AuditFinding.Severity.ERROR),
		"warnings": report.count_by_severity(AuditFinding.Severity.WARNING),
	})

	findings_tree.clear()
	var root := findings_tree.create_item()
	for finding in report.findings:
		var item := findings_tree.create_item(root)
		item.set_text(0, AuditLocalizer.text(
			"severity_" + AuditFinding.severity_label(finding.severity)
		))
		item.set_text(1, finding.rule)
		var location: String = finding.file_path
		if finding.line > 0:
			location += ":%d" % finding.line
		item.set_text(2, location)
		item.set_text(3, finding.message)
