# Composite Camera and Mouse Capture Implementation Plan

**Goal:** Restore camera/pause behavior and add authoritative FP/TP switching through composed components.

- Add `mouse_capture_component.gd` under player components with `capture_mouse()` and `release_mouse()`.
- Add `change_camera` to InputMap with V/right-stick-click defaults and to remapping persistence/UI.
- Wire existing CameraController exports, add FP camera/dummy mesh, and make CameraController switch cameras and local mesh visibility.
- Inject MouseCaptureComponent into CameraController and PauseMenu; remove their direct `Input.mouse_mode` writes.
- Keep remote CharacterMesh visible and FP dummy hidden.
- Do not run tests by user request; perform source/diff inspection only.
