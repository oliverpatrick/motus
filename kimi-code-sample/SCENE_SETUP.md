# Scene Setup Guide

## Player Scene Structure (player.tscn)

```
PlayerController (CharacterBody3D)
├── CollisionShape3D          # Capsule collision
├── CameraPivot (Node3D)      # Rotates with mouse Y
│   └── Camera3D              # Actual camera
├── GroundCheck (RayCast3D)   # Ground detection
├── ClimbCheck (RayCast3D)    # Climb detection
├── WaterCheck (Area3D)       # Water detection
│   └── CollisionShape3D      # Sphere for water overlap
├── FPModel (Node3D)          # First person arms/weapons
│   └── ...                   # Visible only in FP mode
├── TPModel (Node3D)          # Third person full body
│   └── AnimationPlayer       # TP animations
│   └── ...                   # Visible only in TP mode
└── MultiplayerSynchronizer   # Network sync
```

## Layer Setup

| Layer | Purpose |
|-------|---------|
| 1     | Default / World |
| 2     | Third Person Mesh |
| 3     | First Person Mesh |
| 4     | Water |
| 5     | Climbable |

## Collision Masks
- Player: Layers 1, 4, 5
- Camera Collision: Layer 1
- WaterCheck Area: Layer 4

## Animation Setup

### First Person Animations (recommended)
- `fp_idle`        : Arms idle breathing
- `fp_walk`        : Arms sway walking
- `fp_run`         : Arms sway running
- `fp_sprint`      : Arms heavy breathing + sway
- `fp_crouch`      : Arms lowered idle
- `fp_crouch_walk` : Arms lowered walking
- `fp_jump`        : Arms raise up
- `fp_fall`        : Arms flail slightly
- `fp_freefall`    : Arms spread (skydiving)
- `fp_climb`       : Arms reaching up
- `fp_swim`        : Arms breaststroke
- `fp_dive`        : Arms streamlined
- `fp_dead`        : Arms drop

### Third Person Animations
- `idle`           : Standing idle
- `walk`           : Walking cycle
- `run`            : Running cycle
- `sprint`         : Sprinting cycle
- `crouch`         : Crouched idle
- `crouch_walk`    : Crouched walking
- `jump`           : Jump takeoff
- `fall`           : Falling loop
- `freefall`       : Skydiving pose
- `climb`          : Climbing cycle
- `swim`           : Swimming cycle
- `dive`           : Underwater swimming
- `death`          : Death animation

## World Setup

### Water Bodies
Create Area3D nodes with:
- CollisionShape3D (Box or custom shape)
- Add to group: "water"
- Layer: 4

### Climbable Surfaces
Create StaticBody3D or MeshInstance3D with:
- Add to group: "climbable"
- Layer: 5
- Ensure height is within `climb_height_check`

### Spawn Points
Create Marker3D nodes with:
- Add to group: "spawn_points"

## Network Setup

1. Add NetworkManager as autoload (Singleton)
2. Call from main menu:
   ```gdscript
   # Host
   NetworkManager.create_server(7777)

   # Join
   NetworkManager.join_server("127.0.0.1", 7777)
   ```
3. Player scene will auto-spawn for each connected peer

## Quick Start Script (main.gd)

```gdscript
extends Node3D

func _ready():
    # Capture mouse
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

    # Optional: Auto-host for testing
    if OS.has_feature("editor"):
        NetworkManager.create_server()

func _input(event):
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

    if event is InputEventMouseButton and event.pressed:
        if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
```
