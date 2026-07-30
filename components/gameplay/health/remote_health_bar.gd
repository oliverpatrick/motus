class_name RemoteHealthBar
extends Sprite3D

@export var health: HealthComponent
@export var viewport: SubViewport
@export var progress_bar: ProgressBar
@export var world_offset := Vector3(0.0, 2.15, 0.0)
@export var bar_size := Vector2i(200, 20)
@export_range(0.0001, 0.1, 0.0001) var pixel_scale := 0.002
@export var fill_color := Color(0.15, 0.85, 0.25)
@export var background_color := Color(0.12, 0.12, 0.12, 0.85)
@export var auto_hide := true
@export_range(0.1, 60.0, 0.1) var hide_after_seconds := 10.0

var _last_health: float
var _hide_timer := Timer.new()


func _ready() -> void:
	position = world_offset
	pixel_size = pixel_scale
	viewport.size = bar_size
	texture = viewport.get_texture()
	progress_bar.add_theme_stylebox_override("fill", _style(fill_color))
	progress_bar.add_theme_stylebox_override("background", _style(background_color))
	_last_health = health.current
	_update(health.current, health.maximum)
	visible = false
	if not is_multiplayer_authority():
		health.changed.connect(_update)
	add_child(_hide_timer)
	_hide_timer.one_shot = true
	_hide_timer.timeout.connect(hide)


func _update(current: float, maximum: float) -> void:
	progress_bar.max_value = maximum
	progress_bar.value = current
	if current < _last_health and not is_multiplayer_authority():
		show()
		if auto_hide:
			_hide_timer.start(hide_after_seconds)
	_last_health = current


func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style
