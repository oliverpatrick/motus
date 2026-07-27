extends Node3D

## Example usage and testing script for the networked player controller.
## Attach this to your main scene to test all features.

@onready var player: PlayerController = $Player
@onready var network_manager: NetworkManager = $NetworkManager

func _ready() -> void:
	print("=== Networked Player Controller Demo ===")
	print("Controls:")
	print("  WASD      - Move")
	print("  Space     - Jump")
	print("  Shift     - Sprint")
	print("  Ctrl/C    - Crouch")
	print("  E         - Climb (when near climbable)")
	print("  V         - Toggle First/Third Person")
	print("  F3        - Toggle Debug Panel")
	print("  Escape    - Release Mouse")
	print("")

	# Setup test environment
	_setup_test_environment()

	# Connect to player signals for logging
	if player:
		player.state_changed.connect(_on_player_state_changed)
		player.view_mode_changed.connect(_on_view_mode_changed)
		player.health_changed.connect(_on_health_changed)
		player.died.connect(_on_player_died)
		player.respawned.connect(_on_player_respawned)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Debug commands
	if OS.has_feature("editor"):
		if event.is_action_pressed("debug_kill"):
			if player:
				player.take_damage(999)

		if event.is_action_pressed("debug_heal"):
			if player:
				player.heal(100)

		if event.is_action_pressed("debug_damage"):
			if player:
				player.take_damage(20)

		if event.is_action_pressed("debug_teleport"):
			if player:
				player.position = Vector3(0, 10, 0)

func _setup_test_environment() -> void:
	# Create ground
	var ground = StaticBody3D.new()
	ground.name = "Ground"

	var ground_mesh = MeshInstance3D.new()
	var plane_mesh = PlaneMesh.new()
	plane_mesh.size = Vector2(100, 100)
	ground_mesh.mesh = plane_mesh
	ground.add_child(ground_mesh)

	var ground_collision = CollisionShape3D.new()
	var ground_shape = BoxShape3D.new()
	ground_shape.size = Vector3(100, 1, 100)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.5
	ground.add_child(ground_collision)

	add_child(ground)

	# Create test platforms
	_create_platform(Vector3(5, 2, 0), Vector3(4, 0.5, 4))
	_create_platform(Vector3(-5, 4, 0), Vector3(4, 0.5, 4))
	_create_platform(Vector3(0, 6, 5), Vector3(4, 0.5, 4))

	# Create climbable wall
	_create_climbable_wall(Vector3(8, 0, 0), Vector3(2, 4, 0.5))

	# Create water body
	_create_water_body(Vector3(-8, -1, 0), Vector3(6, 3, 6))

	# Create spawn point
	var spawn = Marker3D.new()
	spawn.name = "SpawnPoint"
	spawn.add_to_group("spawn_points")
	spawn.position = Vector3(0, 2, 0)
	add_child(spawn)

func _create_platform(pos: Vector3, size: Vector3) -> void:
	var platform = StaticBody3D.new()
	platform.position = pos

	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh.mesh = box
	platform.add_child(mesh)

	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	platform.add_child(collision)

	add_child(platform)

func _create_climbable_wall(pos: Vector3, size: Vector3) -> void:
	var wall = StaticBody3D.new()
	wall.position = pos
	wall.add_to_group("climbable")
	wall.collision_layer = 1 | (1 << 4)  # Default + Climbable

	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh.mesh = box

	# Visual indicator
	var material = StandardMaterial3D.new()
	material.albedo_color = Color.BROWN
	mesh.material_override = material

	wall.add_child(mesh)

	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	wall.add_child(collision)

	add_child(wall)

func _create_water_body(pos: Vector3, size: Vector3) -> void:
	var water = Area3D.new()
	water.position = pos
	water.add_to_group("water")
	water.collision_layer = 1 << 3  # Water layer

	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mesh.mesh = box

	# Water material
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.4, 0.8, 0.6)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.1
	mesh.material_override = material

	water.add_child(mesh)

	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	water.add_child(collision)

	add_child(water)

# Signal callbacks for logging
func _on_player_state_changed(old_state: String, new_state: String) -> void:
	print("[STATE] %s -> %s" % [old_state, new_state])

func _on_view_mode_changed(mode: PlayerController.ViewMode) -> void:
	var mode_name = "First Person" if mode == PlayerController.ViewMode.FIRST_PERSON else "Third Person"
	print("[VIEW] Switched to %s" % mode_name)

func _on_health_changed(current: float, max_health: float) -> void:
	print("[HEALTH] %.0f/%.0f" % [current, max_health])

func _on_player_died() -> void:
	print("[DEATH] Player died!")

func _on_player_respawned() -> void:
	print("[RESPAWN] Player respawned!")
