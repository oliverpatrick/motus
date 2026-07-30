extends Camera3D

var player: PlayerController


func _ready() -> void:
	player = get_node("../..") as PlayerController


func _physics_process(_delta: float) -> void:
	global_position = Vector3(
		player.global_position.x,
		50.0,
		player.global_position.z
	)
	rotation.y = player.rotation.y
