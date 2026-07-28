# Steam Player Tags

## Behavior

- Rename `_show_menu`'s parameter to `show_menu` to avoid shadowing `CanvasItem.is_visible()`.
- Hide `PlayerTag/Name` for the locally controlled player.
- Hide all player tags when `NetworkManager.active_transport` is not Steam.
- Under Steam, show each remote player's Steam persona name.

## Data flow

Each player's authority reads its own name from `Steam.getPersonaName()` and submits it to the server. The server stores the name on that player and broadcasts it reliably. When a peer connects, the server resends stored names so the late joiner receives existing tags.

The player controller owns this behavior because it already establishes multiplayer authority and distinguishes local from remote players. No new manager or scene is needed.

## Validation

Extend the existing smoke check to verify the tag nodes exist and that non-Steam sessions keep them hidden. Exercise Steam name relay through the existing two-process multiplayer smoke test where available.
