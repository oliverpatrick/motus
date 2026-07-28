# Steam Friends Lobby Browser

## Behavior

- In Steam mode, replace the address and port inputs with a scrollable list of joinable lobbies hosted by immediate Steam friends.
- Each lobby row shows the host's Steam persona name and a Join button.
- Provide Refresh, Host, Disconnect, and Copy Lobby ID actions.
- Copy uses the full Steam lobby ID as a reliable fallback.
- In ENet mode, retain the existing address, port, Host, Join, and Disconnect controls.

## Steam flow

GodotSteam is initialized without embedded callbacks. `NetworkManager._process()` calls `Steam.run_callbacks()` so lobby creation, listing, and joining callbacks are delivered reliably. Lobby creation uses `LOBBY_TYPE_FRIENDS_ONLY` and writes a project marker to lobby metadata.

A refresh applies the project-marker filter, requests visible lobbies, and emits only results whose owner passes `Steam.hasFriend(owner_id, Steam.FRIEND_FLAG_IMMEDIATE)`. The UI builds one native Godot row per result using the owner's `Steam.getFriendPersonaName()` value.

Join and list requests have timeouts that restore controls and show an error rather than hanging indefinitely. Return values from `SteamMultiplayerPeer.create_host()` and `create_client()` are checked before assigning the peer.

## Structure

- `NetworkManager` owns Steam callbacks, lobby discovery, filtering, connection state, and errors.
- `UIConnection` owns visibility and dynamic lobby rows.
- `ui_connection.tscn` contains the Steam browser controls and copy button.
- No backend, shortened-code mapping, or new dependency is added.

## Validation

Headless checks cover transport-specific control visibility, lobby row creation, copying state, and timeout/error transitions. Existing ENet single-process and pair smoke tests must remain green. Live friend-lobby discovery requires two Steam accounts and is verified manually.
