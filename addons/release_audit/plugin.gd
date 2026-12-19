@tool
extends EditorPlugin

const AuditDock = preload("res://addons/release_audit/editor/audit_dock.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")

var audit_dock: Control


func _enter_tree() -> void:
	AuditLocalizer.set_locale(str(get_editor_interface().get_editor_settings().get_setting(
		"interface/editor/editor_language"
	)))
	audit_dock = AuditDock.new()
	add_control_to_bottom_panel(audit_dock, "Release Audit")


func _exit_tree() -> void:
	if audit_dock == null:
		return
	remove_control_from_bottom_panel(audit_dock)
	audit_dock.queue_free()
