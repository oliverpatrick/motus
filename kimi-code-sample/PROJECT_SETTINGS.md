# Required Project Settings

## Input Map

Add these actions in **Project Settings > Input Map**:

### Movement
```
move_forward:
  - Key: W
  - Key: Up
  - Joypad Axis: Left Y- (Negative)

move_back:
  - Key: S
  - Key: Down
  - Joypad Axis: Left Y+ (Positive)

move_left:
  - Key: A
  - Key: Left
  - Joypad Axis: Left X- (Negative)

move_right:
  - Key: D
  - Key: Right
  - Joypad Axis: Left X+ (Positive)
```

### Actions
```
jump:
  - Key: Space
  - Joypad Button: Bottom Action (A/Cross)

crouch:
  - Key: Ctrl
  - Key: C
  - Joypad Button: Left Stick Press

sprint:
  - Key: Shift
  - Joypad Button: Left Shoulder

climb:
  - Key: E
  - Joypad Button: Top Action (Y/Triangle)
```

### Camera
```
toggle_view:
  - Key: V
  - Joypad Button: Right Stick Press
```

### Debug (Editor Only)
```
debug_kill:
  - Key: K

debug_heal:
  - Key: H

debug_damage:
  - Key: J

debug_teleport:
  - Key: T
```

## Physics Settings

**Project Settings > Physics > 3D:**

```
Default Gravity: 9.8 (or your preference)
Default Gravity Vector: (0, -1, 0)
```

## Layer Names

**Project Settings > Layer Names > 3D Physics:**

```
Layer 1: World
Layer 2: Player
Layer 3: Water
Layer 4: Climbable
Layer 5: Interactable
```

**Project Settings > Layer Names > 3D Render:**

```
Layer 1: World
Layer 2: ThirdPersonMesh
Layer 3: FirstPersonMesh
```

## Autoload (Singletons)

**Project Settings > Autoload:**

```
NetworkManager: res://scripts/network_manager.gd
```

## Display Settings (Recommended)

```
Window > Size > Viewport Width: 1920
Window > Size > Viewport Height: 1080
Window > Size > Mode: Fullscreen (or Maximized)
Rendering > Anti Aliasing > MSAA 3D: 2x or 4x
```
