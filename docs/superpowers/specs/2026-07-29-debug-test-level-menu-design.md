# Debug Test-Level Menu Design

## Goal

Expose the existing test level from the start menu in editor and debug builds while keeping final release builds free of testing UI.

## Build detection

The main menu uses Godot's native `OS.is_debug_build()` check. This returns true in editor runs and exported debug builds, and false in release exports.

## Debug/editor behavior

- `TEST LEVEL` appears at the top of the menu and receives initial focus.
- `NEW GAME`, `LOAD GAME`, `MULTIPLAYER`, and `CREDITS` remain visible but are disabled.
- `OPTIONS` and `QUIT` remain enabled.
- Activating `TEST LEVEL` calls `get_tree().change_scene_to_file("res://scenes/test_scenes/test_level.tscn")`.

## Release behavior

- `TEST LEVEL` is hidden.
- `NEW GAME`, `LOAD GAME`, `MULTIPLAYER`, and `CREDITS` are enabled.
- `NEW GAME` receives initial focus.
- `OPTIONS` and `QUIT` remain enabled.

## Composition and input

The debug button is another instance of the existing `menu_button.tscn`, placed first in the current `MenuButtons` container. The main-menu script owns only build-dependent visibility/enabled state and scene navigation. Godot's native focus search skips hidden and disabled buttons, preserving keyboard and controller navigation.

## Verification

No test files will be created. Verification loads only `main_menu.tscn` in the available debug runtime and checks for menu-specific parse/resource errors. `test_level.tscn` and its broken scripts will not be opened, loaded directly, edited, or used for verification.
