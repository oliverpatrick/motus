extends Control

@export var minimap_rect: TextureRect

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var authority := is_multiplayer_authority()
	set_process(authority)
	set_process_unhandled_input(authority)
	%PauseMenu.closed.connect($Crosshair.show)
	if authority:
		NetworkManager.player_joined.connect(func(display_name: String) -> void: notify("%s joined" % display_name))
		NetworkManager.player_died.connect(func(display_name: String) -> void: notify("%s was erased" % display_name))
	var minimap_viewport: SubViewport = get_node("../../MinimapSubview")
	if minimap_rect:
		minimap_rect.texture = minimap_viewport.get_texture()

func _unhandled_input(event: InputEvent) -> void:
	if is_multiplayer_authority() and event.is_action_pressed("menu") and not %PauseMenu.visible:
		$Crosshair.hide()
		%PauseMenu.open()
		get_viewport().set_input_as_handled()


func set_erased_visible(value: bool) -> void:
	%Erased.visible = value


func notify(message: String) -> void:
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	%Notifications.add_child(label)
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(label):
		label.queue_free()
