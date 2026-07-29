class_name WeaponWheel
extends Control

const DEADZONE := 0.35
const WHEEL_RADIUS := 160.0
const LABEL_SIZE := Vector2(132.0, 40.0)
const HIGHLIGHT_COLOR := Color(1.0, 0.82, 0.4)
const NORMAL_COLOR := Color.WHITE

@export var equipment: EquipmentComponent

@onready var _selected_label: Label = $SelectedLabel
@onready var _slot_labels: Control = $SlotLabels

var _labels: Array[Label] = []
var _mouse_direction := Vector2.ZERO
var _highlighted_slot := 0
var _has_direction := false

var is_open: bool:
	get:
		return visible


func _ready() -> void:
	var authority := is_multiplayer_authority()
	set_process(authority)
	set_process_unhandled_input(authority)
	if equipment == null:
		return
	for slot in equipment.slots:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.size = LABEL_SIZE
		label.text = slot.display_name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_slot_labels.add_child(label)
		_labels.append(label)
	_call_deferred("_layout_labels")
	_update_selection(equipment.selected_slot)


func _process(_delta: float) -> void:
	if not visible or equipment == null:
		return
	var stick := Input.get_vector("weapon_wheel_left", "weapon_wheel_right", "weapon_wheel_up", "weapon_wheel_down")
	var direction := stick if stick.length() >= DEADZONE else _mouse_direction
	if direction.length() >= DEADZONE:
		_update_selection(_direction_to_slot(direction))
		_has_direction = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weapon_wheel") and not event.is_echo():
		_open()
	elif event.is_action_released("weapon_wheel"):
		_close()
	elif visible and event is InputEventMouseMotion:
		_mouse_direction = (_mouse_direction + event.relative / WHEEL_RADIUS).limit_length(1.0)


func _open() -> void:
	if equipment == null:
		return
	_mouse_direction = Vector2.ZERO
	_highlighted_slot = equipment.selected_slot
	_has_direction = false
	visible = true
	_update_selection(_highlighted_slot)


func _close() -> void:
	if not visible:
		return
	if equipment != null and _has_direction:
		equipment.select(_highlighted_slot)
	visible = false


func _layout_labels() -> void:
	var center := _slot_labels.size / 2.0
	for index in _labels.size():
		var angle := TAU * index / _labels.size()
		_labels[index].position = center + Vector2(sin(angle), -cos(angle)) * WHEEL_RADIUS - LABEL_SIZE / 2.0


func _direction_to_slot(direction: Vector2) -> int:
	if _labels.is_empty():
		return 0
	return posmod(roundi((atan2(direction.y, direction.x) + PI / 2.0) / TAU * _labels.size()), _labels.size())


func _update_selection(index: int) -> void:
	if _labels.is_empty():
		return
	_highlighted_slot = clampi(index, 0, _labels.size() - 1)
	for label_index in _labels.size():
		_labels[label_index].add_theme_color_override("font_color", HIGHLIGHT_COLOR if label_index == _highlighted_slot else NORMAL_COLOR)
	_selected_label.text = equipment.slots[_highlighted_slot].display_name
