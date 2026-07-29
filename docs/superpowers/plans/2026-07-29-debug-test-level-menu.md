# Debug Test-Level Menu Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show a test-level launcher and disable unfinished actions in editor/debug builds while preserving the normal release menu.

**Architecture:** The existing main-menu scene always composes the reusable test-level button. `main_menu.gd` uses `OS.is_debug_build()` once during startup to configure visibility, disabled states, focus order, and initial focus; the button loads the existing scene only when explicitly activated.

**Tech Stack:** Godot 4.7, GDScript, native Button focus navigation

## Global Constraints

- Modify only `res://scenes/ui/main_menu.tscn` and `res://scenes/ui/main_menu.gd`.
- Do not open, load directly, edit, or verify `res://scenes/test_scenes/test_level.tscn`.
- Create no test files.
- Preserve the current Options, Quit, status-label, music, and options-menu behavior.

---

### Task 1: Build-dependent start menu

**Files:**
- Modify: `scenes/ui/main_menu.tscn`
- Modify: `scenes/ui/main_menu.gd`

**Interfaces:**
- Consumes: `OS.is_debug_build()` and `res://scenes/test_scenes/test_level.tscn` as a navigation path string.
- Produces: debug/editor and release menu states defined below.

- [ ] **Step 1: Compose the test-level button**

Instance `menu_button.tscn` as the first child of `MenuButtons`, name it `TestLevel`, mark it unique in owner, set `text = "TEST LEVEL"`, and connect `pressed` to `_on_test_level_pressed`.

- [ ] **Step 2: Configure build-dependent state**

Add `_configure_build_menu()` and call it from `_ready()` after connecting the options screen. Use:

```gdscript
var debug_build := OS.is_debug_build()
%TestLevel.visible = debug_build
for button: Button in [%NewGame, %LoadGame, %Multiplayer, %Credits]:
	button.disabled = debug_build

var active_buttons: Array[Button]
if debug_build:
	active_buttons = [%TestLevel, %Options, %Quit]
else:
	active_buttons = [%NewGame, %LoadGame, %Multiplayer, %Options, %Credits, %Quit]
_link_focus(active_buttons)
active_buttons[0].grab_focus.call_deferred()
```

Remove the unconditional `%NewGame.grab_focus.call_deferred()` call.

- [ ] **Step 3: Link only active focus targets**

Implement the minimal wraparound helper so keyboard/controller focus never targets hidden or disabled buttons:

```gdscript
func _link_focus(buttons: Array[Button]) -> void:
	for index in buttons.size():
		var button := buttons[index]
		button.focus_neighbor_top = button.get_path_to(buttons[wrapi(index - 1, 0, buttons.size())])
		button.focus_neighbor_bottom = button.get_path_to(buttons[wrapi(index + 1, 0, buttons.size())])
```

- [ ] **Step 4: Add test-level navigation**

Implement only:

```gdscript
func _on_test_level_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/test_scenes/test_level.tscn")
```

Do not preload the scene, because preloading would parse its known-broken scripts during main-menu startup.

- [ ] **Step 5: Verify the main menu only**

Run:

```bash
godot --headless --path . res://scenes/ui/main_menu.tscn --quit-after 3
```

Expected: exit code 0 with no new errors attributed to `main_menu.gd` or `main_menu.tscn`. Do not activate Test Level during verification.
