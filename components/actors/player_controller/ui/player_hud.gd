extends Control

@export var minimap_rect: TextureRect

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_process(is_multiplayer_authority())
	set_process_unhandled_input(is_multiplayer_authority())
	%PauseMenu.closed.connect($Crosshair.show)
	var minimap_viewport: SubViewport = get_node("../../MinimapSubview")
	if minimap_rect:
		minimap_rect.texture = minimap_viewport.get_texture()

func _unhandled_input(event: InputEvent) -> void:
	if is_multiplayer_authority() and event.is_action_pressed("menu") and not %PauseMenu.visible:
		$Crosshair.hide()
		%PauseMenu.open()
		get_viewport().set_input_as_handled()
