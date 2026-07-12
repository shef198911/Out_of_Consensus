class_name EchoNode
extends Area2D

signal synchronization_requested(echo_node: EchoNode)

@export var checkpoint_id: StringName = &"echo_node"
@export var display_name: String = "ECHO NODE"

var player_in_range: bool = false
var is_synchronized: bool = false

@onready var core: Polygon2D = %Core
@onready var ring: Line2D = %Ring
@onready var prompt_label: Label = %PromptLabel
@onready var status_label: Label = %StatusLabel
@onready var respawn_point: Marker2D = %RespawnPoint


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	prompt_label.visible = false
	_refresh_visuals()


func _process(delta: float) -> void:
	if is_synchronized:
		core.rotation += delta * 0.72


func _unhandled_input(event: InputEvent) -> void:
	if not player_in_range:
		return
	if not event.is_action_pressed(&"interact"):
		return

	synchronization_requested.emit(self)
	get_viewport().set_input_as_handled()


func set_synchronized(value: bool) -> void:
	is_synchronized = value
	_refresh_visuals()


func get_respawn_position() -> Vector2:
	return respawn_point.global_position


func refresh_prompt_for_device(device_name: StringName) -> void:
	if device_name == &"gamepad":
		prompt_label.text = "Y: SYNCHRONIZE"
	else:
		prompt_label.text = "F: SYNCHRONIZE"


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

	if is_synchronized:
		core.color = Color(0.31, 0.91, 0.85, 1.0)
		ring.default_color = Color(0.53, 1.0, 0.91, 0.95)
		status_label.text = "%s\nSYNCHRONIZED" % display_name
		status_label.add_theme_color_override("font_color", Color(0.53, 1.0, 0.91, 1.0))
	else:
		core.color = Color(0.47, 0.33, 1.0, 1.0)
		ring.default_color = Color(0.67, 0.58, 1.0, 0.82)
		status_label.text = "%s\nOFFLINE" % display_name
		status_label.add_theme_color_override("font_color", Color(0.72, 0.66, 1.0, 1.0))
