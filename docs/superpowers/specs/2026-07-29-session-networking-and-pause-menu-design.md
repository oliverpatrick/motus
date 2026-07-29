# Session Networking and Pause Menu Design

## Scope

Add composed multiplayer session handling, a Steam session browser, and an in-game pause menu. Steam is the preferred transport when available; ENet is the local/debug fallback. ENet game discovery, a master server, direct-IP joining, competitive play, and new-game gameplay remain out of scope.

## Settings and automatic hosting

General Options adds:

- **Allow Session Joining**: checkbox, enabled by default.
- **Session Visibility**: Private or Public, Private by default.

Starting Test Level automatically creates a session when joining is enabled. It creates a Steam lobby when Steam is available and otherwise starts an ENet server. With joining disabled, Test Level runs locally without advertising a session. A Private Steam lobby permits Steam friends and invitees to join but is excluded from public lobby searches; a Public lobby is discoverable.

The settings use the existing settings service and participate in Accept, Back, Restore Defaults, and persistence behavior.

## Networking composition

`NetworkManager` is an autoload facade for session state. It selects and composes either `SteamNetworking` or `ENetNetworking`, exposes host, join, leave, refresh, and invite operations, and forwards transport-neutral session and player signals. It does not spawn scene players or render UI.

`SteamNetworking` owns Steam initialization checks, lobby creation/join/leave, public lobby queries, lobby metadata, friend/invite access, and the Steam multiplayer peer. `ENetNetworking` owns ENet peer creation, hosting, joining primitives, and peer lifecycle signals. Both expose the small operation/signal surface consumed by `NetworkManager`; no abstract base class or factory is added.

If Steam is unavailable, hosting falls back to ENet. The Co-op browser does not list ENet games and clearly reports that ENet discovery is unavailable.

## Multiplayer menu

Selecting Multiplayer on the main menu opens a composed multiplayer screen:

- Co-op tab enabled.
- Competitive tab visible but disabled.
- Co-op contains a scrollable Steam lobby list.
- Each public lobby row shows host name, player count, privacy, and Join.
- A refresh action re-queries Steam lobbies.
- When Steam is unavailable or no public games exist, the list shows an appropriate empty state.

Joining a lobby transitions to Test Level after the transport reports a successful connection. Hosting is not initiated from this screen; Test Level/New Game automatic hosting is controlled exclusively by the General setting.

## Level session and player spawning

A reusable `multiplayer_session.tscn` is composed under Test Level's `Game` node. It owns:

- `Players`, the parent for network player instances.
- `SpawnPoint`, the initial transform for joined players.
- `MultiplayerSpawner`, configured for the existing player-controller scene.

The server creates one player named with its peer ID when a peer joins, assigns that peer multiplayer authority, and places it at `SpawnPoint`. Existing peers and the host receive the replicated player through `MultiplayerSpawner`. The server removes the corresponding player when a peer disconnects. Offline play creates peer `1` locally through the same session component.

Only the authoritative player processes input and displays its camera and HUD.

## Pause menu

A reusable `pause_menu.tscn` is composed beneath `PlayerHUD`. The local authoritative player toggles it with the `menu` action. Opening it releases the mouse and pauses local gameplay; closing it restores capture. Remote player HUDs remain hidden and cannot pause the local client.

The pause menu contains:

- Resume.
- Options, embedding the existing `options_menu.tscn` unchanged as the shared settings UI.
- Online tab showing active transport, host, visibility, lobby/session ID, and player count.
- Invite Friends in the footer, visible only during an active Steam lobby.
- Leave Session / Main Menu.

Invite Friends opens Steam's invite overlay. Leaving closes the active transport session, clears the multiplayer peer, and returns to the main menu.

## Failure handling

- Steam calls are guarded by Steam availability and initialization checks.
- Failed host/join operations return the UI to an actionable state and expose an error message.
- Duplicate peer/player events are ignored by peer-ID node naming.
- A disconnected session removes replicated players and clears session metadata.
- ENet bind/connect failures close their partial peer before reporting failure.

## Verification

- Headless ENet pair test: host, connect, spawn both players at the spawn point, disconnect, and remove the departed player.
- Headless scene checks: Test Level contains the session component; player HUD contains Pause Menu and shared Options instance; remote authority hides camera/HUD.
- Settings test: joinability defaults to enabled, visibility defaults to Private, and Accept/Back/Defaults persist correctly.
- Steam wrapper checks run only when Steam is available; otherwise tests verify the guarded unavailable state and do not require Steam callbacks.
