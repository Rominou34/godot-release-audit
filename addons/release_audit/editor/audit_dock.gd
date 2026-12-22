@tool
extends VBoxContainer

const AuditFinding = preload("res://addons/release_audit/core/audit_finding.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")
const AuditRunner = preload("res://addons/release_audit/core/audit_runner.gd")
const LOCATION_COLUMN := 2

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
	findings_tree.set_column_title(LOCATION_COLUMN, AuditLocalizer.text("editor_location"))
	findings_tree.set_column_title(3, AuditLocalizer.text("editor_message"))
	findings_tree.set_column_titles_visible(true)
	findings_tree.set_column_expand(3, true)
	findings_tree.set_column_custom_minimum_width(0, 70)
	findings_tree.set_column_custom_minimum_width(1, 150)
	findings_tree.set_column_custom_minimum_width(LOCATION_COLUMN, 220)
	findings_tree.hide_root = true
	findings_tree.select_mode = Tree.SELECT_ROW
	findings_tree.item_activated.connect(_open_location)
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
		item.set_text(LOCATION_COLUMN, location)
		if finding.file_path.get_extension() == "gd":
			item.set_metadata(LOCATION_COLUMN, {"path": finding.file_path, "line": finding.line})
			item.set_custom_color(LOCATION_COLUMN, get_theme_color("accent_color", "Editor"))
			item.set_tooltip_text(LOCATION_COLUMN, location + "\n" + AuditLocalizer.text("editor_open_script"))
		item.set_text(3, finding.message)


func _open_location() -> void:
	var item := findings_tree.get_selected()
	if item == null:
		return

	var location = item.get_metadata(LOCATION_COLUMN)
	if location != null:
		_open_script.call_deferred(location.path, location.line)


func _open_script(file_path: String, line: int) -> void:
	var path := "res://".path_join(file_path)
	if not FileAccess.file_exists(path):
		summary_label.text = AuditLocalizer.text("editor_missing_script", {"path": path})
		return

	var script := load(path) as Script
	if script != null:
		EditorInterface.edit_script(script, maxi(1, line))
		EditorInterface.set_main_screen_editor("Script")
