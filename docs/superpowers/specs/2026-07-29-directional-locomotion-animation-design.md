# Directional Locomotion Animation Design

## Goal

Animate idle, walking, running, crouching, and sprinting with the existing directional animation resources and smooth `AnimationTree` blending.

## Scene Structure

Add these nodes to the existing player scene:

```text
PlayerController
├── CharacterMesh
│   ├── AnimationPlayer
│   └── AnimationTree
└── Components
    └── AnimationComponent
```

`AnimationComponent` uses `components/animation/player_animation_component.gd`. No separate animation scene or additional state machine is introduced.

## Animation Library

The `AnimationPlayer` library exposes these existing resources with stable names:

- `Idle`
- `Jog_Fwd`, `Jog_Fwd_L`, `Jog_Fwd_R`
- `Jog_Bwd`, `Jog_Bwd_L`, `Jog_Bwd_R`
- `Jog_Left`, `Jog_Right`
- `Crouch_Idle`
- `Crouch_Fwd`, `Crouch_Fwd_L`, `Crouch_Fwd_R`
- `Crouch_Bwd`, `Crouch_Bwd_L`, `Crouch_Bwd_R`
- `Crouch_Left`, `Crouch_Right`
- `Sprint`

Walk reuses the directional Jog animations at reduced playback speed because no directional walking set exists.

## AnimationTree

The root is an `AnimationNodeStateMachine` with four states:

- `Idle`: `Idle` animation.
- `Locomotion`: eight-direction Jog `AnimationNodeBlendSpace2D` wrapped in an `AnimationNodeTimeScale`.
- `Crouch`: nine-point `AnimationNodeBlendSpace2D` with `Crouch_Idle` at the center and eight directional crouch animations around it.
- `Sprint`: forward `Sprint` animation.

State transitions use short crossfades. `AnimationComponent` drives state travel directly from `LocomotionStateMachine.current_state_name`:

- `Idle` -> `Idle`
- `Walk` -> `Locomotion`, tree speed `0.65`
- `Run` -> `Locomotion`, tree speed `1.0`
- `Crouch` -> `Crouch`, tree speed `1.0`
- `Sprint` -> `Sprint`, tree speed `1.0`
- `Jump` and `Fall` retain the last grounded pose until the later airborne-animation phase.

## Directional Blend Coordinates

The component transforms replicated world velocity into player-local space, discards Y, normalizes it, and maps local forward to positive blend-space Y:

```gdscript
var local_velocity := player.global_basis.inverse() * player.velocity
var blend := Vector2(local_velocity.x, -local_velocity.z).normalized()
```

Blend points are:

```text
(-0.707,  0.707) Fwd_L   (0,  1) Fwd   (0.707,  0.707) Fwd_R
(-1,      0)      Left                    (1,      0)      Right
(-0.707, -0.707) Bwd_L   (0, -1) Bwd   (0.707, -0.707) Bwd_R
```

Both Jog and Crouch blend spaces use the same directional coordinates. Crouch adds `Crouch_Idle` at `(0, 0)`.

## Component Behaviour

`PlayerAnimationComponent` exports typed references to the player, locomotion state machine, and animation tree. Every render frame it:

1. Reads the replicated locomotion state and velocity.
2. Chooses the matching AnimationTree state.
3. Updates the Jog and Crouch blend positions.
4. Sets `parameters/Locomotion/TimeScale/scale` to `0.65` only for Walk and `1.0` otherwise.
5. Avoids calling `travel()` when the requested tree state has not changed.

## Networking

Animation playback is presentation-only and is not replicated. Every peer derives it from the already replicated player transform, velocity, and locomotion state. Remote players therefore use the same blend logic without receiving input or running movement physics.

## Deferred Scope

Jump start, airborne loops, landing animations, upper/lower torso layering, aiming overlays, animation-driven footsteps, root motion, and animation synchronization timestamps are deferred.

## Verification Constraint

No automated or manual test commands will run. Verification is limited to static animation-resource paths, AnimationTree parameter paths, node references, state mappings, scene structure, and diff inspection. Changes remain uncommitted and unpushed.
