# Steam Player Tags Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show each remote player's Steam persona name while hiding local and non-Steam tags, and remove the `is_visible` shadow warning.

**Architecture:** The owning player submits its persona name to the authoritative server. The server validates the sender, stores the name on the player, broadcasts it, and includes it in existing-player snapshots for late joiners.

**Tech Stack:** Godot 4.7, GDScript, GodotSteam, existing headless smoke scripts.

## Global Constraints

- No new dependencies or abstractions.
- A local player never sees its own tag.
- ENet never shows player tags.

---

### Task 1: Menu warning and tag behavior

**Files:**
- Modify: `scripts/ui_connection.gd:86-91`
- Modify: `tests/network_smoke.gd`
- Modify: `components/actors/player_controller/player_controller.gd`

**Interfaces:**
- Consumes: `NetworkManager.active_transport`, `Steam.getPersonaName()`
- Produces: `_apply_player_name(player_name: String) -> void`

- [ ] **Step 1: Write the failing smoke assertions**

Instantiate a remote player, assert its tag starts hidden, set Steam transport and call `_apply_player_name("Remote")`, then assert the label shows `Remote`; set local authority and assert it hides.

- [ ] **Step 2: Verify red**

Run `godot --headless --path . --script res://tests/run_network_smoke.gd`; expect failure because `_apply_player_name` does not exist.

- [ ] **Step 3: Implement minimal local behavior**

Add the `Label3D` onready reference, hide it on ready, and implement `_apply_player_name` to set text and show only a non-local Steam player. Rename `_show_menu(is_visible)` to `_show_menu(show_menu)`.

- [ ] **Step 4: Verify green**

Run the same smoke command and expect `NETWORK_SMOKE: PASS` with neither shadow warning.

### Task 2: Reliable name relay and late joins

**Files:**
- Modify: `tests/run_enet_pair_smoke.gd`
- Modify: `components/actors/player_controller/player_controller.gd`
- Modify: `scripts/game.gd`

**Interfaces:**
- Produces: `steam_name: String`, `_submit_player_name(player_name: String)`, `_receive_player_name(player_name: String)`
- Snapshot field: `steam_name: String`

- [ ] **Step 1: Extend the pair smoke check**

Assert every ENet player's `PlayerTag/Name` is hidden on both processes.

- [ ] **Step 2: Verify red if the current DEBUG tag is visible**

Run `bash tests/run_enet_pair_smoke.sh`; expect a tag-visibility failure.

- [ ] **Step 3: Implement the relay**

On Steam, the authority reads `Steam.getPersonaName()`. Clients submit it to peer 1; the server accepts only the matching node authority, stores it, and reliably broadcasts it. Add `steam_name` to existing-player snapshots and apply it after instantiation.

- [ ] **Step 4: Verify all smoke checks**

Run `godot --headless --path . --script res://tests/run_network_smoke.gd` and `bash tests/run_enet_pair_smoke.sh`; expect both to pass.
