@tool
extends EditorPlugin

const AuditDock = preload("res://addons/release_audit/editor/audit_dock.gd")


func _enter_tree() -> void:
	if OS.get_cmdline_user_args().has("--test-editor-audit"):
		_run_test.call_deferred()


func _run_test() -> void:
	var dock = AuditDock.new()
	get_editor_interface().get_base_control().add_child(dock)
	dock._run_audit()
	var tree: Tree = dock.findings_tree
	var root: TreeItem = tree.get_root()
	var count := 0
	if root != null:
		var child := root.get_first_child()
		while child != null:
			count += 1
			child = child.get_next()
	var summary: String = dock.summary_label.text
	var both_counts: String = dock._summary_text(5, 2, 3)
	var zero_counts: String = dock._summary_text(5, 0, 0)
	var timestamp := RegEx.create_from_string("\\d{4}/\\d{2}/\\d{2} \\d{2}:\\d{2}:\\d{2}.*\\d+\\.\\d{2} s")
	var valid_summary: bool = summary.contains("[color=#ff6b6b]") and not summary.contains("[color=#f2cc60]")
	valid_summary = valid_summary and both_counts.contains("[color=#ff6b6b]") and both_counts.contains("[color=#f2cc60]")
	valid_summary = valid_summary and not zero_counts.contains("[color=")
	valid_summary = valid_summary and dock.finished_label.visible and timestamp.search(dock.finished_label.text) != null
	dock.queue_free()
	if count < 2 or not valid_summary:
		printerr("Editor audit did not display the expected findings or summary")
		get_tree().quit(1)
		return
	print("Editor audit displayed ", count, " findings")
	get_tree().quit(0)
