# Runtime audit guide

The normal Release Audit scans files without executing the project's scripts.
The optional runtime command starts a separate Godot process in the audited
project. Project scripts, autoloads, static initializers and scene lifecycle
methods may execute and may change project or external state.

## Compile project scripts

Run the same Godot version and platform features as the target project:

```sh
godot --headless --path . --script res://addons/release_audit/cli/runtime_audit.gd -- --compile
```

The command discovers `.gd` files and asks Godot to load each GDScript in the
project context. A script that cannot load or instantiate produces a
`script-compilation-failed` line and a nonzero exit status. Godot's own output
contains the parse or compilation details. Already loaded scripts are not
forcibly reloaded. An abstract or otherwise non-instantiable script may be
reported even when it is valid. Loading a script or dependency can also print
engine errors that do not result in a `script-compilation-failed` line. Review
the engine log as well as the exit status.

This check is not a substitute for an editor import, export, or gameplay test.

## Configure scene smoke checks

Add a list of dedicated test scenes to the project's `release_audit.cfg`:

```ini
[smoke_tests]
scenes=PackedStringArray("res://tests/weapon_smoke.tscn")
```

Attach a script to a test scene's root and implement the optional hook:

```gdscript
extends Node

@export var weapon_scene: PackedScene

func release_audit_smoke_test() -> bool:
	if weapon_scene == null:
		return false
	var weapon := weapon_scene.instantiate()
	if weapon == null:
		return false
	add_child(weapon)
	return true
```

Adapt the hook to check the project's real initialization, required nodes,
resource assignments and expected behavior. Returning `false` or any value
other than `true` fails the smoke check. The hook can be asynchronous. If no
hook exists, the command only checks that the configured scene instantiates
and survives one process frame. Scenes are attached under the tree root and
are not automatically made `current_scene`.

```sh
godot --headless --path . --script res://addons/release_audit/cli/runtime_audit.gd -- --smoke
```

Set `--config=res://path/to/config.cfg` to use another smoke configuration.
Use `--compile --smoke` to perform both checks in one process. A failing
configuration, scene load, scene instantiation, or hook gives exit status 1.
The command cannot automatically convert every engine error or runtime log
into a failure and does not impose a timeout. Have hooks explicitly return a
failure for conditions they verify, inspect the log, and set a CI timeout.
