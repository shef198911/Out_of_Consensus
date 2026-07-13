class_name EncounterController
extends Node2D

signal encounter_started(encounter: EncounterController)
signal encounter_completed(encounter: EncounterController)
signal encounter_reset(encounter: EncounterController)

@export var checkpoint_state_id: StringName = &"encounter"
@export var starts_completed: bool = false
@export var score_reward: int = 100
@export var lock_gates_on_start: bool = false
@export var emit_started_signal: bool = true
@export var status_ready_key: StringName = &"encounter.status_ready"
@export var status_active_key: StringName = &"encounter.status_locked"
@export var status_clear_key: StringName = &"encounter.status_clear"

var player: PlayerController
var projectile_container: Node2D
var is_active: bool = false
var is_completed: bool = false
var checkpoint_completed: bool = false
var last_defeated_global_position: Vector2 = Vector2.ZERO
var has_defeated_position: bool = false
var enemies: Array[Node] = []

@onready var activation_area: Area2D = %ActivationArea
@onready var enemies_root: Node = get_node("Enemies")
@onready var left_gate_collision: CollisionShape2D = get_node_or_null(
	"LeftGate/LeftGateCollision"
) as CollisionShape2D
@onready var right_gate_collision: CollisionShape2D = get_node_or_null(
	"RightGate/RightGateCollision"
) as CollisionShape2D
@onready var left_gate_visual: Polygon2D = get_node_or_null(
	"LeftGate/LeftGateVisual"
) as Polygon2D
@onready var right_gate_visual: Polygon2D = get_node_or_null(
	"RightGate/RightGateVisual"
) as Polygon2D
@onready var status_label: Label = get_node_or_null("StatusLabel") as Label


func _ready() -> void:
	_collect_enemies()
	activation_area.body_entered.connect(_on_activation_body_entered)
	LocalizationManager.language_changed.connect(_on_language_changed)
	for enemy: Node in enemies:
		if enemy.has_signal(&"defeated"):
			enemy.connect(&"defeated", _on_enemy_defeated)
	is_completed = starts_completed
	checkpoint_completed = starts_completed
	_apply_checkpoint_state(false)


func configure(p_player: PlayerController, p_projectile_container: Node2D) -> void:
	player = p_player
	projectile_container = p_projectile_container
	for enemy: Node in enemies:
		if enemy.has_method(&"configure"):
			enemy.call(&"configure", player, projectile_container)


func get_checkpoint_state_id() -> StringName:
	return checkpoint_state_id


func get_default_checkpoint_state() -> Dictionary:
	return {"completed": starts_completed}


func capture_checkpoint_state() -> Dictionary:
	return {"completed": is_completed}


func restore_checkpoint_state(state: Dictionary) -> void:
	var was_active_or_completed: bool = is_active or is_completed
	checkpoint_completed = bool(state.get("completed", starts_completed))
	is_completed = checkpoint_completed
	_apply_checkpoint_state(was_active_or_completed and not is_completed)


func mark_checkpoint_state_committed() -> void:
	checkpoint_completed = is_completed


func get_score_reward() -> int:
	return maxi(score_reward, 0)


func get_reward_drop_position() -> Vector2:
	if has_defeated_position:
		return last_defeated_global_position
	for enemy: Node in enemies:
		if enemy is Node2D:
			return (enemy as Node2D).global_position
	return global_position


func abort_active_encounter() -> void:
	if not is_active and is_completed == checkpoint_completed:
		return
	is_active = false
	is_completed = checkpoint_completed
	_apply_checkpoint_state(true)


func _collect_enemies() -> void:
	enemies.clear()
	for child: Node in enemies_root.get_children():
		if child.has_method(&"set_combat_active") and child.has_method(&"reset_enemy"):
			enemies.append(child)


func _on_activation_body_entered(body: Node2D) -> void:
	if is_completed or is_active or not (body is PlayerController):
		return
	is_active = true
	_set_gates_locked(lock_gates_on_start)
	activation_area.set_deferred("monitoring", false)
	for enemy: Node in enemies:
		if enemy.has_method(&"configure"):
			enemy.call(&"configure", body as PlayerController, projectile_container)
		if enemy.has_method(&"set_combat_active"):
			enemy.call(&"set_combat_active", true)
	_set_status(status_active_key)
	if emit_started_signal:
		encounter_started.emit(self)


func _on_enemy_defeated(defeated_enemy: Node) -> void:
	if defeated_enemy is Node2D:
		last_defeated_global_position = (defeated_enemy as Node2D).global_position
		has_defeated_position = true
	if is_completed:
		return
	for candidate_enemy: Node in enemies:
		if not bool(candidate_enemy.get("is_defeated")):
			return
	is_completed = true
	is_active = false
	_set_gates_locked(false)
	_set_status(status_clear_key)
	encounter_completed.emit(self)


func _apply_checkpoint_state(emit_reset: bool) -> void:
	is_active = false
	_set_gates_locked(false)
	if is_completed:
		activation_area.set_deferred("monitoring", false)
		_set_status(status_clear_key)
		for enemy: Node in enemies:
			if enemy.has_method(&"suppress_as_completed"):
				enemy.call(&"suppress_as_completed")
	else:
		has_defeated_position = false
		last_defeated_global_position = Vector2.ZERO
		activation_area.set_deferred("monitoring", true)
		_set_status(status_ready_key)
		for enemy: Node in enemies:
			if enemy.has_method(&"reset_enemy"):
				enemy.call(&"reset_enemy")
			if enemy.has_method(&"configure"):
				enemy.call(&"configure", player, projectile_container)
	if emit_reset:
		encounter_reset.emit(self)


func _on_language_changed(_language: StringName) -> void:
	if is_completed:
		_set_status(status_clear_key)
	elif is_active:
		_set_status(status_active_key)
	else:
		_set_status(status_ready_key)


func _set_status(key: StringName) -> void:
	if status_label != null:
		status_label.text = LocalizationManager.text(key)


func _set_gates_locked(locked: bool) -> void:
	var effective_locked: bool = locked and lock_gates_on_start
	if left_gate_collision != null:
		left_gate_collision.set_deferred("disabled", not effective_locked)
	if right_gate_collision != null:
		right_gate_collision.set_deferred("disabled", not effective_locked)
	var gate_color: Color = (
		Color(0.87, 0.18, 0.28, 0.86)
		if effective_locked
		else Color(0.19, 0.25, 0.34, 0.18)
	)
	if left_gate_visual != null:
		left_gate_visual.color = gate_color
	if right_gate_visual != null:
		right_gate_visual.color = gate_color
