# Composite Camera and Mouse Capture Design

The player composes one `MouseCaptureComponent` and one `CameraController`. The mouse component is the sole writer of `Input.mouse_mode`; authoritative cameras request capture at startup, and Pause Menu requests release/open and capture/resume.

`CameraController` owns the existing third-person SpringArm camera plus a new eye-height first-person camera. The `change_camera` InputMap action defaults to V and right-stick click. Only the authoritative player switches views. First person hides the local `CharacterMesh` and shows a temporary local dummy mesh; third person reverses that. Remote players always show `CharacterMesh` and never show the dummy.

Pause Menu receives the mouse component through an exported scene reference. It remains process-always, releases on open, recaptures on close, and keeps the existing shared Options flow. Direct mouse-mode writes are removed from camera and pause scripts.

No production arms asset, camera persistence setting, transition animation, or camera-state replication is included.
