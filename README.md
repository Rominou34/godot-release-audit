# Godot Release Audit

Godot Release Audit is an editor add-on and headless checker for release-blocking
resource issues in Godot 4 projects.

## Current checks

- Missing files referenced through `res://` paths in `.tscn`, `.tres`, and
  `.gdshader` files.
- Missing or invalid configured main scene.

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

## Scope

This first version intentionally checks only deterministic resource and project
configuration failures. Resource loading, import-log analysis, runtime smoke
tests, model-material policies, and license policies should be added as
independent checks.
