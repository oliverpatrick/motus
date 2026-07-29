# Menu and Locomotion Audio Design

## Goal

Stop main-menu music outside the main menu and add concrete footsteps, jump, and landing sounds for local and networked players.

## Menu Music

`MenuMusic` remains an autoload so settings and return-to-menu behavior stay simple. Its script listens to `SceneTree.scene_changed` and synchronizes playback from the active scene path:

- Play while `current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn"`.
- Stop immediately for every other scene.
- Restart when returning to the main menu.
- Keep the existing loop-on-finished behavior.

## Player Sound Component

Create `components/audio/player_sounds_component.gd` and attach it to the existing `PlayerController/Components/SoundsComponent` node. Do not add another component container.

Add three `AudioStreamPlayer3D` children to that node:

- `Footsteps`
- `Jump`
- `Landing`

All three use the existing `Effects` audio bus. Spatial players allow remote players to be heard at their replicated locations.

## State Observation

The sound component references the existing `LocomotionStateMachine` and observes its replicated `current_state_name`. It does not read input or advance locomotion.

- Play jump once when the state changes to `Jump`.
- Play landing once when `Jump` or `Fall` changes to `Idle`, `Walk`, `Run`, `Sprint`, or `Crouch`.
- Play footsteps only while grounded in `Walk`, `Run`, `Sprint`, or moving `Crouch`.
- Reset footstep timing when leaving a moving grounded state.

This works for the owning client and remote players because state name, velocity, and transform are already replicated.

## Footstep Timing

Use elapsed time in the component rather than adding a Timer node. Cadence is state-based:

- Crouch: 0.60 seconds
- Walk: 0.50 seconds
- Run: 0.36 seconds
- Sprint: 0.27 seconds

Moving crouch is detected from replicated horizontal velocity. A footstep selects randomly from the existing concrete footstep assets and avoids immediately repeating the previous clip.

## Sound Assets

- Footsteps: existing concrete footstep variants under `sound/kenney_impact-sounds/Audio/`.
- Jump: existing `sound/gamemaster_audio/voice_male_b_effort_jump_02.wav`.
- Landing: existing `sound/kenney_impact-sounds/Audio/impactSoft_medium_000.ogg`.

No new audio files are required.

## Networking

No sound RPCs or additional replicated properties are added. Each peer derives sound playback from the already replicated locomotion state and movement. Audio playback itself remains local presentation state.

## Deferred Scope

Animation-event footstep synchronization and surface-aware concrete/grass/wood/carpet/snow selection are deferred. Animation events should replace cadence timing when the locomotion AnimationTree is finalized.

## Verification Constraint

No automated or manual test commands will run. Verification is limited to static scene-path, node-reference, audio-bus, asset-path, and diff inspection. Changes remain uncommitted and unpushed for the project owner.
