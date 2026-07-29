# Client-Authoritative Locomotion Design

## Goal

Add node-per-state locomotion for idle, walk, run, sprint, crouch, jump, and fall while keeping each player client-authoritative in multiplayer.

## Reference Pattern

The design adapts the input-package and node-per-state flow from the Episode 6 branch of [Godot Universal Controller Tutorial](https://github.com/Gab-ani/Godot_Universal-Controller-tutorial/tree/Epidode-6-split-torso-and-cleanup). Its combat, resource-cost, animation-timing, combo, and landing-state machinery is intentionally excluded.

## File Structure

```text
components/
├── movement/
│   └── movement_component.gd
└── actors/
    └── player_controller/
        ├── player_controller.gd
        ├── input/
        │   ├── input_component.gd
        │   └── input_resource.gd
        └── state_machine/
            ├── locomotion_state_machine.gd
            ├── locomotion_state.gd
            └── states/
                ├── idle_state.gd
                ├── walk_state.gd
                ├── run_state.gd
                ├── sprint_state.gd
                ├── crouch_state.gd
                ├── jump_state.gd
                └── fall_state.gd
```

No new scene nodes are required. The existing `Components/MovementComponent`, `LocomotionStateMachine`, and state child nodes in `player_controller.tscn` receive the new scripts. Missing state child nodes are added only for the requested states.

## Responsibilities

### InputComponent

`InputComponent` gathers local input into `InputResource`. It runs only through the owning player's physics loop. The resource contains movement direction plus boolean jump, sprint, and crouch intent; it does not select locomotion states.

Walking is selected from analog magnitude below a configurable threshold. Keyboard input has full magnitude and therefore selects run. Sprint requires non-zero movement and the sprint action.

### MovementComponent

`MovementComponent` owns shared movement mechanics and tuning: walk, run, sprint, crouch speeds, acceleration, deceleration, jump velocity, gravity, analog walk threshold, and crouching state. It converts input into camera/body-relative horizontal velocity, applies gravity, changes crouch height, and calls `move_and_slide()` once per physics frame.

The component operates on its exported `CharacterBody3D` and collision shape. It does not read `Input`, choose states, or perform networking.

### LocomotionStateMachine

The state machine owns the current `LocomotionState`, resolves named state children once, calls exit/enter hooks during transitions, and updates exactly one state per physics frame. It exposes the current state name for replication and remote presentation.

### LocomotionState

The base state stores references to the player, movement component, and state machine. It provides enter, exit, and physics-update hooks. Shared mechanics stay in `MovementComponent`; concrete states contain only transition rules and the speed/movement operation appropriate to that state.

## State Behaviour

- `Idle`: decelerates horizontal movement; transitions to walk/run/sprint from input, crouch from crouch intent, fall when no longer grounded, or jump on a fresh grounded jump press.
- `Walk`: uses walk speed while analog magnitude remains below the walk threshold; transitions according to magnitude and actions.
- `Run`: uses run speed for full analog or keyboard movement; transitions to sprint while sprint is held.
- `Sprint`: uses sprint speed while moving and sprint is held.
- `Crouch`: remains crouched and uses crouch speed when moving; handles both crouch idle and crouch movement to avoid duplicate states. Crouch toggles on a fresh press and cannot exit where standing clearance is blocked.
- `Jump`: applies jump velocity once on entry, preserves horizontal control, and transitions to fall when vertical velocity is non-positive.
- `Fall`: applies gravity and air control, then selects the appropriate grounded state on landing.

Grounded states share the same transition selection helper so idle/walk/run/sprint/crouch thresholds are defined once.

## Networking

The owning client is authoritative for its player:

1. `PlayerController` enables input gathering, state updates, movement physics, camera, and HUD only when `is_multiplayer_authority()` is true.
2. The owner produces transform, velocity, crouch status, and current state.
3. `MultiplayerSynchronizer` replicates those properties from the owning peer to other peers.
4. Remote player instances do not gather local input, advance locomotion states, apply gravity, or call `move_and_slide()`.

This is intentionally client-authoritative with no server reconciliation, prediction, rollback, or anti-cheat validation.

## Scene Integration

`player_controller.gd` remains the single physics entry point: gather the owner's `InputResource`, pass it to `LocomotionStateMachine.update(input, delta)`, and do nothing for remote players. Existing camera authority behavior remains unchanged.

The existing capsule collision shape is exported to `MovementComponent`. Crouching changes its height and vertical position while keeping the player's feet planted. Standing checks use a shape query before restoring full height.

## Error Handling

Required scene references are typed exports. The state machine reports a clear error if its initial state or a requested transition is missing. Invalid transitions retain the current state rather than disabling movement.

## Verification Constraint

Per project-owner instruction, no automated or manual test commands will be run. Verification is limited to static inspection of scene paths, typed references, transition names, replication configuration, and the final diff.

## Deferred Scope

AnimationTree integration, stamina costs, landing states, slopes beyond Godot's native `CharacterBody3D` behavior, network prediction/reconciliation, and server-side movement validation are deferred until explicitly requested.
