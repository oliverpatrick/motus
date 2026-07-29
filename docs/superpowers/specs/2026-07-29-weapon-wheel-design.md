# Weapon Wheel Design

## Scope

Add a client-authoritative eight-slot weapon wheel and a small data-driven equipment system. Only Unarmed has gameplay behaviour in this version: left click alternates the existing Jab and Cross animations. Other categories are selectable placeholders.

## Equipment

An `EquipmentComponent` on the player owns the eight ordered slots and the selected slot index. Each slot uses a lightweight `WeaponDefinition` resource containing its category, display name, and an optional equipped scene for future weapons.

The fixed slot order is:

0. Unarmed
1. Melee
2. Handgun
3. Submachine Gun
4. Assault Rifle
5. Shotgun
6. Special
7. Throwable

Unarmed is selected by default. The selected slot index is replicated from the owning client so remote peers can display the equipped category later.

## Weapon Wheel

`weapon_wheel.tscn` is instantiated beneath `PlayerHUD`. It reads the slot definitions from the local player's `EquipmentComponent` and displays all eight categories in a radial layout.

Holding `Tab` opens the wheel. Mouse position or the right thumbstick highlights a direction. Releasing `Tab` selects the highlighted slot. If no direction crosses the selection deadzone, the current slot remains selected.

The game and player movement continue while the wheel is open. Camera look and attacks are blocked until it closes. The wheel does not capture input for remote players.

## Unarmed Attack

Left click while Unarmed alternates `Punch_Jab.res` and `Punch_Cross.res`. Attacks are ignored while the wheel is open, during death, or while a previous punch animation is active.

The owning client chooses the punch and replicates the animation event so remote peers see it. This version adds no hit detection, damage, punch sounds, combo timing, or locomotion restrictions beyond what is required to play the animation cleanly.

## Networking

Equipment selection and punch choice are client-authoritative. Only the multiplayer authority reads weapon-wheel and attack input. The selected slot is persistent replicated state; punches are transient replicated events.

## Failure Handling

Missing optional weapon scenes leave their categories as valid placeholders. Missing equipment or HUD references disable the wheel safely. A missing punch animation must not interrupt locomotion.

## Verification

Only static inspection will be performed, per project instruction. No tests, game launches, commits, or pushes will be run.

## Deferred

Weapon models, inventory acquisition, ammo, damage, hit detection, sounds, individual weapon controls, and equipment persistence are outside this change.
