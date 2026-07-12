class_name CheckpointShard
extends Area2D

signal collected(shard: CheckpointShard, point_value: int)

@export var checkpoint_state_id: StringName = &"checkpoint_shard"
@export var point_value: int = 10
@export var display_name: String = "CONSENSUS SHARD"

var is_collected: bool = false
var pulse_time: float = 0.0

@onready var visual_root: Node2D = %VisualRoot
@onready var status_label: Label = %StatusLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_collected_state(false)


func _process(delta: float) -> void:
	if is_collected:
		return
	pulse_time += delta
	visual_root.rotation = sin(pulse_time * 2.2) * 0.08
	visual_root.scale = Vector2.ONE * (1.0 + sin(pulse_time * 3.4) * 0.04)


func get_checkpoint_state_id() -> StringName:
	return checkpoint_state_id


func get_default_checkpoint_state() -> Dictionary:
	return {"collected": false}


func capture_checkpoint_state() -> Dictionary:
	return {"collected": is_collected}


func restore_checkpoint_state(state: Dictionary) -> void:
	_apply_collected_state(bool(state.get("collected", false)))


func _on_language_changed(_language: StringName) -> void:
	_refresh_label()


func _refresh_label() -> void:
	if not is_node_ready():
		return
	status_label.text = LocalizationManager.format_text(&"object.shard_pickup", [
		point_value,
		LocalizationManager.token(display_name),
	])


func _on_body_entered(body: Node2D) -> void:
	if is_collected or not (body is PlayerController):
		return
	_apply_collected_state(true)
	collected.emit(self, point_value)


func _apply_collected_state(value: bool) -> void:
	is_collected = value
	monitoring = not is_collected
	monitorable = not is_collected
	visual_root.visible = not is_collected
	status_label.visible = not is_collected
	_refresh_label()
	if not is_collected:
		visual_root.rotation = 0.0
		visual_root.scale = Vector2.ONE
