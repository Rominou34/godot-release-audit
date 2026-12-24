extends SceneTree

const Runner = preload("res://addons/release_audit/core/audit_runner.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not ("--compile" in args or "--smoke" in args):
		printerr("Specify --compile, --smoke, or both.")
		quit(2)
		return
	if "--compile" in args:
		_compile_scripts()
	if "--smoke" in args:
		var config_path := "res://release_audit.cfg"
		for argument in args:
			if argument.begins_with("--config="):
				config_path = argument.trim_prefix("--config=")
		await _smoke_scenes(config_path)
	print("Runtime audit failures: ", failures)
	quit(1 if failures > 0 else 0)


func _compile_scripts() -> void:
	var files: Array[String] = []
	Runner.new()._collect_files(ProjectSettings.globalize_path("res://"), "", files)
	var count := 0
	for path in files:
		if path.get_extension().to_lower() != "gd":
			continue
		count += 1
		var resource = ResourceLoader.load("res://" + path, "GDScript")
		if resource == null or not resource is GDScript or not resource.can_instantiate():
			failures += 1
			printerr("[script-compilation-failed] ", path, ": see Godot diagnostics above.")
	print("Compiled scripts: ", count)


func _smoke_scenes(config_path: String) -> void:
	var config := ConfigFile.new()
	if config.load(config_path) != OK or not config.has_section_key("smoke_tests", "scenes"):
		failures += 1
		printerr("[invalid-smoke-config] Configure [smoke_tests] scenes in release_audit.cfg.")
		return
	var scenes = config.get_value("smoke_tests", "scenes")
	if not (scenes is Array or scenes is PackedStringArray) or scenes.is_empty():
		failures += 1
		printerr("[invalid-smoke-config] scenes must be a non-empty array of res:// paths.")
		return
	for path in scenes:
		if not path is String or not path.begins_with("res://"):
			failures += 1
			printerr("[invalid-smoke-config] Invalid scene path: ", path)
			continue
		var packed = ResourceLoader.load(path, "PackedScene")
		if not packed is PackedScene:
			failures += 1
			printerr("[smoke-scene-load-failed] ", path)
			continue
		var instance: Node = packed.instantiate()
		if instance == null:
			failures += 1
			printerr("[smoke-scene-instance-failed] ", path)
			continue
		root.add_child(instance)
		await process_frame
		if not is_instance_valid(instance) or instance.is_queued_for_deletion():
			failures += 1
			printerr("[smoke-scene-freed] ", path)
		elif instance.has_method("release_audit_smoke_test"):
			var passed = await instance.call("release_audit_smoke_test")
			if passed != true:
				failures += 1
				printerr("[smoke-test-failed] ", path, ": hook must return true.")
			else:
				print("[smoke-test-passed] ", path)
		else:
			print("[smoke-scene-instantiated] ", path, " (no test hook)")
		if is_instance_valid(instance):
			instance.queue_free()
			await process_frame
