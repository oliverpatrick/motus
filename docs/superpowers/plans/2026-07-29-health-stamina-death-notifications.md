# Health, Stamina, Death, and Notifications Implementation Plan

> **For agentic workers:** Execute inline in the existing workspace. Do not create a worktree or dispatch subagents unless the user explicitly asks.

**Goal:** Add client-authoritative health and sprint stamina, a five-second animated death/respawn state, and stacked join/death HUD notifications.

**Architecture:** Reuse the existing component nodes, locomotion state machine, AnimationTree, replication config, and PlayerHUD. Health emits death once at zero; the locomotion machine owns the Death transition and respawn timing; NetworkManager carries local notification events without adding another global service.

**Tech Stack:** Godot 4.7, GDScript, AnimationTree, MultiplayerSynchronizer.

## Global Constraints

- Never run automated or manual tests.
- Never commit or push.
- Preserve all unrelated dirty-worktree changes.
- Keep movement client-authoritative.
- Death delay is exactly 5 seconds.
- Notifications remain visible for 4 seconds.

---

### Task 1: Health and stamina components

**Files:**
- Create: `components/health/health_component.gd`
- Create: `components/stamina/stamina_component.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- `HealthComponent.damage(amount: float) -> void`
- `HealthComponent.heal(amount: float) -> void`
- `HealthComponent.reset() -> void`
- `HealthComponent.died` emitted once when current health first reaches zero
- `StaminaComponent.update(sprinting: bool, delta: float) -> void`
- `StaminaComponent.can_sprint() -> bool`
- `StaminaComponent.reset() -> void`

- [ ] Create `HealthComponent` with exported `maximum := 100.0`, replicated `current`, clamping, and a one-shot death signal.
- [ ] Create `StaminaComponent` with exported `maximum := 100.0`, `drain_rate := 25.0`, and `regeneration_rate := 20.0`; clamp `current` and reset it to full.
- [ ] Attach the scripts to the existing placeholder HealthComponent and StaminaComponent nodes.
- [ ] Add `current` for both components to the existing SceneReplicationConfig with client-authoritative on-change replication.

### Task 2: Sprint stamina and Death locomotion state

**Files:**
- Create: `components/actors/player_controller/state_machine/states/death_state.gd`
- Modify: `components/actors/player_controller/state_machine/locomotion_state_machine.gd`
- Modify: `components/actors/player_controller/state_machine/locomotion_state.gd`
- Modify: `components/actors/player_controller/state_machine/states/sprint_state.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- `LocomotionStateMachine.kill() -> void`
- `PlayerController.respawn() -> void`
- Death state calls `respawn()` after accumulating 5 seconds and returns `Idle`.

- [ ] Export health and stamina component references from LocomotionStateMachine and wire them in the player scene.
- [ ] Drain stamina while the current state is Sprint, regenerate it in other living states, and never regenerate during Death.
- [ ] Require `state_machine.stamina.can_sprint()` before entering or remaining in Sprint; fall back to Run when exhausted.
- [ ] Add a public `kill()` transition guarded against repeated Death entry.
- [ ] Add the Death child node. On entry clear velocity; during update ignore input and wait 5 seconds; then call `player.respawn()` and return Idle.

### Task 3: Player death and respawn lifecycle

**Files:**
- Modify: `components/actors/player_controller/player_controller.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- `PlayerController.respawn()` restores spawn transform, zero velocity, health, and stamina.
- `PlayerController.set_erased_visible(visible: bool)` affects only the authoritative player's HUD.

- [ ] Store the initial global transform after the player enters the scene.
- [ ] Connect HealthComponent.died to `locomotion_state_machine.kill()`.
- [ ] On Death entry show `ERASED` only for the owning player and announce the death locally on every peer.
- [ ] On respawn restore the saved transform, clear velocity, reset health and stamina, and hide `ERASED`.

### Task 4: Death animation

**Files:**
- Modify: `components/animation/locomotion_animation_library.tres`
- Modify: `components/animation/locomotion_animation_tree.tres`
- Modify: `components/animation/player_animation_component.gd`

**Interfaces:**
- AnimationTree state name: `Death`
- Animation resource: `res://assets/animations/Death01.res`

- [ ] Add Death01 to the locomotion animation library as `Death01`.
- [ ] Add a non-looping Death animation node and transitions from every existing locomotion/air state into Death plus Death to Idle.
- [ ] Map locomotion `Death` to AnimationTree `Death`; do not allow landing completion or another animation callback to override it.
- [ ] On replicated transition from Death to Idle, travel back to Idle.

### Task 5: ERASED overlay and stacked notifications

**Files:**
- Modify: `autoloads/network_manager.gd`
- Modify: `components/actors/player_controller/ui/player_hud.gd`
- Modify: `components/actors/player_controller/player_controller.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`

**Interfaces:**
- `NetworkManager.player_joined(display_name: String)` signal
- `NetworkManager.player_died(display_name: String)` signal
- `PlayerHUD.notify(message: String) -> void`
- `PlayerHUD.set_erased_visible(visible: bool) -> void`

- [ ] Add player-joined and player-died signals to NetworkManager.
- [ ] Emit the join event when a remote player's replicated display name first becomes non-empty; use `Player <peer_id>` as fallback.
- [ ] Emit the death event once per health death signal using `<name> was erased`.
- [ ] Add a centered hidden Label with text `ERASED` to PlayerHUD.
- [ ] Add a middle-right VBoxContainer that ignores mouse input.
- [ ] Connect PlayerHUD to the NetworkManager signals. `notify()` creates a Label, appends it to the VBoxContainer, and frees it after a 4-second scene-tree timer.
- [ ] Ensure only the authoritative visible HUD connects, avoiding duplicate notifications from remote hidden HUD instances.

### Task 6: Static review

**Files:** All files above.

- [ ] Inspect every new node path, exported reference, animation state name, and replication path for exact agreement.
- [ ] Inspect the diff for accidental edits and whitespace errors.
- [ ] Do not launch Godot or run any test command.
- [ ] Do not commit or push.
