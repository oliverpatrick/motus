# Steam Networking with ENet Fallback

## Objective

Remove all Fusion and Photon-specific integration from the project. Replace it with Godot's high-level multiplayer API, preferring Steam lobby/relay transport when Steam and `SteamMultiplayerPeer` are available and automatically falling back to ENet otherwise. Connect the third-person player controller to multiplayer authority and state replication.

## Transport Architecture

`NetworkManager` is an autoload and the only component that creates or closes multiplayer peers. On startup it attempts to initialize GodotSteam with the configured application ID and instantiate `SteamMultiplayerPeer`. If either dependency is unavailable or initialization fails, it selects ENet and reports the fallback through its status signal.

Hosting with Steam creates a public lobby and starts a Steam relay host after lobby creation succeeds. Joining with Steam accepts a numeric lobby ID, joins it, and connects to the lobby owner. ENet hosting listens on the configured port; ENet joining accepts an IP address and port. Disconnecting closes the active peer, leaves a Steam lobby when applicable, clears transport state, and emits one session-ended event.

The connection UI exposes Host, Join, and Disconnect operations. It displays whether Steam or ENet is active, the Steam lobby ID when hosting through Steam, and actionable connection errors. The address field acts as a Steam lobby ID in Steam mode and an IP address in ENet mode.

## Player Lifecycle and Authority

The server is the sole authority for player lifecycle. It creates one player for itself when hosting, creates a player when each peer connects, and removes that player when the peer disconnects. A `MultiplayerSpawner` replicates those additions and removals to clients.

Every player node is named with its peer ID before entering the scene tree and receives that peer ID as its multiplayer authority. Only the authoritative player reads movement, jump, and mouse input or activates its camera. Remote players do not process local input.

## State Replication

The controlling peer simulates its own character for responsive movement. It sends transform, velocity, and grounded state to the other peers using an unreliable ordered RPC suitable for frequent state updates. Remote peers interpolate toward received transforms and use replicated velocity/grounded values for animation blending.

Jump presentation uses a reliable call-local RPC so the initiating player and remote peers enter the jump animation once. Cameras remain local-only and are disabled for remote player instances.

## Project Cleanup

All Fusion types, singleton calls, comments, replication resources, spawners, logos, and Photon-branded character assets are removed. Scene and resource paths left stale by the project's directory reorganization are corrected when they affect loading. `project.godot` defines the main scene, `SceneContext` and `NetworkManager` autoloads, and the movement/jump input actions required by the controller.

Steam support remains optional at parse and startup time: the project loads without `SteamMultiplayerPeer`, then reports and uses ENet. GodotSteam itself remains because it is required by the preferred transport.

## Error Handling

Transport setup methods return Godot `Error` values and also emit human-readable failure/status signals. Failed Steam initialization does not prevent play; it changes the active transport to ENet. Failed connection attempts restore an offline peer. Disconnect and scene exit tolerate already-closed sessions and missing players.

## Verification

Verification includes:

- A case-insensitive repository scan showing no Fusion or Photon references outside generated Godot cache data.
- Godot headless project import and startup with no script parser or missing-resource errors.
- Automated checks for project wiring, required scene nodes, RPC authority declarations, and transport fallback behavior where the engine permits it.
- A host/client ENet smoke test using two headless Godot processes when supported by the project runtime.
- Manual Steam verification remains necessary on a Steam-authenticated machine with the separate `SteamMultiplayerPeer` extension installed.
