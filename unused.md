 Based on the current main-scene dependency graph, these are deadweight.

  Definitely unreachable at runtime:

  - addons/road-generator/ — 6.3 MB, 117 files
  - addons/terrain_3d/ — 52 MB, 163 files
  - sound/kenney_impact-sounds/ — 1.8 MB, 261 files
  - scripts/utilities/
  - scripts/environment.gd
  - scenes/ui/menu.tscn
  - scenes/ui/scene_context.tscn
  - scenes/ui/ui_audio_button.tscn
  - scenes/ui/ui_logo.tscn
  - scenes/ui/ui_menu_button.tscn
  - Their corresponding scripts:
      - scripts/ui_menu.gd
      - scripts/ui_audio_button.gd
      - scripts/ui_button.gd

  - Empty folders:
      - components/actors/npcs/
      - components/cameras/
      - components/gameplay/
      - themes/

  Unused assets:

  - assets/materials/prototype_dark.tres
  - assets/materials/prototype_red.tres
  - All prototype textures except:
      - Light/texture_02.png
      - Light/texture_08.png
      - Orange/texture_08.png

  - Three voice_male_b_effort_jump_*.wav files
  - assets/models/universal_animation_library/Godot_Setup.png

  Development-only rather than runtime content:

  - docs/superpowers/
  - tests/

  Keep:

  - addons/godotsteam/ — required for Steam initialization
  - assets/models/universal_animation_library/UAL1.glb
  - The seven concrete footstep WAV files
  - scenes/ui/ui_connection.tscn
  - scenes/ui/ui_tooltip.tscn
  - Player, character, box, stairs, wall, environment, materials blue/light/
    orange

  - NetworkManager, SceneContext, game, connection UI, and player-controller
    scripts
  them only if you do not intend to use Terrain3D or the road editor later;
  they are unreachable now but could be retained as editor tooling. No files
  were deleted.