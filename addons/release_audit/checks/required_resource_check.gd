@tool
extends "res://addons/release_audit/core/audit_check.gd"

const CONFIG_PATH := "release_audit.cfg"

var class_pattern := RegEx.create_from_string("^\\s*class_name\\s+(\\w+)")
var extends_pattern := RegEx.create_from_string("^\\s*extends\\s+(\\w+)")
var resource_class_pattern := RegEx.create_from_string("^\\[gd_resource\\s+.*script_class=\"([^\"]+)\"")
var property_pattern := RegEx.create_from_string("^\\s*@export(?:_[A-Za-z0-9_]+(?:\\([^)]*\\))?)?\\s+var\\s+(\\w+)(?:\\s*:\\s*[\\w.]+)?\\s*(?:(?::?=)\\s*(.*))?$")
var assignment_pattern := RegEx.create_from_string("^(\\w+)\\s*=\\s*(.*?)\\s*$")


func run(project_root: String, files: Array[String], report) -> void:
	var config_path := project_root.path_join(CONFIG_PATH)
	if not FileAccess.file_exists(config_path):
		return
	var config := ConfigFile.new()
	if config.load(config_path) != OK:
		_config_error(report)
		return
	if not (config.has_section("required_resources") or config.has_section("recommended_resources")):
		return
	var rules := {}
	for section in ["recommended_resources", "required_resources"]:
		if not config.has_section(section):
			continue
		for class_name_key in config.get_section_keys(section):
			var properties = config.get_value(section, class_name_key)
			if not (properties is Array or properties is PackedStringArray):
				_config_error(report)
				return
			for property in properties:
				if not property is String or str(property).is_empty():
					_config_error(report)
					return
			if not rules.has(class_name_key):
				rules[class_name_key] = {}
			for property in properties:
				rules[class_name_key][property] = section == "required_resources"
	var defaults := {}
	var parents := {}
	for path in files:
		if path.get_extension().to_lower() != "gd":
			continue
		var class_name_key := ""
		var parent := ""
		var declarations := {}
		for line in FileAccess.get_file_as_string(project_root.path_join(path)).split("\n"):
			var named := class_pattern.search(line)
			if named:
				class_name_key = named.get_string(1)
			var base := extends_pattern.search(line)
			if base:
				parent = base.get_string(1)
			var declared := property_pattern.search(line)
			if declared:
				var value := declared.get_string(2).strip_edges()
				# An arbitrary expression is unknown and is not reported as missing.
				declarations[declared.get_string(1)] = value.is_empty() or value == "null"
		if not class_name_key.is_empty():
			defaults[class_name_key] = declarations
			parents[class_name_key] = parent
	for path in files:
		if path.get_extension().to_lower() == "tres":
			_check_resource(project_root, path, rules, defaults, parents, report)


func _check_resource(root: String, path: String, rules: Dictionary, defaults: Dictionary, parents: Dictionary, report) -> void:
	var lines := FileAccess.get_file_as_string(root.path_join(path)).split("\n")
	if lines.is_empty():
		return
	var header := resource_class_pattern.search(lines[0])
	if not header:
		return
	var resource_class := header.get_string(1)
	var lineage: Array[String] = []
	var current := resource_class
	while not current.is_empty() and not current in lineage:
		lineage.append(current)
		current = parents.get(current, "")
	var assignments := {}
	var in_resource := false
	for i in lines.size():
		var line: String = lines[i]
		if line.begins_with("["):
			in_resource = line.strip_edges() == "[resource]"
		elif in_resource:
			var assignment := assignment_pattern.search(line)
			if assignment:
				assignments[assignment.get_string(1)] = {"value": assignment.get_string(2), "line": i + 1}
	var configured := {}
	for class_name_key in lineage:
		for property in rules.get(class_name_key, {}):
			configured[property] = configured.get(property, false) or rules[class_name_key][property]
	for property in configured:
		var is_missing := false
		var line_number := 0
		if assignments.has(property):
			is_missing = assignments[property].value == "null"
			line_number = assignments[property].line
		else:
			for class_name_key in lineage:
				if defaults.has(class_name_key) and defaults[class_name_key].has(property):
					is_missing = defaults[class_name_key][property]
					break
		if is_missing:
			var required: bool = configured[property]
			var severity = Finding.Severity.ERROR if required else Finding.Severity.WARNING
			var rule := "required-property-missing" if required else "recommended-property-missing"
			var message_key := "required_property_missing" if required else "recommended_property_missing"
			report.add_finding(Finding.new(severity, rule, Localizer.text(message_key, {"class_name": resource_class, "property": property}), path, line_number))


func _config_error(report) -> void:
	report.add_finding(Finding.new(Finding.Severity.ERROR, "invalid-audit-config", Localizer.text("invalid_audit_config"), CONFIG_PATH))
