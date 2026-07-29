# Options Controls Remapping Design

## Scope

Update the existing options menu without redesigning it:

- Use 16 px text throughout the options menu.
- Move mouse sensitivity and invert vertical look from Controls to General.
- Let players replace keyboard/mouse and controller bindings independently.
- Persist accepted bindings and restore them with Restore Defaults.

## Input actions and defaults

Keep the existing movement and jump actions in the remapping list. Add these actions and defaults:

| Action | Keyboard/mouse | Controller |
| --- | --- | --- |
| Menu | Escape | Start |
| Select | Tab | Back/Select |
| Crouch | Left Ctrl | B |
| Sprint | Left Shift | Left Stick Click |
| Interact | E | X |
| Consumable | F | D-pad Up |
| Aim | Right Mouse Button | Left Trigger |
| Shoot | Left Mouse Button | Right Trigger |

The Controls page shows one row per action with separate keyboard/mouse and controller binding buttons. Activating a button starts capture for that device type. The next compatible pressed input replaces that action's binding for that device. Escape cancels capture rather than creating an unusable menu state.

## Data flow

Godot's native `InputMap` remains the runtime source of input. The existing settings service loads saved bindings into `InputMap`, saves accepted bindings, and restores project defaults. Opening Options snapshots settings and bindings; Back restores both snapshots, while Accept persists both.

The new gameplay actions are declared in `project.godot` with the defaults above. Existing player behavior remains unchanged unless it already consumes an action; this task provides the complete input map and remapping UI, not new crouch, sprint, combat, or interaction mechanics.

## Validation and failure handling

- Keyboard binding capture accepts keyboard and mouse-button events only.
- Controller binding capture accepts controller button and axis events only.
- Duplicate bindings are allowed because no conflict policy was requested.
- Unsupported or released events are ignored.
- Controller trigger bindings use axis direction and threshold data supported by `InputMap`.
- Existing settings files without binding data fall back to the project defaults.

## Verification

A small headless Godot test will verify default actions, replacement by device type, persistence round-tripping, and restore-default behavior. A headless scene load will check the updated options menu for parse/runtime errors.
