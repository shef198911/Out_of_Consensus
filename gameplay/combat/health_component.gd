class_name HealthComponent
extends Node

signal health_changed(current_health: float, maximum_health: float)
signal damage_received(packet: DamagePacket, final_amount: float)
signal healed(amount: float)
signal invulnerability_changed(is_invulnerable: bool)
signal died(packet: DamagePacket)

@export var maximum_health: float = 100.0
@export var invulnerability_duration: float = 0.75
@export var start_at_full_health: bool = true

var current_health: float = 0.0
var invulnerability_timer: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	current_health = (
		maximum_health
		if start_at_full_health
		else clampf(current_health, 0.0, maximum_health)
	)
	health_changed.emit(current_health, maximum_health)


func _process(delta: float) -> void:
	if invulnerability_timer <= 0.0:
		return

	var was_invulnerable := true
	invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	if was_invulnerable and invulnerability_timer <= 0.0:
		invulnerability_changed.emit(false)


func apply_damage(packet: DamagePacket) -> bool:
	if packet == null or is_dead:
		return false
	if packet.amount <= 0.0:
		return false
	if invulnerability_timer > 0.0 and not packet.ignores_invulnerability:
		return false

	var final_amount := minf(packet.amount, current_health)
	current_health = maxf(current_health - packet.amount, 0.0)
	damage_received.emit(packet, final_amount)
	health_changed.emit(current_health, maximum_health)

	if current_health <= 0.0:
		is_dead = true
		invulnerability_timer = 0.0
		died.emit(packet)
		return true

	if not packet.ignores_invulnerability and invulnerability_duration > 0.0:
		invulnerability_timer = invulnerability_duration
		invulnerability_changed.emit(true)
	return true


func heal(amount: float) -> float:
	if amount <= 0.0 or is_dead or current_health >= maximum_health:
		return 0.0

	var previous_health := current_health
	current_health = minf(current_health + amount, maximum_health)
	var restored := current_health - previous_health
	if restored > 0.0:
		healed.emit(restored)
		health_changed.emit(current_health, maximum_health)
	return restored


func restore_full() -> void:
	is_dead = false
	invulnerability_timer = 0.0
	current_health = maximum_health
	invulnerability_changed.emit(false)
	health_changed.emit(current_health, maximum_health)


func set_health(value: float) -> void:
	current_health = clampf(value, 0.0, maximum_health)
	is_dead = current_health <= 0.0
	invulnerability_timer = 0.0
	invulnerability_changed.emit(false)
	health_changed.emit(current_health, maximum_health)


func get_health_ratio() -> float:
	if maximum_health <= 0.0:
		return 0.0
	return clampf(current_health / maximum_health, 0.0, 1.0)


func is_invulnerable() -> bool:
	return invulnerability_timer > 0.0
