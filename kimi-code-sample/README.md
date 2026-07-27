# Godot Networked Player Controller

A production-ready, networked player controller for Godot 4.x featuring toggleable first/third person views, configurable animation sets, and a comprehensive state machine.

## Features

### Movement States
- **Idle** - Standing still with breathing animation
- **Walk** - Standard movement at `walk_speed`
- **Run** - Faster movement at `run_speed`
- **Sprint** - Maximum speed with stamina system, FOV zoom, and speed lines
- **Crouch** - Reduced height, slower speed, obstacle check for standing
- **Jump** - Variable height jump with early release cutoff
- **Climb** - Ladder climbing and mantling over obstacles
- **Fall** - Standard falling with air control
- **Freefall** - High-speed falling with parachute deploy option
- **Swim** - Surface swimming with buoyancy
- **Dive** - Underwater movement with oxygen system
- **Dead** - Death state with respawn timer

### Camera System
- **First Person**: Arms/weapons visible, full camera control
- **Third Person**: Full body visible, camera collision avoidance, adjustable distance
- **Dynamic FOV**: Changes based on movement speed (75° walk → 90° sprint)
- **Smooth Transitions**: All camera changes are interpolated

### Animation System
- **Configurable Animation Sets**: Separate animations for FP and TP via `AnimationConfig` resource
- **State-Based Playback**: Automatic animation selection based on current state
- **Speed Scaling**: Animation playback speed matches movement velocity
- **Easy Integration**: Drop-in resource for any animation library

### Networking
- **Multiplayer Synchronized**: Uses `MultiplayerSynchronizer` for state replication
- **Client-Side Prediction**: Optional predicted movement for responsive feel
- **Authority-Based**: Clear separation between local authority and remote puppets
- **State Interpolation**: Smooth remote player movement

### Health System
- Damage/healing with signals
- Fall damage calculation
- Drowning damage when oxygen depletes
- Configurable respawn with timer
- Visual health bar with color states

## File Structure

```
godot_networked_player/
├── player_controller.gd      # Main controller (attach to CharacterBody3D)
├── player_state_machine.gd   # State machine manager
├── player_state.gd           # Base state class
├── player_states.gd          # All state implementations
├── animation_config.gd       # Animation configuration resource
├── animation_set.gd          # Runtime animation mapping
├── network_manager.gd        # Multiplayer session manager
├── player_hud.gd             # In-game HUD
├── example_usage.gd          # Demo scene script
├── INPUT_MAP.md              # Required input actions
└── SCENE_SETUP.md            # Scene setup guide
```

## Quick Start

1. **Copy files** to your project's script folder
2. **Configure Input Map** (see INPUT_MAP.md)
3. **Create player scene** with required nodes (see SCENE_SETUP.md)
4. **Attach `player_controller.gd`** to your CharacterBody3D
5. **Create AnimationConfig resource** and assign animation names
6. **Add NetworkManager as autoload** for multiplayer

### Minimal Setup

```gdscript
# In your player scene's _ready():
extends PlayerController

func _ready():
    super._ready()
    # Custom initialization here
```

## Configuration

All behavior is configurable via exported variables in the inspector:

| Category | Variables |
|----------|-----------|
| Movement Speeds | walk_speed, run_speed, sprint_speed, crouch_speed, climb_speed, swim_speed, dive_speed |
| Physics | acceleration, deceleration, jump_force, gravity_multiplier |
| Camera | mouse_sensitivity, tp_camera_distance, fov_walk/run/sprint |
| Health | max_health, respawn_time, fall_damage_threshold |
| Detection | ground_check_distance, climb_check_distance, water_check_offset |

## State Transitions

```
                    ┌─────────┐
         ┌─────────►│  IDLE   │◄────────┐
         │          └────┬────┘         │
    stop moving    move   │   crouch    stand
         │          ▼     ▼     │        │
         │    ┌─────────┐ ┌─────────┐   │
         └───►│  WALK   │ │ CROUCH  ├───┘
              └────┬────┘ └────┬────┘
            shift  │      move  │
              ▼    ▼           ▼
         ┌─────────┐     ┌─────────┐
         │  RUN    │     │CROUCH   │
         └────┬────┘     │  WALK   │
         shift│          └────┬────┘
              ▼               │
         ┌─────────┐          │
         │ SPRINT  │◄─────────┘
         └────┬────┘
         space │
              ▼
         ┌─────────┐
         │  JUMP   │
         └────┬────┘
    velocity.y < 0
              ▼
         ┌─────────┐    fast fall    ┌─────────┐
    ┌───►│  FALL   │────────────────►│FREE FALL│
    │    └────┬────┘                 └────┬────┘
    │ground   │                      ground│
    └─────────┘                           └────┘

    All states ──► CLIMB (when near climbable + E pressed)
    All states ──► SWIM (when in water)
    All states ──► DIVE (when submerged)
    All states ──► DEAD (when health <= 0)
```

## Network Architecture

```
Server (Authority)
  │
  ├── Receives inputs from all clients
  ├── Simulates physics for all players
  ├── Sends state snapshots to clients
  └── 20-60 Hz tick rate

Client (Predicted)
  │
  ├── Predicts local movement immediately
  ├── Sends inputs to server
  ├── Receives server state
  └── Reconciles prediction vs server

Client (Puppet/Remote)
  │
  ├── Receives server state
  └── Interpolates between states
```

## License

MIT License - Use freely in personal and commercial projects.
