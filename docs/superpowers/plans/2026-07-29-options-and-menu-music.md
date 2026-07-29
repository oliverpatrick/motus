# Options Menu and Persistent Music Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a functional four-tab options screen, persistent saved settings, and looping menu music that survives scene changes.

**Architecture:** A small autoloaded settings scene owns validation, application, and persistence; the options scene only presents and edits those values. A separate autoloaded `AudioStreamPlayer` owns the supplied MP3, while the main menu composes the options scene and switches focus between the two interfaces.

**Tech Stack:** Godot 4.7, GDScript, ConfigFile, native Control nodes, AudioStreamPlayer

## Global Constraints

- Project-owned configuration lives under `res://configs/`.
- Runtime settings save to `user://settings.cfg`.
- UI scenes and their relevant scripts live under `res://scenes/ui/`.
- Use `res://sound/main_menu.mp3`; add no dependencies or generated artwork.
- Support keyboard, controller, and mouse input.
- Create no test files.
- Do not alter unrelated project errors or systems.

---

### Task 1: Settings configuration and service

**Files:**
- Create: `configs/settings.cfg`
- Create: `configs/default_bus_layout.tres`
- Create: `scenes/ui/settings_service.tscn`
- Create: `scenes/ui/settings_service.gd`
- Modify: `project.godot`

**Interfaces:**
- Produces autoload: `Settings`.
- Produces: `get_value(section: String, key: String) -> Variant`, `set_value(section: String, key: String, value: Variant) -> void`, `apply() -> void`, `save() -> void`, `reload() -> void`, and `reset_to_defaults() -> void`.

- [ ] **Step 1: Add project-owned defaults**

Create `configs/settings.cfg` with exact sections and values:

```ini
[general]
field_of_view=75.0
max_fps=120

[display]
window_mode="windowed"
resolution=Vector2i(1152, 648)
vsync=true

[sound]
master_volume=1.0
music_volume=0.7
effects_volume=1.0

[controls]
mouse_sensitivity=0.01
invert_y=false
```

- [ ] **Step 2: Add the audio-bus configuration**

Create `configs/default_bus_layout.tres` with Master at index 0 and child buses Music and Effects sending to Master. Point `audio/default_bus_layout` in `project.godot` to this resource.

- [ ] **Step 3: Implement the settings service**

Create a root `Node` scene using `settings_service.gd`. The script loads `res://configs/settings.cfg`, overlays `user://settings.cfg` when present, and stores values in a `ConfigFile`. Use these exact public methods:

```gdscript
func get_value(section: String, key: String) -> Variant
func set_value(section: String, key: String, value: Variant) -> void
func apply() -> void
func save() -> void
func reload() -> void
func reset_to_defaults() -> void
```

Clamp FOV to 60–110, FPS to 30–240, volumes to 0–1, and sensitivity to 0.001–0.1. Restrict resolutions to `Vector2i(1280, 720)`, `Vector2i(1600, 900)`, `Vector2i(1920, 1080)`, and the project default `Vector2i(1152, 648)`. Restrict window mode to `windowed`, `borderless`, or `fullscreen`.

`apply()` must set `Engine.max_fps`, `DisplayServer.window_set_mode`, `DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, ...)`, `DisplayServer.window_set_size`, `DisplayServer.window_set_vsync_mode`, and the Master/Music/Effects bus volumes using `linear_to_db(maxf(value, 0.0001))`.

`save()` writes the current validated values to `user://settings.cfg`. `reload()` rebuilds values from defaults plus saved overrides and applies them. `reset_to_defaults()` reloads only `res://configs/settings.cfg` and applies it without saving.

- [ ] **Step 4: Register and verify the service**

Register `Settings="*res://scenes/ui/settings_service.tscn"` in `project.godot`. Run the project headlessly for two frames and confirm there are no new errors referencing `settings_service`, `settings.cfg`, or `default_bus_layout.tres`.

---

### Task 2: Persistent menu music

**Files:**
- Create: `scenes/ui/menu_music.tscn`
- Create: `scenes/ui/menu_music.gd`
- Modify: `project.godot`

**Interfaces:**
- Produces autoload: `MenuMusic`.
- Consumes: `res://sound/main_menu.mp3` and the Music audio bus.

- [ ] **Step 1: Build the persistent player**

Create an `AudioStreamPlayer` root scene with the supplied MP3 assigned, `bus = "Music"`, and `autoplay = true`. Attach `menu_music.gd` and connect `finished` to:

```gdscript
func _on_finished() -> void:
	play()
```

This explicit replay avoids depending on MP3 import-loop metadata.

- [ ] **Step 2: Register and verify music loading**

Register `MenuMusic="*res://scenes/ui/menu_music.tscn"` after Settings in `project.godot`. Run the project headlessly for two frames and confirm there are no new errors referencing `menu_music`, `main_menu.mp3`, or the Music bus.

---

### Task 3: Functional options scene

**Files:**
- Create: `scenes/ui/options_menu.tscn`
- Create: `scenes/ui/options_menu.gd`

**Interfaces:**
- Consumes: the `Settings` autoload methods from Task 1.
- Produces: signal `closed()` and method `open() -> void`.

- [ ] **Step 1: Compose the reference-inspired layout**

Build one full-rect `Control` scene with a translucent black background and centered panel. Compose:

```text
OptionsMenu
├── Dimmer
└── Layout
    ├── Title ("OPTIONS")
    ├── Tabs (TabBar: GENERAL, DISPLAY, SOUND, CONTROLS)
    ├── Pages (one visible VBoxContainer per tab)
    │   ├── General: FOV SpinBox, Max FPS SpinBox
    │   ├── Display: Window Mode OptionButton, Resolution OptionButton, VSync CheckButton
    │   ├── Sound: Master HSlider, Music HSlider, Effects HSlider
    │   └── Controls: Mouse Sensitivity HSlider, Invert Y CheckButton
    └── Actions: Accept, Restore Defaults, Back
```

Use native containers and the existing black/yellow palette. Make the active tab and focused controls yellow; use readable off-white labels and grey value fields. Set explicit focus neighbors so each page wraps vertically and the action row remains reachable.

- [ ] **Step 2: Bind controls to settings**

Implement `open()` to snapshot all current values, synchronize every control, show the scene, select General, and focus its first control. Connect each control change to `Settings.set_value(...)` followed by `Settings.apply()` for immediate preview.

Populate Window Mode with Windowed/Borderless/Fullscreen and Resolution with 1152×648, 1280×720, 1600×900, and 1920×1080. Use 1-degree FOV steps, 10-FPS steps, 0–100 volume sliders, and 0.001 sensitivity steps.

- [ ] **Step 3: Implement tab and action behavior**

Switch visible page on `TabBar.tab_changed`. In `_unhandled_input`, handle `InputEventJoypadButton` indices `JOY_BUTTON_LEFT_SHOULDER` and `JOY_BUTTON_RIGHT_SHOULDER` for tab switching, W/S like the main menu, and `ui_cancel` as Back. Left/Right changes tabs while the TabBar owns focus.

Accept calls `Settings.save()` then emits `closed`. Restore Defaults calls `Settings.reset_to_defaults()` and resynchronizes controls. Back restores the opening snapshot through `Settings.set_value`, calls `Settings.apply()`, then emits `closed` without saving.

- [ ] **Step 4: Verify scene loading**

Load `options_menu.tscn` headlessly for two frames. Confirm there are no new parse, resource, signal, focus-path, or missing-node errors attributed to the options scene.

---

### Task 4: Main-menu and player integration

**Files:**
- Modify: `scenes/ui/main_menu.tscn`
- Modify: `scenes/ui/main_menu.gd`
- Modify: `components/actors/player_controller/player_controller.gd`

**Interfaces:**
- Consumes: `options_menu.tscn`, `OptionsMenu.open()`, `OptionsMenu.closed`, and the `Settings` autoload.
- Preserves: existing main-menu action signals and status setters.

- [ ] **Step 1: Compose options into the main menu**

Instance `options_menu.tscn` as a hidden full-rect child named `OptionsMenu`. Keep the existing user-added `PanelContainer`/`MarginContainer` hierarchy intact.

- [ ] **Step 2: Wire Options and Back**

In `_on_options_pressed()`, keep `options_requested.emit()`, hide the main `Center`, `VersionLabel`, and `OnlineStatus`, then call `%OptionsMenu.open()`. Connect `OptionsMenu.closed` to show those three controls, hide OptionsMenu, and defer focus back to `%Options`.

- [ ] **Step 3: Apply gameplay-facing settings**

In the player controller `_ready()`, set `camera.fov` from General/field_of_view and `look_sensitivity` from Controls/mouse_sensitivity. Store Controls/invert_y in a boolean. In mouse-look handling, multiply vertical input by `-1.0` when inverted and `1.0` otherwise while preserving the existing tilt clamp.

- [ ] **Step 4: Final verification**

Run the main menu and player scenes headlessly and inspect output for new errors referencing the changed files. When a display renderer is available, preview the main menu, open Options with keyboard/controller, traverse every tab, change one value per tab, verify Defaults/Back/Accept, and confirm the MP3 continues while changing scenes.
