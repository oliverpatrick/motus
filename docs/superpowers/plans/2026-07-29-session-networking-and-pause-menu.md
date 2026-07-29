# Session Networking and Pause Menu Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add automatic Steam/ENet sessions, replicated player spawning, a Steam Co-op browser, and an authoritative-player pause menu with shared Options and Online details.

**Architecture:** `NetworkManager` selects and forwards one composed transport; transport scripts own peer/lobby APIs, a level-local session component owns player spawning, and UI scenes consume manager state. Use Godot signals and native multiplayer nodes, with no abstract base class, service locator, or custom replication layer.

**Tech Stack:** Godot 4.7, GDScript, ENetMultiplayerPeer, MultiplayerSpawner, GodotSteam 4.20.1, ConfigFile.

## Global Constraints

- Steam is preferred when initialized; ENet is the fallback.
- Joinability defaults enabled and visibility defaults Private.
- Private Steam lobbies allow friends/invites but are excluded from public search.
- ENet discovery, direct-IP UI, master server, competitive gameplay, and New Game are excluded.
- Test Level automatically hosts only when joinability is enabled.
- Only the authoritative player enables camera, HUD, and input.
- Reuse `scenes/ui/options_menu.tscn`; do not fork its settings behavior.
- Preserve existing unrelated working-tree changes and add no dependencies.

---

### Task 1: Session settings and transport facade

**Files:**
- Modify: `configs/settings.cfg`
- Modify: `scenes/ui/settings_service.gd`
- Modify: `scenes/ui/options_menu.gd`
- Modify: `scenes/ui/options_menu.tscn`
- Modify: `scripts/networking/enet.gd`
- Modify: `scripts/networking/steam.gd`
- Modify: `autoloads/network_manager.gd`
- Modify: `project.godot`
- Create: `tests/run_network_manager_test.gd`

**Interfaces:**
- `NetworkManager.host_session(visibility: String) -> Error`
- `NetworkManager.join_session(session_id: String) -> Error`
- `NetworkManager.leave_session() -> void`
- `NetworkManager.refresh_sessions() -> void`
- `NetworkManager.invite_friends() -> void`
- Signals: `session_started(info: Dictionary)`, `session_joined(info: Dictionary)`, `session_left`, `sessions_updated(sessions: Array[Dictionary])`, `session_error(message: String)`.
- Read-only state: `transport_name`, `session_info`, `is_session_active`, `steam_available`.

- [ ] **Step 1: Write the failing facade/settings test**

Create a headless `SceneTree` check that asserts General defaults are `allow_session_joining == true` and `session_visibility == "private"`; instantiate `NetworkManager`, force its Steam availability seam false, call `host_session("private")`, assert an ENet server peer is installed and state says `transport == "ENet"`, then call `leave_session()` and assert the peer/state are cleared. Use a unique test port argument and exit 1 on failure.

- [ ] **Step 2: Run RED**

Run `timeout 15s env XDG_DATA_HOME=/tmp/motus-network-manager-data XDG_CONFIG_HOME=/tmp/motus-network-manager-config godot --headless --path . --script res://tests/run_network_manager_test.gd`.

Expected: fail on missing settings and facade methods.

- [ ] **Step 3: Add General session settings**

Add the two default config keys, validate the Boolean and `private|public` enum in `Settings`, include them in the Options snapshot, and add a CheckButton plus OptionButton under General. Reuse the existing `_change`, synchronization, Accept, Back, and Defaults paths.

- [ ] **Step 4: Implement ENet and manager minimum**

Remove the invalid `sssdw` token. `ENetNetworking.host()` calls `ENetMultiplayerPeer.create_server(PORT)`, assigns `multiplayer.multiplayer_peer` only on `OK`, and closes partial peers on error. `join(address)` mirrors this with `create_client`. `leave()` closes the peer and assigns `OfflineMultiplayerPeer.new()`.

`NetworkManager` composes one Steam and one ENet child, detects Steam through `Engine.has_singleton("Steam")` plus `Steam.isSteamRunning()`, selects Steam when available and ENet otherwise, owns session metadata, and forwards errors/signals. Register it as the `NetworkManager` autoload.

- [ ] **Step 5: Implement guarded Steam lobby operations**

Connect installed GodotSteam signals `lobby_created`, `lobby_joined`, and `lobby_match_list`. Host with `Steam.createLobby(Steam.LOBBY_TYPE_FRIENDS_ONLY, max_players)` for Private or `Steam.LOBBY_TYPE_PUBLIC` for Public; set lobby metadata for host name, visibility, current players, and build. Public refresh adds the public/string filters then calls `Steam.requestLobbyList()`. Join with `Steam.joinLobby(lobby_id)`, leave with `Steam.leaveLobby(lobby_id)`, and invite with `Steam.activateGameOverlayInviteDialog(lobby_id)`. Create/assign `SteamMultiplayerPeer` only after successful lobby callbacks; guard unavailable Steam without referencing it during headless execution.

- [ ] **Step 6: Run GREEN and commit checkpoint**

Run the Step 2 command and `git diff --check`. Expected: exit 0 apart from the acknowledged missing Terrain3D extension startup noise.

Commit only files without pre-existing user edits; otherwise leave the checkpoint uncommitted and record why.

---

### Task 2: Level multiplayer session and player authority

**Files:**
- Create: `scripts/networking/multiplayer_session.gd`
- Create: `scenes/networking/multiplayer_session.tscn`
- Create: `tests/run_enet_pair_smoke.gd`
- Modify: `scenes/test_scenes/test_level.tscn`
- Modify: `components/actors/player_controller/player_controller.gd`

**Interfaces:**
- `MultiplayerSession.spawn_player(peer_id: int) -> Node`
- `MultiplayerSession.remove_player(peer_id: int) -> void`
- Scene-owned nodes: `%Players`, `%SpawnPoint`, `%PlayerSpawner`.

- [ ] **Step 1: Restore the failing ENet pair test**

Implement the script expected by `tests/run_enet_pair_smoke.sh`. Host and client modes connect on the supplied/default port; host loads Test Level, waits for peer 2, and checks children `1` and `2` under `Game/MultiplayerSession/Players`; client checks its authoritative player exists at the replicated spawn transform. Host then checks player `2` is removed after client exit. Time out and exit 1 with a specific message on each missing state.

- [ ] **Step 2: Run RED**

Run `bash tests/run_enet_pair_smoke.sh`. Expected: fail because the session scene/script is absent.

- [ ] **Step 3: Add the composed session scene**

Create the scene with `Players`, `SpawnPoint`, and `MultiplayerSpawner`. Set the spawner's `spawn_path` to `Players`, add the existing player-controller scene as its auto-spawn scene, and have the authoritative server connect `peer_connected`/`peer_disconnected`. Name each player with `str(peer_id)`, call `set_multiplayer_authority(peer_id)`, set the spawn transform, and ignore duplicate names. Spawn peer 1 on server startup; offline mode uses the same method.

- [ ] **Step 4: Compose it into Test Level and gate player ownership**

Replace Test Level's loose `Players` and `SpawnPoint` with the session-scene instance under `Game`. In `PlayerController._ready()` compute authority once, enable processing/input/camera/HUD only for the owner, and keep replicated bodies visible for everyone. Use the custom movement/jump InputMap actions already present.

- [ ] **Step 5: Run GREEN**

Run the pair smoke, the binding test, and a headless Test Level load. Expected: pair host/client exit 0, both peer nodes spawn at the marker, disconnect removes the client, and no new parse errors reference changed files.

---

### Task 3: Pause menu composition

**Files:**
- Create: `scenes/ui/pause_menu.gd`
- Create: `scenes/ui/pause_menu.tscn`
- Modify: `components/actors/player_controller/ui/player_hud.gd`
- Modify: `components/actors/player_controller/player_controller.tscn`
- Create: `tests/run_pause_menu_test.gd`

**Interfaces:**
- `PauseMenu.open() -> void`, `PauseMenu.close() -> void`
- Signal: `closed`.
- Consumes `NetworkManager.session_info`, `is_session_active`, `steam_available`, `invite_friends()`, and `leave_session()`.

- [ ] **Step 1: Write failing pause composition test**

Instantiate the player scene as authority 1, verify `%PauseMenu` exists and is hidden, dispatch the `menu` action, verify it opens and releases the mouse, open its Options action and verify the embedded existing OptionsMenu becomes visible, close Options and verify pause content returns, then set fake ENet/Steam session info through the manager test seam and verify Online labels plus Steam-only Invite visibility.

- [ ] **Step 2: Run RED**

Run `timeout 15s env XDG_DATA_HOME=/tmp/motus-pause-data XDG_CONFIG_HOME=/tmp/motus-pause-config godot --headless --path . --script res://tests/run_pause_menu_test.gd`. Expected: fail because PauseMenu is absent.

- [ ] **Step 3: Build and compose Pause Menu**

Create a process-always Control scene with Resume, Options, Online, Invite Friends, and Leave/Main Menu actions. Instance the existing `options_menu.tscn` hidden inside it. Opening sets `get_tree().paused = true`, shows menu, hides crosshair, and releases mouse; closing reverses those states. Options temporarily hides pause content and returns on its `closed` signal. Online reads manager state each time it opens. Invite calls the manager; Leave clears the session, unpauses, and changes to the main-menu scene.

Add it beneath PlayerHUD. Remove PlayerHUD's empty `_process`; have its `_unhandled_input` toggle Pause only for the authoritative player.

- [ ] **Step 4: Run GREEN**

Run the Step 2 check and the input-binding check. Expected: exit 0 with correct pause/options/online state.

---

### Task 4: Steam Co-op browser and automatic Test Level host

**Files:**
- Create: `scenes/ui/multiplayer_menu.gd`
- Create: `scenes/ui/multiplayer_menu.tscn`
- Modify: `scenes/ui/main_menu.gd`
- Modify: `scenes/ui/main_menu.tscn`
- Create: `scripts/networking/test_level_session_start.gd`
- Modify: `scenes/test_scenes/test_level.tscn`
- Create: `tests/run_multiplayer_menu_test.gd`

**Interfaces:**
- `MultiplayerMenu.open() -> void`, signal `closed`.
- Consumes `NetworkManager.refresh_sessions()`, `sessions_updated`, `join_session(session_id)`, and `session_joined`.

- [ ] **Step 1: Write failing menu/start-policy test**

Instantiate Main Menu and assert Multiplayer opens the new screen, Co-op is enabled, Competitive is disabled, and an unavailable-Steam manager produces the ENet-discovery empty message. Feed two literal lobby dictionaries into `sessions_updated`, assert two rows show host/player counts and Join actions, activate one, and assert the manager receives its ID. Separately assert Test Level calls host only when `allow_session_joining` is true and does not replace an already joined peer.

- [ ] **Step 2: Run RED**

Run `timeout 15s env XDG_DATA_HOME=/tmp/motus-multiplayer-menu-data XDG_CONFIG_HOME=/tmp/motus-multiplayer-menu-config godot --headless --path . --script res://tests/run_multiplayer_menu_test.gd`. Expected: fail because the screen and start policy are absent.

- [ ] **Step 3: Add the multiplayer screen**

Create the tabbed screen with Co-op, disabled Competitive, scrollable lobby rows, Refresh, Back, and empty/error state. Build rows directly from session dictionaries; no lobby-row class. Join disables controls until `session_joined` or `session_error`; success changes to Test Level, failure re-enables controls with the manager's message.

Instance it in Main Menu. Multiplayer hides the normal menu and opens it; Back restores the normal menu and focus.

- [ ] **Step 4: Add automatic host policy to Test Level**

Attach a tiny script beneath `Game` that, on ready, returns when a session/peer is already active, reads the two General values, and calls `NetworkManager.host_session(visibility)` only when joining is enabled. Offline player spawning still proceeds when disabled or hosting fails.

- [ ] **Step 5: Run GREEN and full verification**

Run the multiplayer-menu test, pause test, input-binding test, ENet pair smoke, `timeout 10s godot --headless --path . --editor --quit`, and `git diff --check`.

Expected: focused tests and ENet pair exit 0; editor output contains no new errors in changed files. Report the already-approved Terrain3D extension noise separately if still present.

---

### Task 5: Focused review

**Files:** Verify only.

- [ ] **Step 1: Review authority and lifecycle paths**

Trace host, Steam join, ENet fallback, peer connect/disconnect, leave-to-menu, offline start, Pause → Options → Back, and remote player initialization. Confirm every signal is connected once and disconnected/cleared with its owning transport.

- [ ] **Step 2: Inspect scope**

Run `git diff --check` and inspect the focused diff. Confirm there is no ENet discovery, master service, competitive implementation, abstract transport base, duplicated Options scene, or gameplay implementation beyond authority/input gating.
