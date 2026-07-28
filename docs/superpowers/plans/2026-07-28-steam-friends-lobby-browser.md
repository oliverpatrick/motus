# Steam Friends Lobby Browser Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Steam's manual lobby-ID entry with a friends-only lobby browser while fixing stalled Steam callbacks and retaining copy-ID fallback.

**Architecture:** `NetworkManager` polls Steam callbacks, discovers and filters project lobbies, checks peer creation errors, and times out joins. `UIConnection` renders lobby rows using native controls and switches between Steam and ENet layouts.

**Tech Stack:** Godot 4.7, GDScript, GodotSteam 4.20.1.

## Global Constraints

- No backend or new dependency.
- Only immediate friends' project lobbies appear.
- ENet controls and behavior remain available.

---

### Task 1: Steam browser UI

**Files:**
- Modify: `scenes/ui/ui_connection.tscn`
- Modify: `scripts/ui_connection.gd`
- Test: `tests/network_smoke.gd`

- [ ] Add failing assertions for `%SteamBrowser`, `%LobbyList`, `%RefreshButton`, and `%CopyLobbyButton`, plus transport-specific visibility.
- [ ] Run the headless smoke suite and confirm those nodes are missing.
- [ ] Add the native controls, row rendering, join callbacks, refresh action, and clipboard action.
- [ ] Run the smoke suite and confirm UI checks pass.

### Task 2: Steam callbacks and lobby discovery

**Files:**
- Modify: `autoloads/network-manager.gd`
- Test: `tests/network_smoke.gd`

- [ ] Add failing interface checks for `lobbies_found` and `request_friend_lobbies()`.
- [ ] Initialize Steam with embedded polling disabled and call `Steam.run_callbacks()` in `_process()`.
- [ ] Create friends-only lobbies with a `motus` project marker; request matching lobbies and retain only immediate-friend owners.
- [ ] Recreate `SteamMultiplayerPeer` for every host/join, check returned errors, and time out stalled joins.
- [ ] Run the single-process and two-process ENet smoke suites, then verify no parse or shadow warnings.
