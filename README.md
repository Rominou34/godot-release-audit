# Godot Release Audit

Godot Release Audit is an editor add-on and headless checker for release-blocking
resource issues in Godot 4 projects.

## Checks

Checked items are implemented. Unchecked items are planned.

### Project configuration

- [x] Missing or invalid configured main scene.
- [x] Literal input action names used with supported `Input` methods that are
  absent from the Input Map.
- [x] Autoload entries pointing to missing project files.

### Resources and scenes

- [x] Missing files referenced through `res://` paths in `.tscn`, `.tres`, and
  `.gdshader` files.
- [x] Missing literal `res://` files passed to GDScript `load()` or `preload()`.
- [x] Required exported resource properties with missing values, using explicit
  project-defined requirements.
- [x] Recommended exported resource properties with missing values, using explicit
  project-defined rules.
- [ ] `PackedScene` properties whose root does not match an explicitly required type.
- [ ] References to explicitly deprecated resources.
- [ ] Broken resource UIDs and supported script resource references.

### Nodes, scripts, and signals

- [x] `missing-super-callback` warns when a GDScript lifecycle, processing, or
  input callback overrides an inherited implementation without calling `super`.
  Review intentional overrides before changing them. The check scans top-level
  callbacks with single-line signatures and follows named classes and script paths.
- [x] Missing or incompatible nodes referenced by literal paths in attached
  scripts, including inherited scripts and scenes.
- [ ] Broken serialized signal connections, including missing targets, methods,
  or signals.

## Check modules

The editor and CLI share [AuditRunner](addons/release_audit/core/audit_runner.gd).
It rejects roots without `project.godot` (`invalid-project-root`), walks the project
once, skips dot-prefixed entries, and runs each module in registration order.

| Module | Findings | Scope |
| --- | --- | --- |
| [Project configuration](addons/release_audit/checks/project_config_check.gd) | `invalid-project-config`, `broken-main-scene`, `broken-autoload` (errors), `missing-main-scene` (warning) | Reads the main scene and autoload entries from `project.godot`. |
| [Script literals](addons/release_audit/checks/script_literals_check.gd) | `broken-script-resource` (error), `missing-input-action` (warning) | Checks literal GDScript resource loads and supported `Input` calls. |
| [Resource paths](addons/release_audit/checks/resource_path_check.gd) | `unreadable-resource`, `broken-resource-path` (errors) | Scans text line by line. Reports the referring file and line. |
| [Inherited callbacks](addons/release_audit/checks/callback_check.gd) | `missing-super-callback` (warning) | Indexes `.gd` files first, then checks the nearest ancestor defining each callback. |
| [Scene nodes](addons/release_audit/checks/scene_node_check.gd) | `missing-scene-node`, `scene-node-type` (errors) | Checks supported `@onready` node references against `.tscn` files and inherited scenes. |
| [Resource properties](addons/release_audit/checks/required_resource_check.gd) | `required-property-missing`, `invalid-audit-config` (errors), `recommended-property-missing` (warning) | Checks configured exported properties on `.tres` resources. |

Path checks verify literal `res://` paths. They do not resolve `uid://` references
or validate resource contents. The callback check ignores empty parent methods
and accepts `super(...)` or `super.method(...)` inside the override. It cannot
determine whether the call executes on every code path.

Script checks cover `load()` and `preload()` with a single literal `res://`
argument, and direct `Input` action, strength, axis and vector methods with
literal string or string-name arguments. Comments and unrelated strings are
ignored. Dynamic expressions, escaped strings, multiline strings, other objects'
methods, and actions registered at runtime cannot be verified. Missing actions
are warnings for that reason; `ui_` actions are skipped because Godot supplies
built-in UI actions. Autoload checks cover literal `res://` files, not UIDs.

### Scene node checks

The node check follows named and path-based GDScript inheritance. It resolves
text `.tscn` inheritance and nested `.tscn` instances, including script
overrides. It checks declarations such as:

```gdscript
@onready var shoot_timer: Timer = $ShootTimer
@onready var light: OmniLight3D = $Muzzle/MuzzleFlash/Light
```

A missing path or an incompatible built-in node type is an error. Findings
identify the scene and the script and line containing the declaration.

The check currently covers single-line `@onready var` declarations with a
literal `$` path. It does not check other expressions, unique-name lookups,
absolute paths, parent paths, dynamic paths, or `get_node_or_null()`. Nodes
created by code are not visible to the check. Imported scenes and unresolved
instances are treated as unknown subtrees, so missing nodes inside them are
not reported. Custom script types are not checked for type compatibility.

### Required and recommended resource properties

Property checks are opt-in. Create `release_audit.cfg` at the project root
and list exported properties by the resource's GDScript `class_name`:

```ini
[required_resources]
WeaponResource=PackedStringArray("shoot_sound", "reload_sound")

[recommended_resources]
WeaponResource=PackedStringArray("sparks_emitter")
```

Missing required properties produce errors. Missing recommended properties
produce warnings. Either section can be used on its own. If the same property
is listed in both sections, including through inheritance, the error takes
precedence and is reported only once.

The check reports a missing value when a configured property is explicitly
`null` in a `.tres` file, or is omitted and its exported script declaration
has no default or a `null` default. Rules and defaults are also followed
through named GDScript inheritance. A non-null serialized value or an arbitrary
default expression is treated as present. This check does not evaluate default
expressions or execute scripts.

The resource must declare `script_class` in its `.tres` header, and the property
must be declared on the named class or a named ancestor when it is omitted
from the file. Path-based resource script inheritance, inline resources,
resources assigned later in code, and properties without a recognized
declaration are not verified. These limitations can cause missed findings or
an error for a property intentionally populated at runtime. Missing external
files are handled separately by the resource path check.

### Add a check

1. Create a script in `addons/release_audit/checks/` extending
   [AuditCheck](addons/release_audit/core/audit_check.gd). Implement `run(project_root, files, report)`.
   `files` is a read-only list of project-relative paths. Filter it by extension
   and join paths to `project_root` only for file access. Each run gets a new instance.
2. Append a `Finding` with `report.add_finding()`. Use a stable rule ID, severity,
   localized message, relative path and one-based line number (zero if unknown).
   Add English and French messages in [AuditLocalizer](addons/release_audit/core/audit_localizer.gd).
3. Add the script to `CHECKS` in `audit_runner.gd`. Verify both a failing case and
   a valid case in `test_projects/`. No editor or CLI changes are required.

## Installation

Copy `addons/release_audit` into the target project's `addons/` directory, then
enable **Release Audit** from **Project Settings > Plugins**.

The **Release Audit** tab appears beside Output and Debugger in the bottom panel.
Select **Run Audit** to view findings.

## Command line

Run the same checks from the target project root:

```text
godot --headless --path . --script res://addons/release_audit/cli/run_audit.gd
```

Use `--format=json` for CI output:

```text
godot --headless --path . --script res://addons/release_audit/cli/run_audit.gd -- --format=json
```

The command exits with status `1` when an error-level finding exists.

The editor uses its configured Godot UI language. The CLI uses the current
locale by default and supports an explicit locale, for example `--locale=fr`.
Rule identifiers and JSON severity values remain stable English identifiers for
automation.

## Verification

The `test_projects/broken_paths` fixture contains a missing main scene and a
missing texture reference. Run it from that directory with the CLI command
above; it should produce two error-level findings.

From the same directory, run `godot --headless --path . --script res://check_callbacks.gd`
to verify that only the empty override in the indirect subclass is flagged.

Run `godot --headless --path . --script res://check_runtime_audit.gd` from the
same directory to verify inherited scene nodes, node types, required properties,
and invalid audit configuration. The fixtures are in `test_projects/runtime_cases`
and `test_projects/invalid_config`.

Run `godot --headless --path . res://check_literals.tscn` from the same directory
to verify missing and valid autoloads, script resource paths, input actions,
dynamic expressions, comments, and strings.

Run `godot --headless --editor --path . -- --test-editor-audit` from the same
directory to exercise the audit dock in the editor. The test exits after the
dock displays the fixture findings.

## Scope

Checks inspect project files without executing the audited scripts.
Resource loading, import-log analysis, runtime smoke
tests, model-material policies, and license policies should be added as
independent checks.
