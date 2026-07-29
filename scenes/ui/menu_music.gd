extends AudioStreamPlayer

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"


func _ready() -> void:
	get_tree().scene_changed.connect(_sync_scene)
	_sync_scene.call_deferred()


func _sync_scene(scene: Node = get_tree().current_scene) -> void:
	if scene and scene.scene_file_path == MAIN_MENU:
		if not playing:
			play()
	else:
		stop()


func _on_finished() -> void:
	play()
