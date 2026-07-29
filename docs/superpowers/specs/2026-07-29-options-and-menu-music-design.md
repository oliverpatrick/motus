# Options Menu and Persistent Music Design

## Goal

Add a functional, controller-friendly options interface inspired by the supplied Saints Row 2 reference and play the supplied main-menu MP3 continuously across scene changes.

## Visual design

The options screen uses the existing near-black and yellow Motus style. A translucent black panel contains four top tabs: General, Display, Sound, and Controls. Setting labels appear on the left, their interactive values on the right, and the focused tab or setting uses the existing yellow selection treatment. Accept, Restore Defaults, and Back hints sit along the bottom.

The layout uses native Godot containers and controls so it remains responsive and works with keyboard, controller, and mouse input. It does not copy the reference image into the game or reproduce its background gameplay screenshot.

## Composition

- `res://scenes/ui/options_menu.tscn` and `options_menu.gd` own tab navigation, control bindings, Accept, Defaults, and Back behavior.
- The existing `main_menu.tscn` composes an initially hidden options-menu instance. Selecting Options hides the main content and shows options; Back restores the main menu and returns focus to Options.
- Small setting controls remain inside the options scene. Four separate tab scenes would add wrappers without independent behavior.
- UI scripts remain beside their relevant scenes in `res://scenes/ui/`.
- `res://configs/` stores project-owned configuration defaults and audio-bus configuration.
- User changes save to `user://settings.cfg`, because exported project resources are read-only.

## Functional settings

- General: field of view and maximum FPS.
- Display: window mode, resolution, and VSync.
- Sound: master, music, and effects volume.
- Controls: mouse sensitivity and invert vertical look.

Changes preview immediately where safe. Accept persists all values. Restore Defaults reapplies the defaults from `res://configs/` and updates the visible controls. Back discards unapplied edits by reloading the last saved values.

The player controller reads field of view, mouse sensitivity, and vertical-look inversion from the shared settings service when it becomes ready.

## Settings service

A settings service scene/script under `res://scenes/ui/` is registered as an autoload. It loads defaults from `res://configs/settings.cfg`, overlays saved values from `user://settings.cfg`, validates supported ranges/options, applies display/audio/runtime settings, and exposes the current values to the options screen and player controller.

The supported defaults are:

- FOV: 75 degrees
- Maximum FPS: 120
- Window mode: windowed
- Resolution: 1152×648
- VSync: enabled
- Master volume: 100%
- Music volume: 70%
- Effects volume: 100%
- Mouse sensitivity: the controller's existing `0.01`
- Invert vertical look: disabled

## Persistent music

`res://scenes/ui/menu_music.tscn` and `menu_music.gd` form a small autoload containing an `AudioStreamPlayer` assigned to `res://sound/main_menu.mp3`. It starts once, loops by replaying on `finished`, uses the Music audio bus, and is not recreated during scene changes.

`res://configs/default_bus_layout.tres` defines Master, Music, and Effects buses. The project points to this layout so music volume is independent from effects volume.

## Input behavior

- Left/Right or controller shoulder buttons switch tabs.
- Up/Down, W/S, or controller D-pad/stick moves between settings.
- Left/Right adjusts enumerated values and sliders; accept activates buttons and toggles.
- Escape or controller cancel returns to the main menu.
- Mouse interaction remains native.

## Error handling

Missing or malformed user settings fall back to validated project defaults. Unsupported resolutions or window modes use the nearest defined option. Audio values are clamped before conversion to decibels. Missing music fails silently rather than blocking the menu.

## Verification

No test files will be created. Verification consists of loading the affected scenes headlessly, checking for new parse/resource errors, and visually previewing the menu when a display renderer is available. Existing unrelated project errors are reported separately.

## Scope

This change does not add key rebinding, localization, advanced graphics quality controls, transitions, or menu sound effects.
