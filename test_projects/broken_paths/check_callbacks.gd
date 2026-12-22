extends SceneTree

const CallbackCheck = preload("res://addons/release_audit/checks/callback_check.gd")
const Report = preload("res://addons/release_audit/core/audit_report.gd")


func _init() -> void:
	var check := CallbackCheck.new()
	check.index_script("items/child.gd", """extends "middle.gd"
func _ready() -> void:
	pass # super._ready()
func _process(delta: float):
	super(delta)
""")
	check.index_script("items/middle.gd", "extends BaseItem")
	check.index_script("valid.gd", """extends "res://base.gd"
func _ready(): super._ready()
""")
	check.index_script("base.gd", """class_name BaseItem
extends Node
func _ready(): print('initialized')
func _process(delta): print(delta)
""")
	var report := Report.new()
	check.check(report)
	if report.findings.size() != 1 or report.has_errors():
		printerr(report.to_text())
		quit(1)
		return
	var warning = report.findings[0]
	print(report.to_text())
	quit(0 if warning.file_path == "items/child.gd" and warning.line == 2 and warning.severity_label(warning.severity) == "warning" else 1)
