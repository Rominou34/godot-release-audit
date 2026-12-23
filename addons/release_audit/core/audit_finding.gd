@tool
class_name ReleaseAuditFinding
extends RefCounted

enum Severity {
	INFO,
	WARNING,
	ERROR,
}

var severity: Severity
var rule: String
var message: String
var file_path: String
var line: int


func _init(
	p_severity: Severity,
	p_rule: String,
	p_message: String,
	p_file_path := "",
	p_line := 0,
) -> void:
	severity = p_severity
	rule = p_rule
	message = p_message
	file_path = p_file_path
	line = p_line


func to_dictionary() -> Dictionary:
	return {
		"severity": severity_label(severity),
		"rule": rule,
		"message": message,
		"file": file_path,
		"line": line,
	}


static func severity_label(value: Severity) -> String:
	match value:
		Severity.ERROR:
			return "error"
		Severity.WARNING:
			return "warning"
		_:
			return "info"
