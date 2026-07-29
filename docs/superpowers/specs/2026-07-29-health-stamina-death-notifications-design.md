# Health, Stamina, Death, and Notifications Design

## Scope

Add reusable health and stamina components to the player, a node-based Death locomotion state, a five-second respawn flow, and local HUD messages for death and multiplayer events.

## Components

`HealthComponent` owns maximum and current health. It exposes damage, healing, and reset operations and emits a death signal once when health reaches zero.

`StaminaComponent` owns maximum and current stamina. Sprinting drains stamina; all other living states regenerate it. Sprinting is unavailable at zero stamina and becomes available again after stamina recovers.

Both values are client-authoritative player state and are included in the existing multiplayer synchronization configuration.

## Death and Respawn

Death is a child node of the existing locomotion state machine. The state stops horizontal movement and ignores locomotion input. The owning player enters Death when its health component emits its death signal.

On death, the animation tree enters a non-looping Death state backed by the existing `assets/animations/Death01.res` clip, and the local HUD displays `ERASED` in the center. The final death pose remains until respawn. After five seconds, the player returns to its original spawn transform, velocity is cleared, health and stamina reset to full, `ERASED` is hidden, and locomotion returns to Idle. Remote peers receive the replicated transform, component values, and state name.

No ragdoll, inventory loss, health bar, or stamina bar is included.

## Sprint Integration

The Sprint state drains stamina while active. If stamina reaches zero, locomotion falls back to Run. Stamina regenerates outside Sprint while the player is alive. Existing walk, run, crouch, jump, and fall behavior remains unchanged.

## Notifications

The local HUD gains a notification container aligned to the middle-right of the screen. Notifications stack vertically and each removes itself after four seconds.

The multiplayer session announces `<name> joined` when a player is spawned and `<name> was erased` when a player's health reaches zero. Notifications use the existing replicated player display name, falling back to the peer ID until a name is available. Each client displays the messages locally; notification UI itself is not replicated.

## Error Handling

Health and stamina values are clamped between zero and their configured maxima. Repeated damage while already dead does not restart the death timer. Respawn is performed only by the player's multiplayer authority.

## Verification Constraint

No automated or manual tests will be run, per the user's standing instruction. Only static source inspection will be used during implementation.
