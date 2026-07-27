# Steam Networking with ENet Fallback Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Fusion/Photon networking with authority-correct Godot multiplayer that prefers Steam lobby relay transport and automatically falls back to ENet.

**Architecture:** An autoloaded `NetworkManager` owns transport selection and connection lifecycle. `ThirdPersonGame` owns server-side player lifecycle through `MultiplayerSpawner`, while each `PlayerController` simulates only when it has multiplayer authority and sends presentation state to remote instances.

**Tech Stack:** Godot 4.7, GDScript, Godot high-level multiplayer, ENet, GodotSteam, optional SteamMultiplayerPeer.

## Global Constraints

- The project must parse and run when `SteamMultiplayerPeer` is absent.
- Steam is attempted first; any unavailable Steam dependency or initialization failure selects ENet and reports the fallback.
- The server exclusively creates and removes player nodes.
- Only a player's multiplayer authority reads its input or owns its camera.
- Remove Fusion and Photon integration and branding; retain GodotSteam.
- The workspace is not a Git repository, so commit steps are recorded but skipped unless repository metadata becomes available.

---

## File Structure

- `autoloads/network-manager.gd`: transport selection, host/join/disconnect lifecycle, Steam lobby callbacks, status signals.
- `scripts/game.gd`: server-owned player spawning and despawning.
- `components/actors/player_controller/player_controller.gd`: local simulation, camera ownership, RPC state publication, remote interpolation.
- `scripts/ui_connection.gd`: connection controls and transport/error presentation.
- `scenes/1-third_person_character.tscn`: game root, `MultiplayerSpawner`, players container, spawn point, connection UI.
- `scenes/player.tscn`: network-neutral player scene.
- `scenes/ui/ui_connection.tscn`: Host/Join/Disconnect UI.
- `scenes/ui/ui_logo.tscn`: project-native text logo without Fusion assets.
- `project.godot`: main scene, autoloads, plugins, and controller input map.
- `tests/network_smoke.gd`: engine-level assertions for fallback, ENet host setup, disconnect, and scene authority.
- `tests/run_network_smoke.gd`: headless test entry point returning a nonzero exit code on failure.

### Task 1: Establish a Reproducible Project Baseline

**Files:**
- Create: `tests/run_network_smoke.gd`
- Create: `tests/network_smoke.gd`
- Inspect: all `*.gd`, `*.tscn`, `*.tres`, and `project.godot`

**Interfaces:**
- Consumes: Godot CLI `godot --headless --path <project>`.
- Produces: a repeatable parser/import check and a smoke-test entry point.

- [ ] **Step 1: Record the current failing project load**

Run:

```bash
godot --headless --path /home/oli/Desktop/Godot_Projects/adhoc --editor --quit-after 2
```

Expected: nonzero exit or logged parser/resource errors identifying remaining stale paths, Fusion types, missing autoloads, or invalid scripts.

- [ ] **Step 2: Create a smoke-test runner that exercises real project behavior**

```gdscript
extends SceneTree

func _initialize() -> void:
	var suite := preload("res://tests/network_smoke.gd").new()
	root.add_child(suite)
	var failures := await suite.run_all()
	quit(1 if failures > 0 else 0)
```

The suite creates the actual `NetworkManager`, calls `configure_steam(true)`, verifies that missing optional Steam peer support leaves ENet usable, hosts on an ephemeral test port, verifies `multiplayer.is_server()`, disconnects, and verifies the peer returns offline.

- [ ] **Step 3: Run the smoke test and verify RED**

Run:

```bash
godot --headless --path /home/oli/Desktop/Godot_Projects/adhoc --script res://tests/run_network_smoke.gd
```

Expected: FAIL because project parsing/wiring and the final manager contract are not yet valid.

- [ ] **Step 4: Skip commit because no Git worktree exists**

If Git metadata appears, commit with `test: add multiplayer smoke harness`; otherwise note the skip in the handoff.

### Task 2: Complete Transport Selection and Lifecycle

**Files:**
- Modify: `autoloads/network-manager.gd`
- Modify: `project.godot`
- Test: `tests/network_smoke.gd`

**Interfaces:**
- Produces: `configure_steam(enabled: bool) -> bool`, `host(address := "", port := 9999) -> Error`, `join(address := "127.0.0.1", port := 9999) -> Error`, `disconnect_session() -> void`.
- Produces signals: `transport_changed(name: String)`, `status_changed(status: String)`, `session_started`, `session_ended`, `connection_failed(message: String)`.

- [ ] **Step 1: Extend the failing tests for fallback and lifecycle**

Add behavior cases that independently assert:

```gdscript
manager.configure_steam(true)
assert(manager.active_transport in [&"steam", &"enet"])
assert(manager.host("", test_port) == OK)
assert(manager.multiplayer.is_server())
manager.disconnect_session()
assert(manager.multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
```

The mutation caught is selecting Steam after initialization failure or leaving the old peer active after disconnect.

- [ ] **Step 2: Run the focused smoke test and verify RED**

Run the test command from Task 1. Expected: FAIL on the missing `active_transport`/`transport_changed` contract or invalid Steam integration.

- [ ] **Step 3: Implement minimal Steam-first fallback**

Use `Engine.has_singleton("Steam")` and `ClassDB.class_exists("SteamMultiplayerPeer")` before dynamic instantiation so the script parses without the optional peer extension. On failure set `active_transport = &"enet"`; on success set it to `&"steam"`. Check every peer creation result before assigning `multiplayer.multiplayer_peer`.

- [ ] **Step 4: Wire `NetworkManager` as an autoload**

Add:

```ini
[autoload]

SceneContext="*res://scripts/scene_context.gd"
NetworkManager="*res://autoloads/network-manager.gd"
```

- [ ] **Step 5: Run the smoke test and verify GREEN**

Expected: transport fallback, ENet host, and disconnect cases pass with exit code 0.

- [ ] **Step 6: Skip or create the focused commit**

Commit message when possible: `feat: add Steam networking with ENet fallback`.

### Task 3: Connect Server-Owned Player Lifecycle and Authority

**Files:**
- Modify: `scripts/game.gd`
- Modify: `scenes/1-third_person_character.tscn`
- Modify: `scenes/player.tscn`
- Test: `tests/network_smoke.gd`

**Interfaces:**
- Consumes: `NetworkManager.session_started` and `session_ended`.
- Produces: player nodes under `Game/Players`, named by peer ID with `multiplayer_authority == peer_id`.

- [ ] **Step 1: Add a failing scene lifecycle test**

Instantiate `res://scenes/1-third_person_character.tscn`, host ENet, await one process frame, and assert:

```gdscript
var player := game.get_node("Game/Players/1")
assert(player.get_multiplayer_authority() == 1)
assert(player.get_node("CameraPivot/SpringArmTarget/Camera").current)
```

The mutation caught is spawning on clients, assigning server authority to every player, or leaving the local camera inactive.

- [ ] **Step 2: Run and verify RED**

Expected: FAIL until the scene paths, spawner, and player authority are valid.

- [ ] **Step 3: Implement the server-owned lifecycle**

Configure `MultiplayerSpawner.spawn_path` to `../Players` and list `res://scenes/player.tscn` as spawnable. In `_spawn_player(peer_id)`, set `name` and `set_multiplayer_authority(peer_id)` before `players.add_child(player, true)`. Spawn server ID once per session and guard against duplicate names.

- [ ] **Step 4: Remove player-scene Fusion/Photon resources**

Delete the Fusion replication config/node and Photon cap instance. Point the script, character, and audio resources to their existing project paths.

- [ ] **Step 5: Run and verify GREEN**

Expected: scene instantiates, host player exists under `Players/1`, and authority/camera assertions pass.

- [ ] **Step 6: Skip or create the focused commit**

Commit message when possible: `feat: spawn authority-owned multiplayer players`.

### Task 4: Replicate Controller State and Presentation

**Files:**
- Modify: `components/actors/player_controller/player_controller.gd`
- Test: `tests/network_smoke.gd`

**Interfaces:**
- Produces: `play_jump()` reliable authority/call-local RPC.
- Produces: `_sync_state(transform: Transform3D, velocity: Vector3, grounded: bool)` authority/call-remote/unreliable-ordered RPC on channel 1.

- [ ] **Step 1: Add failing authority behavior assertions**

Instantiate two player scenes with distinct authorities in a local multiplayer test context. Assert the non-authoritative instance has `camera.current == false`, does not consume input simulation, and converges toward a transform supplied to `_sync_state` after process frames.

The mutation caught is remote input processing, remote camera activation, or no interpolation toward received state.

- [ ] **Step 2: Run and verify RED**

Expected: FAIL until remote interpolation and authority guards are complete.

- [ ] **Step 3: Implement local simulation and remote interpolation**

Guard `_physics_process` and `_input` with `is_multiplayer_authority()`. Local instances simulate then publish transform, velocity, and grounded state. Remote instances cache updates and interpolate at a bounded rate; animation processing consumes cached velocity and grounded state.

- [ ] **Step 4: Implement jump presentation RPC**

Declare:

```gdscript
@rpc("authority", "call_local", "reliable")
func play_jump() -> void:
	state_machine.travel("Jump")
	footstep_sound.volume_linear = 0.3
	footstep_sound.play()
```

- [ ] **Step 5: Run and verify GREEN**

Expected: all lifecycle and controller tests pass.

- [ ] **Step 6: Skip or create the focused commit**

Commit message when possible: `feat: synchronize multiplayer player controller`.

### Task 5: Replace Connection UI and Repair Project Resources

**Files:**
- Modify: `scripts/ui_connection.gd`
- Modify: `scenes/ui/ui_connection.tscn`
- Modify: `scenes/ui/ui_logo.tscn`
- Modify: `scenes/ui/*.tscn`
- Modify: `scenes/{box,stairs,wall,character}.tscn`
- Modify: `resources/environment-third_person-character.tres`
- Modify: `project.godot`
- Test: `tests/network_smoke.gd`

**Interfaces:**
- Consumes: all `NetworkManager` methods and signals from Task 2.
- Produces: Host, Join, Disconnect actions and visible active-transport/status text.

- [ ] **Step 1: Add a failing UI scene test**

Instantiate the connection UI and assert it contains uniquely named `HostButton`, `JoinButton`, `DisconnectButton`, `AddressInput`, and `StatusLabel`. Trigger Host and assert the menu hides only after `session_started`.

The mutation caught is ambiguous one-button behavior or hiding the menu before a connection exists.

- [ ] **Step 2: Run and verify RED**

Expected: FAIL because the legacy scene exposes only Fusion-oriented controls.

- [ ] **Step 3: Implement the explicit UI flow**

Host calls `NetworkManager.host()`. Join passes the address/lobby ID field to `NetworkManager.join()`. Disconnect calls `disconnect_session()`. Status updates identify Steam or ENet, show lobby ID when applicable, and preserve actionable errors.

- [ ] **Step 4: Replace the branded logo with project-native controls**

Remove both external Fusion textures and render `ADHOC` plus a smaller `MULTIPLAYER` label using built-in labels and theme overrides.

- [ ] **Step 5: Repair stale resource paths and project wiring**

Point every active scene dependency at the existing `assets/`, `sound/`, `scripts/`, `components/`, `resources/`, and `scenes/` files. Set:

```ini
[application]
run/main_scene="res://scenes/1-third_person_character.tscn"
```

Add `move_left`, `move_right`, `move_forward`, `move_back`, and `jump` actions with WASD/arrow/space physical-key events.

- [ ] **Step 6: Run UI and full smoke tests and verify GREEN**

Run the headless test command. Expected: exit 0 with all UI, transport, lifecycle, and authority cases passing.

- [ ] **Step 7: Skip or create the focused commit**

Commit message when possible: `refactor: replace legacy connection UI`.

### Task 6: Full Cleanup and Integration Verification

**Files:**
- Modify only files identified by verification failures.

**Interfaces:**
- Consumes: complete migrated project.
- Produces: a loadable, network-capable Godot project with no legacy integration references.

- [ ] **Step 1: Scan all source/resources for legacy references**

Run:

```bash
rg -n -i --hidden -g '!.git/**' -g '!.godot/**' 'fusion|photon' .
```

Expected: no matches in code, scenes, resources, docs, or assets. Rewrite the design/spec wording after implementation if necessary so this repository-wide requirement is literal.

- [ ] **Step 2: Import and parse the complete project**

Run:

```bash
godot --headless --path /home/oli/Desktop/Godot_Projects/adhoc --editor --quit-after 3
```

Expected: exit 0 with no parser, missing-resource, invalid-node-type, or autoload errors.

- [ ] **Step 3: Run all smoke tests fresh**

Run:

```bash
godot --headless --path /home/oli/Desktop/Godot_Projects/adhoc --script res://tests/run_network_smoke.gd
```

Expected: exit 0 and zero reported failures.

- [ ] **Step 4: Run a two-process ENet smoke test**

Start one headless instance in test-host mode on an unused local port, then a second in test-client mode against `127.0.0.1`. Assert logs show server player ID 1 and one client player ID on both peers, then stop both processes cleanly.

- [ ] **Step 5: Report the Steam verification boundary**

State that actual Steam lobby/relay verification requires Steam authentication and the separate `SteamMultiplayerPeer` extension. Confirm from runtime output whether this workspace selected Steam or ENet.

- [ ] **Step 6: Skip or create the final commit**

Commit message when possible: `feat: complete multiplayer migration`.
