# Godot Release Audit

Godot Release Audit is an editor add-on and headless checker for release-blocking
resource issues in Godot 4 projects.

## Current checks

- Missing files referenced through `res://` paths in `.tscn`, `.tres`, and
  `.gdshader` files.
- Missing or invalid configured main scene.
- `missing-super-callback` warns when a GDScript lifecycle, processing, or input
  callback overrides an inherited implementation without calling `super`.
  Review intentional overrides before changing them. The check scans top-level
  callbacks with single-line signatures and follows named classes and script paths.

## Check modules

The editor and CLI share [AuditRunner](addons/release_audit/core/audit_runner.gd).
It rejects roots without `project.godot` (`invalid-project-root`), walks the project
once, skips dot-prefixed entries, and runs each module in registration order.

| Module | Findings | Scope |
| --- | --- | --- |
| [Project configuration](addons/release_audit/checks/project_config_check.gd) | `invalid-project-config`, `broken-main-scene` (errors), `missing-main-scene` (warning) | Reads `application/run/main_scene` from `project.godot`. |
| [Resource paths](addons/release_audit/checks/resource_path_check.gd) | `unreadable-resource`, `broken-resource-path` (errors) | Scans text line by line. Reports the referring file and line. |
| [Inherited callbacks](addons/release_audit/checks/callback_check.gd) | `missing-super-callback` (warning) | Indexes `.gd` files first, then checks the nearest ancestor defining each callback. |

Path checks verify literal `res://` paths. They do not resolve `uid://` references
or validate resource contents. The callback check ignores empty parent methods
and accepts `super(...)` or `super.method(...)` inside the override. It cannot
determine whether the call executes on every code path.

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

## Scope

Checks inspect project files without executing the audited scripts.
Resource loading, import-log analysis, runtime smoke
tests, model-material policies, and license policies should be added as
independent checks.
