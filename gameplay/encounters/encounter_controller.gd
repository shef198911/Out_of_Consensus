class_name EncounterController
extends Node2D

signal encounter_started(encounter: EncounterController)
signal encounter_completed(encounter: EncounterController)
signal encounter_reset(encounter: EncounterController)

@export var checkpoint_state_id: StringName = &"encounter"
@export var starts_completed: bool = false
@export var score_reward: int = 100

var player: PlayerController
var projectile_container: Node2D
var is_active: bool = false
var is_completed: bool = false
var checkpoint_completed: bool = false
var last_defeated_global_position: Vector2 = Vector2.ZERO
var has_defeated_position: bool = false

@onready var activation_area: Area2D = %ActivationArea
@onready var left_gate_collision: CollisionShape2D = %LeftGateCollision
@onready var right_gate_collision: CollisionShape2D = %RightGateCollision
@onready var left_gate_visual: Polygon2D = %LeftGateVisual
@onready var right_gate_visual: Polygon2D = %RightGateVisual
@onready var status_label: Label = %StatusLabel
@onready var latch_01: Latch01 = %Latch01

var enemies: Array[Latch01] = []


func _ready() -> void:
	enemies.append(latch_01)
	activation_area.body_entered.connect(_on_activation_body_entered)
	LocalizationManager.language_changed.connect(_on_language_changed)
	for enemy in enemies:
		enemy.defeated.connect(_on_enemy_defeated)
	is_completed = starts_completed
	checkpoint_completed = starts_completed
	_apply_checkpoint_state(false)


func configure(p_player: PlayerController, p_projectile_container: Node2D) -> void:
	player = p_player
	projectile_container = p_projectile_container
	for enemy in enemies:
		enemy.configure(player, projectile_container)


func get_checkpoint_state_id() -> StringName:
	return checkpoint_state_id


func get_default_checkpoint_state() -> Dictionary:
	return {"completed": starts_completed}


func capture_checkpoint_state() -> Dictionary:
	return {"completed": is_completed}


func restore_checkpoint_state(state: Dictionary) -> void:
	var was_active_or_completed := is_active or is_completed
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
	if latch_01 != null and is_instance_valid(latch_01):
		return latch_01.global_position
	return global_position


func abort_active_encounter() -> void:
	if not is_active and is_completed == checkpoint_completed:
		return
	is_active = false
	is_completed = checkpoint_completed
	_apply_checkpoint_state(true)


func _on_activation_body_entered(body: Node2D) -> void:
	if is_completed or is_active or not (body is PlayerController):
		return
	is_active = true
	_set_gates_locked(true)
	activation_area.set_deferred("monitoring", false)
	for enemy in enemies:
		enemy.configure(body as PlayerController, projectile_container)
		enemy.set_combat_active(true)
	status_label.text = LocalizationManager.text(&"encounter.status_locked")
	encounter_started.emit(self)


func _on_enemy_defeated(defeated_enemy: Latch01) -> void:
	last_defeated_global_position = defeated_enemy.global_position
	has_defeated_position = true
	if is_completed:
		return
	for candidate_enemy in enemies:
		if not candidate_enemy.is_defeated:
			return
	is_completed = true
	is_active = false
	_set_gates_locked(false)
	status_label.text = LocalizationManager.text(&"encounter.status_clear")
	encounter_completed.emit(self)


func _apply_checkpoint_state(emit_reset: bool) -> void:
	is_active = false
	_set_gates_locked(false)
	if is_completed:
		activation_area.set_deferred("monitoring", false)
		status_label.text = LocalizationManager.text(&"encounter.status_clear")
		for enemy in enemies:
			enemy.suppress_as_completed()
	else:
		has_defeated_position = false
		last_defeated_global_position = Vector2.ZERO
		activation_area.set_deferred("monitoring", true)
		status_label.text = LocalizationManager.text(&"encounter.status_ready")
		for enemy in enemies:
			enemy.reset_enemy()
			enemy.configure(player, projectile_container)
	if emit_reset:
		encounter_reset.emit(self)


func _on_language_changed(_language: StringName) -> void:
	if is_completed:
		status_label.text = LocalizationManager.text(&"encounter.status_clear")
	elif is_active:
		status_label.text = LocalizationManager.text(&"encounter.status_locked")
	else:
		status_label.text = LocalizationManager.text(&"encounter.status_ready")


func _set_gates_locked(locked: bool) -> void:
	left_gate_collision.set_deferred("disabled", not locked)
	right_gate_collision.set_deferred("disabled", not locked)
	var gate_color := (
		Color(0.87, 0.18, 0.28, 0.86) if locked else Color(0.19, 0.25, 0.34, 0.18)
	)
	left_gate_visual.color = gate_color
	right_gate_visual.color = gate_color
