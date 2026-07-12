class_name CheckpointToggle
extends Area2D

signal state_changed(toggle: CheckpointToggle, is_active: bool)

@export var checkpoint_state_id: StringName = &"section_toggle"
@export var display_name: String = "SECTION LATCH"
@export var starts_active: bool = false

var player_in_range: bool = false
var is_active: bool = false
var prompt_device: StringName = &"keyboard_mouse"

@onready var core: Polygon2D = %Core
@onready var ring: Line2D = %Ring
@onready var prompt_label: Label = %PromptLabel
@onready var status_label: Label = %StatusLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	LocalizationManager.language_changed.connect(_on_language_changed)
	is_active = starts_active
	prompt_label.visible = false
	refresh_prompt_for_device(InputDeviceManager.active_device)
	_refresh_visuals()


func _unhandled_input(event: InputEvent) -> void:
	if not player_in_range or not event.is_action_pressed(&"interact"):
		return
	set_active(not is_active, true)
	get_viewport().set_input_as_handled()


func get_checkpoint_state_id() -> StringName:
	return checkpoint_state_id


func get_default_checkpoint_state() -> Dictionary:
	return {"active": starts_active}


func capture_checkpoint_state() -> Dictionary:
	return {"active": is_active}


func restore_checkpoint_state(state: Dictionary) -> void:
	set_active(bool(state.get("active", starts_active)), false)


func set_active(value: bool, emit_change: bool) -> void:
	if is_active == value:
		_refresh_visuals()
		return
	is_active = value
	_refresh_visuals()
	if emit_change:
		state_changed.emit(self, is_active)


func refresh_prompt_for_device(device_name: StringName) -> void:
	prompt_device = device_name
	prompt_label.text = LocalizationManager.text(
		&"toggle.prompt_gamepad" if prompt_device == &"gamepad" else &"toggle.prompt_keyboard"
	)


func _on_language_changed(_language: StringName) -> void:
	refresh_prompt_for_device(prompt_device)
	_refresh_visuals()


func _on_body_entered(body: Node2D) -> void:
	if not (body is PlayerController):
		return
	player_in_range = true
	prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if not (body is PlayerController):
		return
	player_in_range = false
	prompt_label.visible = false


func _refresh_visuals() -> void:
	if not is_node_ready():
		return
	var localized_name := LocalizationManager.token(display_name)
	if is_active:
		core.color = Color(0.31, 0.91, 0.85, 1.0)
		ring.default_color = Color(0.53, 1.0, 0.91, 0.95)
		status_label.text = "%s\n%s" % [localized_name, LocalizationManager.text(&"token.on")]
		status_label.add_theme_color_override("font_color", Color(0.53, 1.0, 0.91, 1.0))
	else:
		core.color = Color(0.66, 0.12, 0.20, 1.0)
		ring.default_color = Color(1.0, 0.38, 0.32, 0.88)
		status_label.text = "%s\n%s" % [localized_name, LocalizationManager.text(&"token.off")]
		status_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42, 1.0))
