# Options Controls Remapping Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add persistent keyboard/mouse and controller remapping, move look settings to General, and make all options text 16 px.

**Architecture:** Keep Godot's `InputMap` as the runtime authority. Extend the existing `Settings` autoload to manage persisted bindings; keep capture and presentation in the existing options menu.

**Tech Stack:** Godot 4, GDScript, `InputMap`, `ConfigFile`, headless Godot checks.

## Global Constraints

- Use 16 px text throughout Options.
- Keep movement and jump remappable.
- Use the approved action defaults exactly.
- Replace keyboard/mouse and controller bindings independently.
- Escape cancels active capture; duplicate bindings are allowed.
- Do not implement gameplay mechanics for the new actions.
- Add no dependencies or speculative abstractions.

---

### Task 1: Persistent InputMap bindings

**Files:**
- Create: `tests/run_input_bindings_test.gd`
- Modify: `project.godot`
- Modify: `scenes/ui/settings_service.gd`

**Interfaces:**
- Produces: `Settings.get_bindings() -> Dictionary`
- Produces: `Settings.replace_binding(action: StringName, event: InputEvent, controller: bool) -> void`
- Produces: `Settings.restore_bindings(bindings: Dictionary) -> void`
- Extends: `save()`, `reload()`, and `reset_to_defaults()` to handle bindings.

- [ ] **Step 1: Write the failing headless test**

Create a `SceneTree` test that loads `settings_service.gd`, records project defaults, replaces the `shoot` keyboard input with `KEY_K`, checks that its controller event remains, saves and reloads, checks that `KEY_K` survived, then resets defaults and checks that left mouse returned. Helpers inspect real `InputMap.action_get_events()` results and call `quit(1)` on failure.

```gdscript
extends SceneTree

const SettingsService := preload("res://scenes/ui/settings_service.gd")

func _initialize() -> void:
	var settings := SettingsService.new()
	root.add_child(settings)
	await process_frame
	var defaults := settings.get_bindings()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	settings.replace_binding(&"shoot", key, false)
	check(has_key(KEY_K), "keyboard replacement failed")
	check(has_controller(), "controller binding was removed")
	settings.save()
	settings.restore_bindings(defaults)
	settings.reload()
	check(has_key(KEY_K), "binding did not reload")
	settings.reset_to_defaults()
	check(has_mouse(MOUSE_BUTTON_LEFT), "default was not restored")
	quit()
```

- [ ] **Step 2: Run test to verify RED**

Run `env XDG_DATA_HOME=/tmp/motus-binding-test-data XDG_CONFIG_HOME=/tmp/motus-binding-test-config godot --headless --path . --script res://tests/run_input_bindings_test.gd`.

Expected: failure because the binding methods and `shoot` action do not exist.

- [ ] **Step 3: Declare actions and defaults**

Extend `[input]` in `project.godot` with `menu`, `select`, `crouch`, `sprint`, `interact`, `consumable`, `aim`, and `shoot`. Use the approved physical keys/mouse buttons and Godot controller inputs for Start, Back, B, left-stick click, X, D-pad Up, left-trigger axis, and right-trigger axis. Add controller defaults to movement and jump.

- [ ] **Step 4: Add minimal persistence**

Cache project defaults before loading user settings. Serialize complete `InputEvent` values with native `var_to_str()` and deserialize with `str_to_var()`. Replace only events in the requested device family. Store binding arrays in a `bindings` config section, ignore malformed data, and restore cached defaults on reset.

- [ ] **Step 5: Run test to verify GREEN**

Run the Step 2 command. Expected: exit 0 without script errors.

- [ ] **Step 6: Commit**

```bash
git add project.godot scenes/ui/settings_service.gd tests/run_input_bindings_test.gd
git commit -m "feat: persist remappable input bindings"
```

---

### Task 2: Options remapping UI

**Files:**
- Modify: `scenes/ui/options_menu.gd`
- Modify: `scenes/ui/options_menu.tscn`
- Modify: `configs/settings.cfg`
- Modify: `components/actors/player_controller/player_controller.gd`
- Modify: `tests/run_input_bindings_test.gd`

**Interfaces:**
- Consumes the Task 1 `Settings` binding methods.
- Produces device-specific capture buttons for every mapped action.

- [ ] **Step 1: Extend the test for Back and Accept**

Instantiate `options_menu.tscn`, call `open()`, replace a binding, invoke Back, and assert the original event returned. Repeat with Accept and assert the replacement remains. This catches a missing binding snapshot in the existing options transaction.

- [ ] **Step 2: Run test to verify RED**

Run the Task 1 test command. Expected: failure because Options does not snapshot bindings.

- [ ] **Step 3: Move look settings and set 16 px text**

Move sensitivity, invert, and their labels under `GeneralPage`. Move their config keys and all reads from `controls` to `general`. Set a 16 px root theme override and change larger explicit options font overrides to 16.

- [ ] **Step 4: Add rows and capture**

Use one constant mapping action names to labels. Build a scrollable three-column list: action, keyboard/mouse button, controller button. Starting capture shows `PRESS INPUT`; `_unhandled_input()` accepts only a pressed event from the selected device family, calls `Settings.replace_binding()`, and refreshes labels via `InputEvent.as_text()`. Escape cancels capture.

Snapshot `Settings.get_bindings()` in `open()`. Back restores that snapshot, Accept saves it, and Restore Defaults resets and refreshes values and binding labels.

- [ ] **Step 5: Run focused checks**

Run the binding test command, then `timeout 10s godot --headless --path . --editor --quit`.

Expected: both exit 0 with no parse errors in changed files.

- [ ] **Step 6: Commit**

```bash
git add configs/settings.cfg components/actors/player_controller/player_controller.gd scenes/ui/options_menu.gd scenes/ui/options_menu.tscn tests/run_input_bindings_test.gd
git commit -m "feat: add options control remapping"
```

---

### Task 3: Final verification

**Files:** Verify only.

**Interfaces:** Consumes completed behavior and produces verification evidence.

- [ ] **Step 1: Run all checks**

Run the binding test, `timeout 10s godot --headless --path . --editor --quit`, `bash tests/run_enet_pair_smoke.sh`, and `git diff --check HEAD~2..HEAD`.

Expected: all commands exit 0 and the diff check prints nothing.

- [ ] **Step 2: Inspect the focused diff**

Run `git diff HEAD~2..HEAD -- project.godot configs/settings.cfg components/actors/player_controller/player_controller.gd scenes/ui/settings_service.gd scenes/ui/options_menu.gd scenes/ui/options_menu.tscn tests/run_input_bindings_test.gd` and confirm it contains only the approved behavior and preserves unrelated user changes.
