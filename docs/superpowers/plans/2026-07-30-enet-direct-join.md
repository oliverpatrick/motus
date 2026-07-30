# ENet Direct Join Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the unavailable ENet discovery message with a direct `ADDRESS:PORT` join form.

**Architecture:** Keep Steam browsing unchanged. Reuse one static endpoint parser in the menu validation and ENet transport, then pass the original endpoint through the existing `NetworkManager.join_session(String)` facade.

**Tech Stack:** Godot 4.7, GDScript, ENetMultiplayerPeer

## Global Constraints

- Accept a required hostname or IPv4 address followed by a port from 1 through 65535.
- Keep Steam lobby browsing unchanged.
- Do not add ENet discovery, saved servers, IPv6 syntax, a master server, or dependencies.

---

### Task 1: Direct ENet join form and endpoint handling

**Files:**
- Modify: `tests/run_multiplayer_menu_test.gd`
- Modify: `scenes/ui/multiplayer_menu.tscn`
- Modify: `scenes/ui/multiplayer_menu.gd`
- Modify: `scripts/networking/enet.gd`

**Interfaces:**
- Consumes: `NetworkManager.join_session(session_id: String) -> Error`
- Produces: `ENetNetworking.parse_endpoint(endpoint: String) -> Dictionary`; an empty dictionary means invalid input, otherwise it contains `host: String` and `port: int`.

- [ ] **Step 1: Write the failing focused test**

Extend `tests/run_multiplayer_menu_test.gd` to assert that ENet mode shows `%DirectJoin`, `%Endpoint`, and `%JoinDirect`, hides `%Refresh`, does not show the old discovery-unavailable text, and that endpoint parsing behaves exactly as follows:

```gdscript
_check(ENetNetworking.parse_endpoint("localhost:9999") == {"host": "localhost", "port": 9999}, "hostname endpoint was not parsed")
_check(ENetNetworking.parse_endpoint("127.0.0.1:9999") == {"host": "127.0.0.1", "port": 9999}, "IPv4 endpoint was not parsed")
_check(ENetNetworking.parse_endpoint("localhost").is_empty(), "missing port was accepted")
_check(ENetNetworking.parse_endpoint("localhost:0").is_empty(), "port zero was accepted")
_check(ENetNetworking.parse_endpoint("localhost:65536").is_empty(), "oversized port was accepted")
```

Add a local `_check(condition: bool, message: String)` helper that pushes the message and exits with status 1 when the condition is false.

- [ ] **Step 2: Run the focused test and verify RED**

Run `timeout 15s env XDG_DATA_HOME=/tmp/motus-multiplayer-menu-data XDG_CONFIG_HOME=/tmp/motus-multiplayer-menu-config godot --headless --path . --script res://tests/run_multiplayer_menu_test.gd`.

Expected: FAIL because `parse_endpoint`, `%DirectJoin`, `%Endpoint`, and `%JoinDirect` do not exist.

- [ ] **Step 3: Implement the minimum endpoint parser**

Add `ENetNetworking.parse_endpoint(endpoint: String) -> Dictionary` using `rfind(":")`, `strip_edges()`, `is_valid_int()`, and a `1..65535` range check. It returns `{"host": host, "port": endpoint_port}` or `{}`.

Update `join(endpoint: String)` to return `ERR_INVALID_PARAMETER` and emit `"ENTER AN ADDRESS AND PORT, E.G. localhost:9999"` for an empty parse result. Otherwise call `create_client(parsed.host, parsed.port)` and report the full endpoint as the session ID.

- [ ] **Step 4: Add the native Godot controls**

In `scenes/ui/multiplayer_menu.tscn`, add a `%DirectJoin` `HBoxContainer` under the Co-op tab containing a `%Endpoint` `LineEdit` with placeholder `ADDRESS:PORT` and a `%JoinDirect` button labelled `JOIN`.

In `multiplayer_menu.gd`, connect `%JoinDirect.pressed` and `%Endpoint.text_submitted` to `_join_direct()`. It validates with `ENetNetworking.parse_endpoint()`, displays `"ENTER AN ADDRESS AND PORT, E.G. localhost:9999"` when invalid, and otherwise calls the existing `_join(%Endpoint.text.strip_edges())`. In `open()`, show `%DirectJoin` and hide `%Refresh` in ENet mode; reverse both in Steam mode. Use `ADDRESS:PORT` as the ENet status prompt.

- [ ] **Step 5: Run focused and networking checks and verify GREEN**

Run the focused menu test, `bash tests/run_enet_pair_smoke.sh`, the existing `tests/run_network_manager_test.gd` headless command, and `git diff --check`.

Expected: all commands exit 0 with no new parser, scene, or networking errors.

- [ ] **Step 6: Commit the implementation**

Stage only the four implementation/test files and commit with `feat: add direct ENet joining`.
