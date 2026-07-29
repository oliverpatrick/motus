# Client-Authoritative Locomotion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add client-authoritative idle, walk, run, sprint, crouch, jump, and fall states to the existing player scene.

**Architecture:** The owning `PlayerController` gathers an `InputResource` and advances the existing `LocomotionStateMachine`. Concrete state nodes select transitions and delegate all shared velocity, gravity, crouch, and collision work to the existing `Components/MovementComponent`; a `MultiplayerSynchronizer` publishes owner-produced movement state to remote peers.

**Tech Stack:** Godot 4.7, GDScript, `CharacterBody3D`, `MultiplayerSynchronizer`, `SceneReplicationConfig`

## Global Constraints

- Keep `movement_component.gd` under `components/movement/`.
- Keep all locomotion state-machine scripts under `components/actors/player_controller/state_machine/`.
- Reuse the existing `Components/MovementComponent` and `LocomotionStateMachine` scene nodes.
- Use node-per-state scripts named states, never moves.
- Walking is analog-magnitude-only; keyboard movement starts at run.
- Multiplayer is client-authoritative: only the owning peer gathers input and simulates movement.
- Do not run automated or manual tests. Use static inspection only.
- Preserve unrelated user changes already present in the dirty worktree.

---

### Task 1: Make input describe intent instead of selecting states

**Files:**
- Modify: `components/actors/player_controller/input/input_resource.gd`
- Modify: `components/actors/player_controller/input/input_component.gd`

**Interfaces:**
- Produces: `InputResource.input_direction: Vector2`
- Produces: `InputResource.jump_pressed: bool`
- Produces: `InputResource.sprint_pressed: bool`
- Produces: `InputResource.crouch_pressed: bool`

- [ ] **Step 1: Replace action strings with typed intent fields**

```gdscript
class_name InputResource
extends Resource

var input_direction := Vector2.ZERO
var jump_pressed := false
var sprint_pressed := false
var crouch_pressed := false
```

- [ ] **Step 2: Gather each action once**

```gdscript
func get_inputs() -> InputResource:
	var input := InputResource.new()
	input.input_direction = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input.jump_pressed = Input.is_action_just_pressed("jump")
	input.sprint_pressed = Input.is_action_pressed("sprint")
	input.crouch_pressed = Input.is_action_just_pressed("crouch")
	return input
```

- [ ] **Step 3: Inspect callers and syntax without executing the project**

Run: `rg -n "actions|jump_pressed|sprint_pressed|crouch_pressed|get_inputs" components/actors/player_controller`

Expected: no locomotion code still depends on `InputResource.actions`.

- [ ] **Step 4: Commit**

```bash
git add components/actors/player_controller/input
git commit -m "refactor: gather typed locomotion input"
```

### Task 2: Add the shared movement component

**Files:**
- Create: `components/movement/movement_component.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Consumes: `CharacterBody3D`, its `CollisionShape3D`, and `InputResource.input_direction`
- Produces: `move(input_direction: Vector2, speed: float, delta: float) -> void`
- Produces: `apply_air_movement(input_direction: Vector2, delta: float) -> void`
- Produces: `apply_gravity(delta: float) -> void`
- Produces: `stop(delta: float) -> void`
- Produces: `set_crouched(enabled: bool) -> bool`
- Produces: `grounded_state(input: InputResource) -> StringName`
- Produces: `walk_threshold: float`, `crouched: bool`

- [ ] **Step 1: Create the component with only shared mechanics**

Implement typed exports for `player`, `collision_shape`, walk/run/sprint/crouch speeds, ground acceleration/deceleration, air acceleration, jump velocity, gravity, walk threshold, standing height, and crouching height. Cache the collision shape's original height and position in `_ready()`.

Horizontal direction must use the player's yaw basis:

```gdscript
var direction := (player.global_basis * Vector3(input_direction.x, 0.0, input_direction.y)).normalized()
```

Each movement method updates velocity only. The state machine calls one final `player.move_and_slide()` per frame after the active state update.

- [ ] **Step 2: Implement crouch without moving the feet**

`set_crouched(true)` lowers the capsule height and collision-shape Y position by half the removed height. `set_crouched(false)` first queries the standing capsule with `PhysicsShapeQueryParameters3D`, excluding `player.get_rid()`; if blocked, it returns `false` and remains crouched. On success it restores height/position and returns `true`.

- [ ] **Step 3: Attach the script to the existing scene node**

Add one external script resource and configure these existing-node paths:

```text
Components/MovementComponent.player = ../..
Components/MovementComponent.collision_shape = ../../CollisionShape3D
```

- [ ] **Step 4: Static inspection**

Run: `rg -n "class_name MovementComponent|move_and_slide|set_crouched|MovementComponent" components/movement components/actors/player_controller/player_controller.tscn`

Expected: the component exists at the required top-level component path and no duplicate movement component node was added.

- [ ] **Step 5: Commit**

```bash
git add components/movement components/actors/player_controller/player_controller.tscn
git commit -m "feat: add shared movement component"
```

### Task 3: Add the node-per-state locomotion machine

**Files:**
- Create: `components/actors/player_controller/state_machine/locomotion_state_machine.gd`
- Create: `components/actors/player_controller/state_machine/locomotion_state.gd`
- Create: `components/actors/player_controller/state_machine/states/idle_state.gd`
- Create: `components/actors/player_controller/state_machine/states/walk_state.gd`
- Create: `components/actors/player_controller/state_machine/states/run_state.gd`
- Create: `components/actors/player_controller/state_machine/states/sprint_state.gd`
- Create: `components/actors/player_controller/state_machine/states/crouch_state.gd`
- Create: `components/actors/player_controller/state_machine/states/jump_state.gd`
- Create: `components/actors/player_controller/state_machine/states/fall_state.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Consumes: `InputResource` and `MovementComponent`
- Produces: `LocomotionStateMachine.update(input: InputResource, delta: float) -> void`
- Produces: `LocomotionStateMachine.current_state_name: StringName`
- Produces: `LocomotionState.physics_update(input: InputResource, delta: float) -> StringName`

- [ ] **Step 1: Create the base state**

The base class has typed `player`, `movement`, and `state_machine` references assigned by the machine. Default hooks are no-ops. Add one shared `grounded_transition(input)` helper which returns `&"Crouch"`, `&"Idle"`, `&"Walk"`, `&"Run"`, or `&"Sprint"` based on crouch status, input magnitude, walk threshold, and sprint intent.

- [ ] **Step 2: Create the state machine**

On `_ready()`, collect child `LocomotionState` nodes by `StringName(node.name)`, assign shared references, and enter exported `initial_state`. `update()` asks the current state for a transition, performs it if valid, then calls `player.move_and_slide()` exactly once. Missing transitions call `push_error()` and retain the current state.

- [ ] **Step 3: Implement the seven concrete states**

- `Idle`: stop; jump/fall/grounded transitions.
- `Walk`: move at `movement.walk_speed`; jump/fall/grounded transitions.
- `Run`: move at `movement.run_speed`; jump/fall/grounded transitions.
- `Sprint`: move at `movement.sprint_speed`; jump/fall/grounded transitions.
- `Crouch`: crouch on enter, stop or move at `movement.crouch_speed`, and restore standing on a fresh crouch press only when clearance permits.
- `Jump`: set `player.velocity.y = movement.jump_velocity` on enter, apply air movement and gravity, transition to fall at non-positive Y velocity.
- `Fall`: apply air movement and gravity, transition through `grounded_transition()` after landing.

- [ ] **Step 4: Replace placeholder state children in the existing scene hierarchy**

Keep `LocomotionStateMachine` and replace its placeholder children with exactly:

```text
Idle
Walk
Run
Sprint
Crouch
Jump
Fall
```

Attach the matching scripts, set `initial_state` to `Idle`, and export the existing player and `Components/MovementComponent` paths to the machine.

- [ ] **Step 5: Static transition audit**

Run: `rg -n '(&"(Idle|Walk|Run|Sprint|Crouch|Jump|Fall)")|current_state_name|move_and_slide' components/actors/player_controller/state_machine`

Expected: every returned state name matches a scene child exactly and `move_and_slide()` appears only in the state machine.

- [ ] **Step 6: Commit**

```bash
git add components/actors/player_controller/state_machine components/actors/player_controller/player_controller.tscn
git commit -m "feat: add locomotion states"
```

### Task 4: Connect ownership and client-authoritative replication

**Files:**
- Modify: `components/actors/player_controller/player_controller.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Consumes: `InputComponent.get_inputs()` and `LocomotionStateMachine.update()`
- Replicates: `position`, `rotation`, `velocity`, `Components/MovementComponent:crouched`, and `LocomotionStateMachine:current_state_name`

- [ ] **Step 1: Type the player references and keep one owner-only physics entry point**

```gdscript
@onready var input_component: InputComponent = $Components/InputComponent
@onready var locomotion_state_machine: LocomotionStateMachine = $LocomotionStateMachine

func _physics_process(delta: float) -> void:
	locomotion_state_machine.update(input_component.get_inputs(), delta)
```

`_ready()` retains `set_physics_process(is_multiplayer_authority())`; the redundant authority branch inside `_physics_process()` can be removed because the callback is disabled for remote players.

- [ ] **Step 2: Add one synchronizer to the existing player root**

Add `MultiplayerSynchronizer` with root path `..`. Configure authority as the player node's multiplayer authority and replication for the five owner-produced properties. Use continuous replication for transform/velocity and on-change replication for crouch/current state.

- [ ] **Step 3: Audit ownership and replication paths statically**

Run: `rg -n "set_multiplayer_authority|set_physics_process|MultiplayerSynchronizer|replication_config|current_state_name|crouched" components/actors/player_controller scripts/networking`

Expected: authority remains assigned before the player enters the scene tree; only the owning player runs locomotion physics; all replication paths resolve beneath the player root.

- [ ] **Step 4: Review the final diff without running tests**

Run: `git diff --check && git diff --stat && git status --short`

Expected: no whitespace errors, only intended locomotion files plus pre-existing user changes, and no generated test files.

- [ ] **Step 5: Commit**

```bash
git add components/actors/player_controller/player_controller.gd components/actors/player_controller/player_controller.tscn
git commit -m "feat: replicate client-authoritative locomotion"
```
