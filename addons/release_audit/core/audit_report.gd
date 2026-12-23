@tool
class_name ReleaseAuditReport
extends RefCounted

const AuditFinding = preload("res://addons/release_audit/core/audit_finding.gd")
const AuditLocalizer = preload("res://addons/release_audit/core/audit_localizer.gd")

var findings: Array = []
var scanned_files := 0


func add_finding(finding) -> void:
	findings.append(finding)


func count_by_severity(severity: int) -> int:
	var count := 0
	for finding in findings:
		if finding.severity == severity:
			count += 1
	return count


func has_errors() -> bool:
	return count_by_severity(AuditFinding.Severity.ERROR) > 0


func to_dictionary() -> Dictionary:
	var serialized_findings: Array[Dictionary] = []
	for finding in findings:
		serialized_findings.append(finding.to_dictionary())

	return {
		"scanned_files": scanned_files,
		"errors": count_by_severity(AuditFinding.Severity.ERROR),
		"warnings": count_by_severity(AuditFinding.Severity.WARNING),
		"findings": serialized_findings,
	}


func to_text() -> String:
	var lines := PackedStringArray()
	lines.append(AuditLocalizer.text("report_title"))
	lines.append(AuditLocalizer.text("report_scanned_files", {"files": scanned_files}))

	for finding in findings:
		var location: String = finding.file_path
		if finding.line > 0:
			location += ":%d" % finding.line
		if not location.is_empty():
			location = " %s" % location
		lines.append(
			"%s [%s]%s %s" % [
				AuditLocalizer.text("severity_" + AuditFinding.severity_label(finding.severity)),
				finding.rule,
				location,
				finding.message,
			]
		)

	lines.append(AuditLocalizer.text("report_counts", {
		"errors": count_by_severity(AuditFinding.Severity.ERROR),
		"warnings": count_by_severity(AuditFinding.Severity.WARNING),
	}))
	return "\n".join(lines)
