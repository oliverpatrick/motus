# Directional Locomotion Animation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add smooth eight-direction Jog and Crouch animation blending plus Idle and Sprint playback to the existing player.

**Architecture:** An `AnimationLibrary` collects existing animation resources. An `AnimationPlayer` and state-machine `AnimationTree` live under `CharacterMesh`; the existing player `Components` node receives one presentation-only `AnimationComponent` that drives state and blend parameters from replicated locomotion state and velocity.

**Tech Stack:** Godot 4.7, GDScript, `AnimationPlayer`, `AnimationTree`, `AnimationNodeStateMachine`, `AnimationNodeBlendSpace2D`

## Global Constraints

- Use `AnimationTree`, not discrete `AnimationPlayer.play()` selection.
- Slow directional Jog animations to `0.65` for Walk.
- Derive animation from replicated state and velocity; do not replicate animation properties or input.
- Reuse existing resources under `assets/animations/`.
- Defer jump/fall/landing, torso layering, root motion, and animation-event footsteps.
- Do not run automated or manual tests.
- Do not commit or push.
- Preserve all existing dirty-worktree changes.

---

### Task 1: Build the locomotion animation library

**Files:**
- Create: `components/animation/locomotion_animation_library.tres`

**Interfaces:**
- Produces animations named `Idle`, eight `Jog_*`, `Crouch_Idle`, eight `Crouch_*`, and `Sprint`

- [ ] **Step 1: Reference the existing Animation resources**

Add external `Animation` resources for:

```text
Idle
Jog_Fwd, Jog_Fwd_L, Jog_Fwd_R
Jog_Bwd, Jog_Bwd_L, Jog_Bwd_R
Jog_Left, Jog_Right
Crouch_Idle
Crouch_Fwd, Crouch_Fwd_L, Crouch_Fwd_R
Crouch_Bwd, Crouch_Bwd_L, Crouch_Bwd_R
Crouch_Left, Crouch_Right
Sprint
```

- [ ] **Step 2: Register stable library names**

Create an `AnimationLibrary` resource whose `_data` dictionary maps each stable name to its external resource. Keep source filenames and library names identical.

- [ ] **Step 3: Static asset audit**

Run: `rg -n "Idle|Jog_|Crouch_|Sprint" components/animation/locomotion_animation_library.tres`

Expected: all 19 animation names are registered exactly once.

### Task 2: Add the AnimationPlayer and AnimationTree

**Files:**
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Produces: `CharacterMesh/AnimationPlayer`
- Produces: `CharacterMesh/AnimationTree`
- Produces tree parameters `parameters/playback`, `parameters/Locomotion/blend_position`, and `parameters/Crouch/blend_position`

- [ ] **Step 1: Add external library reference and animation nodes**

Add `locomotion_animation_library.tres` as an external resource. Add `AnimationPlayer` under `CharacterMesh` with:

```text
root_node = ../../
libraries = { &"": locomotion library }
```

The root points to `PlayerController`, allowing animation tracks targeting `%GeneralSkeleton` to resolve through the scene owner.

- [ ] **Step 2: Create reusable animation leaf nodes**

Create one `AnimationNodeAnimation` subresource per stable animation name and assign its `animation` property to the matching library name.

- [ ] **Step 3: Create the Locomotion BlendSpace2D**

Add the eight Jog nodes at:

```text
Jog_Fwd_L (-0.707,  0.707)  Jog_Fwd (0,  1)  Jog_Fwd_R (0.707,  0.707)
Jog_Left  (-1,      0)                          Jog_Right (1,      0)
Jog_Bwd_L (-0.707, -0.707)  Jog_Bwd (0, -1)  Jog_Bwd_R (0.707, -0.707)
```

Set blend bounds to `(-1, -1)` and `(1, 1)`, and use discrete carry only where Godot requires it; normal operation uses continuous blending.

- [ ] **Step 4: Create the Crouch BlendSpace2D**

Use the same eight directional positions with Crouch clips and add `Crouch_Idle` at `(0, 0)`.

- [ ] **Step 5: Create the AnimationNodeStateMachine**

Add states named exactly `Idle`, `Locomotion`, `Crouch`, and `Sprint`. Add short-xfade transitions so every state can reach every other state. Use `0.15` seconds for transition crossfades.

- [ ] **Step 6: Add and activate AnimationTree**

Add `AnimationTree` under `CharacterMesh`, set its `anim_player` path to `../AnimationPlayer`, assign the state-machine root, and set `active = true`.

- [ ] **Step 7: Static tree audit**

Run: `rg -n "AnimationPlayer|AnimationTree|AnimationNodeStateMachine|AnimationNodeBlendSpace2D|Locomotion|Crouch|blend_point" components/actors/player_controller/player_controller.tscn`

Expected: one player, one tree, two directional blend spaces, and four tree states.

### Task 3: Drive animation from replicated locomotion

**Files:**
- Create: `components/animation/player_animation_component.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Consumes: `PlayerController.velocity`
- Consumes: `LocomotionStateMachine.current_state_name`
- Consumes: `AnimationTree`
- Produces: state-machine travel, directional blend positions, and walk playback speed

- [ ] **Step 1: Add the animation component**

Create `PlayerAnimationComponent` with exported typed `player`, `state_machine`, and `animation_tree` references. Cache:

```gdscript
@onready var playback: AnimationNodeStateMachinePlayback = animation_tree["parameters/playback"]
```

- [ ] **Step 2: Calculate local blend direction**

```gdscript
var local_velocity := player.global_basis.inverse() * player.velocity
var blend := Vector2(local_velocity.x, -local_velocity.z)
if blend.length_squared() > 1.0:
	blend = blend.normalized()
```

Write `blend` to both `parameters/Locomotion/blend_position` and `parameters/Crouch/blend_position`. Keeping both current avoids a stale direction when crossfading between them.

- [ ] **Step 3: Map locomotion state to tree state**

Map `Idle`, `Walk`, `Run`, `Crouch`, and `Sprint` to `Idle`, `Locomotion`, `Locomotion`, `Crouch`, and `Sprint`. For `Jump` and `Fall`, retain the last grounded tree state. Call `playback.travel()` only when the mapped target changes.

- [ ] **Step 4: Apply walking speed scale**

Wrap the Locomotion BlendSpace2D in an `AnimationNodeBlendTree` with an `AnimationNodeTimeScale`, then set `parameters/Locomotion/TimeScale/scale` to `0.65` for `Walk` and `1.0` for every other grounded state.

- [ ] **Step 5: Attach the script to the existing Components node**

Add only one child:

```text
Components/AnimationComponent
```

Configure paths:

```text
player = ../..
state_machine = ../../LocomotionStateMachine
animation_tree = ../../CharacterMesh/AnimationTree
```

- [ ] **Step 6: Final static review**

Run: `git diff --check && rg -n "PlayerAnimationComponent|blend_position|speed_scale|travel\(|AnimationComponent" components/animation components/actors/player_controller/player_controller.tscn && git status --short`

Expected: tree paths and scene paths agree, no animation networking was introduced, no whitespace errors exist, and all changes remain uncommitted.
