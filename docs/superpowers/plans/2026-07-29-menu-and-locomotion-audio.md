# Menu and Locomotion Audio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Restrict menu music to the main-menu scene and add concrete footsteps, jump, and landing sounds derived from locomotion state.

**Architecture:** The existing menu-music autoload gates itself from `SceneTree.scene_changed`. The existing player `SoundsComponent` receives one script and three spatial audio children; it observes replicated locomotion state and velocity without changing movement or networking.

**Tech Stack:** Godot 4.7, GDScript, `AudioStreamPlayer`, `AudioStreamPlayer3D`

## Global Constraints

- Use the existing `MenuMusic` autoload and `PlayerController/Components/SoundsComponent` node.
- Use concrete footsteps only.
- Defer animation-event timing and surface detection.
- Add no networking RPCs or replicated properties.
- Do not run automated or manual tests.
- Do not commit or push.
- Preserve unrelated dirty-worktree changes.

---

### Task 1: Gate menu music by active scene

**Files:**
- Modify: `scenes/ui/menu_music.gd`

**Interfaces:**
- Consumes: `SceneTree.scene_changed(current_scene: Node)`
- Produces: music playback only for `res://scenes/ui/main_menu.tscn`

- [ ] **Step 1: Observe scene changes**

In `_ready()`, connect `get_tree().scene_changed` to `_sync_scene` and defer one initial synchronization because an autoload may become ready before `current_scene` exists.

- [ ] **Step 2: Synchronize playback**

```gdscript
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

func _sync_scene(scene: Node = get_tree().current_scene) -> void:
	if scene and scene.scene_file_path == MAIN_MENU:
		if not playing:
			play()
	else:
		stop()
```

Retain `_on_finished()` for looping while playback is active.

- [ ] **Step 3: Static inspection**

Run: `rg -n "scene_changed|MAIN_MENU|play\(|stop\(" scenes/ui/menu_music.gd`

Expected: playback is gated by exactly one main-menu path.

### Task 2: Add state-observing player sounds

**Files:**
- Create: `components/audio/player_sounds_component.gd`

**Interfaces:**
- Consumes: `LocomotionStateMachine.current_state_name`
- Consumes: `PlayerController.velocity`
- Consumes: child players `%Footsteps`, `%Jump`, `%Landing`

- [ ] **Step 1: Define existing concrete assets and cadence**

Preload the five Kenney `footstep_concrete_000.ogg` through `footstep_concrete_004.ogg` variants. Define state cadence for `Crouch`, `Walk`, `Run`, and `Sprint`, with intervals `0.60`, `0.50`, `0.36`, and `0.27` seconds.

- [ ] **Step 2: Observe state changes once per frame**

Export typed `player` and `state_machine` references. Cache the previous state. On state change:

- Play `%Jump` when entering `Jump`.
- Play `%Landing` when leaving `Jump` or `Fall` for a grounded state.
- Reset elapsed footstep time when leaving moving grounded states.

- [ ] **Step 3: Schedule footsteps without a Timer node**

Accumulate `delta` only in `Walk`, `Run`, `Sprint`, or `Crouch` with non-zero horizontal velocity. When elapsed time reaches the state's cadence, select a random concrete clip excluding the immediately previous index, assign it to `%Footsteps.stream`, and play.

Do not play a footstep immediately on state entry; wait for one cadence interval.

- [ ] **Step 4: Static inspection**

Run: `rg -n "footstep_concrete|Jump|Landing|current_state_name|velocity|AudioStreamPlayer3D" components/audio/player_sounds_component.gd`

Expected: audio is derived entirely from replicated player presentation state and no `Input` or RPC call appears.

### Task 3: Wire the existing player sound node

**Files:**
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Produces: existing `Components/SoundsComponent` with the sound script
- Produces: `Footsteps`, `Jump`, and `Landing` `AudioStreamPlayer3D` children on `Effects`

- [ ] **Step 1: Add external resources**

Reference:

- `res://components/audio/player_sounds_component.gd`
- `res://sound/gamemaster_audio/voice_male_b_effort_jump_02.wav`
- `res://sound/kenney_impact-sounds/Audio/impactSoft_medium_000.ogg`

- [ ] **Step 2: Configure the existing component**

Attach the script to `Components/SoundsComponent` and set:

```text
player = ../..
state_machine = ../../LocomotionStateMachine
```

- [ ] **Step 3: Add only the three audio children**

Create `Footsteps`, `Jump`, and `Landing` beneath `Components/SoundsComponent`. Set `unique_name_in_owner = true`, `bus = &"Effects"`, and sensible `max_distance` values. Assign jump and landing streams in the scene; footsteps choose streams in code.

- [ ] **Step 4: Final static review**

Run: `git diff --check && rg -n "SoundsComponent|Footsteps|Jump|Landing|bus = &\"Effects\"" components/actors/player_controller/player_controller.tscn components/audio/player_sounds_component.gd && git status --short`

Expected: no whitespace errors; the existing node is reused; all audio nodes use `Effects`; changes remain uncommitted.
