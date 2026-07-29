# Weapon Wheel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add an eight-slot client-authoritative weapon wheel, reusable equipment data, and replicated unarmed punch animations.

**Architecture:** A player-owned `EquipmentComponent` stores eight `WeaponDefinition` resources and the replicated selected index. A separate weapon-wheel scene lives beneath `PlayerHUD`, owns radial selection input, and exposes `is_open`; the player controller routes unarmed attacks to the existing animation component.

**Tech Stack:** Godot 4.7, GDScript, Control scenes, AnimationTree, MultiplayerSynchronizer and RPC.

## Global Constraints

- Slot order is exactly Unarmed, Melee, Handgun, Submachine Gun, Assault Rifle, Shotgun, Special, Throwable.
- Unarmed is slot `0` and is selected by default.
- Hold `Tab`, point with mouse or right thumbstick, and release to select.
- Gameplay and movement continue while the wheel is open; camera look and attacks do not.
- Left mouse alternates `Punch_Jab.res` and `Punch_Cross.res` only while Unarmed is selected.
- Selection and punch playback are client-authoritative and visible to remote peers.
- Do not add damage, hit detection, sounds, ammo, weapon models, persistence, or inventory acquisition.
- Do not run tests or the game. Do not commit or push. Verification is static inspection only.

---

### Task 1: Equipment Data and Replicated Selection

**Files:**
- Create: `components/equipment/weapon_definition.gd`
- Create: `components/equipment/equipment_component.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Produces: `WeaponDefinition` with `category: int`, `display_name: String`, and `equipped_scene: PackedScene`.
- Produces: `EquipmentComponent.slots: Array[WeaponDefinition]`, replicated `selected_slot: int`, `select(index: int)`, and `selected_weapon() -> WeaponDefinition`.

- [ ] **Step 1: Add the lightweight weapon definition**

```gdscript
class_name WeaponDefinition
extends Resource

@export_enum("Unarmed", "Melee", "Handgun", "Submachine Gun", "Assault Rifle", "Shotgun", "Special", "Throwable") var category := 0
@export var display_name := ""
@export var equipped_scene: PackedScene
```

- [ ] **Step 2: Add the equipment component**

Clamp every selection to the populated slot array and expose the current definition:

```gdscript
class_name EquipmentComponent
extends Node

@export var slots: Array[WeaponDefinition]
var selected_slot := 0

func select(index: int) -> void:
	selected_slot = clampi(index, 0, slots.size() - 1)

func selected_weapon() -> WeaponDefinition:
	return slots[selected_slot] if not slots.is_empty() else null
```

- [ ] **Step 3: Configure the player scene**

Add an `EquipmentComponent` child beneath `Components`. Define eight embedded `WeaponDefinition` subresources in the exact required order and assign their display names. Leave every `equipped_scene` empty. Add `Components/EquipmentComponent:selected_slot` to `SceneReplicationConfig_locomotion` with spawn enabled and authority-to-remote replication mode.

- [ ] **Step 4: Perform static consistency checks**

Run only:

```bash
rg -n "EquipmentComponent|selected_slot|Unarmed|Throwable" components/actors/player_controller/player_controller.tscn components/equipment
```

Confirm exactly eight slot resources exist and slot `0` is Unarmed.

---

### Task 2: Radial Weapon Wheel Scene

**Files:**
- Create: `components/actors/player_controller/ui/weapon_wheel.gd`
- Create: `components/actors/player_controller/ui/weapon_wheel.tscn`
- Modify: `components/actors/player_controller/player_controller.tscn`
- Modify: `project.godot`

**Interfaces:**
- Consumes: `EquipmentComponent.slots` and `EquipmentComponent.select(index: int)`.
- Produces: `WeaponWheel.is_open: bool` for attack and camera input guards.

- [ ] **Step 1: Add the wheel input action**

Add `weapon_wheel` to `project.godot`, bound to physical `Tab`. Do not add unrelated bindings.

- [ ] **Step 2: Build the standalone wheel scene**

Create a full-rect, initially hidden `Control` scene with a centered circular panel, a center selected-label, and a full-rect container for eight category labels. Set noninteractive visual nodes to `MOUSE_FILTER_IGNORE` so the wheel cannot consume pause-menu clicks.

- [ ] **Step 3: Implement wheel layout and selection**

The script exports `equipment: EquipmentComponent`, creates/positions one label per slot around a fixed radius in `_ready()`, and only processes input for the multiplayer authority. On `weapon_wheel` press it clears an accumulated mouse vector and shows the wheel. While open it:

```gdscript
var stick := Input.get_vector("weapon_wheel_left", "weapon_wheel_right", "weapon_wheel_up", "weapon_wheel_down")
var direction := stick if stick.length() >= 0.35 else _mouse_direction
```

Accumulate `InputEventMouseMotion.relative` into `_mouse_direction`, clamp it to the wheel radius, and convert any vector above the deadzone to one of eight clockwise indices using `atan2`. Highlight that label and update the center label. On `weapon_wheel` release, call `equipment.select(_highlighted_slot)` only if a direction crossed the deadzone, then hide the wheel. Expose `is_open` as a read-only boolean backed by visibility.

- [ ] **Step 4: Add right-stick actions**

Add `weapon_wheel_left`, `weapon_wheel_right`, `weapon_wheel_up`, and `weapon_wheel_down` to `project.godot`, mapped only to joypad axes 2 and 3 with the appropriate negative/positive values. These actions must not overlap movement axes 0 and 1.

- [ ] **Step 5: Instance beneath PlayerHUD**

Add `weapon_wheel.tscn` as a direct child of `Visuals/PlayerHUD` and assign its `equipment` NodePath to `../../../Components/EquipmentComponent`.

- [ ] **Step 6: Perform static scene checks**

Run only:

```bash
rg -n "weapon_wheel|weapon_wheel_(left|right|up|down)|EquipmentComponent" project.godot components/actors/player_controller/ui components/actors/player_controller/player_controller.tscn
```

Confirm the wheel is a separate scene instanced directly beneath `PlayerHUD`.

---

### Task 3: Block Look and Attacks While the Wheel Is Open

**Files:**
- Modify: `components/actors/player_controller/camera/camera_controller.gd`
- Modify: `components/actors/player_controller/player_controller.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- Consumes: `WeaponWheel.is_open` and `EquipmentComponent.selected_slot`.
- Produces: authority-only left-click attack routing without changing locomotion input.

- [ ] **Step 1: Guard camera look**

Export the weapon wheel on `CameraController`. In `_input`, return before camera switching or mouse-motion handling when `weapon_wheel.is_open`. Assign the wheel NodePath in the player scene.

- [ ] **Step 2: Route unarmed attack input**

Add typed references to `EquipmentComponent`, `PlayerAnimationComponent`, and `WeaponWheel` in `PlayerController`. Enable unhandled input only for the authority in `_ready()`. In `_unhandled_input`, accept `shoot` only when all conditions are true:

```gdscript
event.is_action_pressed("shoot")
and equipment.selected_slot == 0
and not weapon_wheel.is_open
and locomotion_state_machine.current_state_name != &"Death"
and not animation_component.is_punching
```

Call `animation_component.request_punch()` and mark the input handled. Do not alter `_physics_process`, so movement continues while the wheel is open.

- [ ] **Step 3: Perform static guards check**

Run only:

```bash
rg -n "weapon_wheel\.is_open|request_punch|set_process_unhandled_input" components/actors/player_controller
```

Confirm there is no wheel-open guard around locomotion updates.

---

### Task 4: Replicated Alternating Punch Animations

**Files:**
- Modify: `components/animation/locomotion_animation_library.tres`
- Modify: `components/animation/locomotion_animation_tree.tres`
- Modify: `components/animation/player_animation_component.gd`

**Interfaces:**
- Produces: `PlayerAnimationComponent.is_punching: bool` and `request_punch()`.
- Consumes: existing `Punch_Jab.res`, `Punch_Cross.res`, locomotion state names, and AnimationTree playback.

- [ ] **Step 1: Register punch animations**

Add `assets/animations/Punch_Jab.res` and `assets/animations/Punch_Cross.res` to `locomotion_animation_library.tres` as `Punch_Jab` and `Punch_Cross`.

- [ ] **Step 2: Add punch tree states**

Add `PunchJab` and `PunchCross` animation nodes to `locomotion_animation_tree.tres`. Add transitions from every living animation state to both punch states and from both punch states back to Idle, Locomotion, Crouch, Sprint, JumpStart, Jump, and JumpLand. Death remains able to interrupt either punch.

- [ ] **Step 3: Add authority-driven replication**

In `PlayerAnimationComponent`, expose:

```gdscript
var is_punching := false
var _next_punch := 0

func request_punch() -> void:
	play_punch.rpc(_next_punch)
	_next_punch = 1 - _next_punch

@rpc("authority", "call_local", "reliable")
func play_punch(index: int) -> void:
	is_punching = true
	_travel(&"PunchJab" if index == 0 else &"PunchCross")
```

Only the owning player calls `request_punch`; `play_punch.rpc(...)` displays the same choice locally and remotely.

- [ ] **Step 4: Restore locomotion after a punch**

While `is_punching`, suppress normal locomotion travel changes unless the locomotion state becomes Death. In `_on_animation_finished`, match `Punch_Jab` and `Punch_Cross`, clear `is_punching`, then travel to the AnimationTree state corresponding to the current locomotion state. Preserve existing jump-landing handling.

- [ ] **Step 5: Perform final static review**

Run only:

```bash
rg -n "Punch_Jab|Punch_Cross|PunchJab|PunchCross|request_punch|@rpc" components/animation
git diff --check
git status --short
```

Inspect the diff for exactly eight weapon categories, authority-only input, replicated selection and punch events, no pause or movement blocking, and no unrelated edits. Do not launch Godot or run tests.
