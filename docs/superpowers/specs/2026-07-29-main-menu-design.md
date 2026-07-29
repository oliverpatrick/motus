# Main Menu Design

## Goal

Recreate the supplied menu's black-and-yellow visual character for Motus using responsive native Godot controls. The menu must work with keyboard and controller input and remain easy to compose into the rest of the project.

## Layout and appearance

- A full-screen, plain near-black background.
- A large `MOTUS` title centered above the menu.
- A centered vertical list containing, in order: New Game, Load Game, Multiplayer, Options, Credits.
- The focused button uses a yellow gradient selection bar with high-contrast dark text. Unfocused buttons remain visually quiet against the black background.
- The existing version label remains at the bottom right.
- The existing online-status label remains at the bottom left.
- Anchors and containers, rather than fixed screen coordinates, keep the layout usable across aspect ratios.

## Composition

All UI scenes and their relevant scripts live in `res://scenes/ui/`.

- `main_menu.tscn`: composes the background, title, button instances, and status labels.
- `main_menu.gd`: gives initial focus and exposes each menu choice as a signal. It also provides simple setters for version and online-status text.
- `menu_button.tscn`: reusable button presentation and yellow focus style.

No separate button script is needed: Godot's native `Button`, focus states, theme overrides, and focus navigation already provide the required behavior.

## Input behavior

- Keyboard: Up/Down or W/S moves focus; Enter or Space activates the focused option.
- Controller: D-pad or left stick moves focus; the standard accept action activates the focused option.
- Mouse remains supported by the native button controls.
- New Game receives focus when the menu opens, so controller and keyboard users never need a pointer.
- Focus wraps from the last item to the first and from the first to the last.

## Actions and integration

Each button emits a distinct signal from `main_menu.gd`: `new_game_requested`, `load_game_requested`, `multiplayer_requested`, `options_requested`, or `credits_requested`. Destination scenes are outside this change, so the menu does not guess at navigation paths that do not yet exist.

The version and online-status labels keep safe placeholder defaults. Their setters allow the relevant project systems to update them without coupling the menu to networking or release-version implementations.

## Verification

- Load the scene headlessly to catch resource, parse, and node-path errors.
- Run a small scene-level check confirming the five button labels, initial focus setup, focus loop, and preserved status labels.
- Visually inspect the rendered menu at the project viewport size if the available Godot runtime supports image capture.

## Scope

This change does not create save/load logic, multiplayer screens, settings screens, credits content, transitions, animation, sound, or a generated background. Those belong in separate composed scenes when their behavior is defined.
