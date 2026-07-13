class_name KiteProjectile
extends Node2D

const COLLISION_MASK := (1 << 0) | (1 << 3) | (1 << 12)

var direction: Vector2 = Vector2.LEFT
var speed: float = 520.0
var maximum_distance: float = 720.0
var travelled_distance: float = 0.0
var damage_packet: DamagePacket


func setup(p_direction: Vector2, source: Node) -> void:
	direction = p_direction.normalized()
	if direction.is_zero_approx():
		direction = Vector2.LEFT
	damage_packet = DamagePacket.create(
		9.0,
		DamagePacket.DamageType.ENERGY,
		0.0,
		source,
		direction,
		&"kite_pulse_bolt",
		DamagePacket.Faction.ENEMY
	)
	damage_packet.knockback = Vector2(direction.x * 95.0, -35.0)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	if damage_packet == null:
		queue_free()
		return

	var step: Vector2 = direction * speed * delta
	var from: Vector2 = global_position
	var to: Vector2 = from + step
	var query := PhysicsRayQueryParameters2D.create(from, to, COLLISION_MASK)
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit["position"]
		_apply_hit(hit["collider"])
		queue_free()
		return

	global_position = to
	travelled_distance += step.length()
	if travelled_distance >= maximum_distance:
		queue_free()


func _apply_hit(collider: Object) -> void:
	if collider == null:
		return
	if collider.has_method(&"receive_damage"):
		collider.call(&"receive_damage", damage_packet)
		return
	if collider is Node:
		var parent: Node = (collider as Node).get_parent()
		if parent != null and parent.has_method(&"receive_damage"):
			parent.call(&"receive_damage", damage_packet)
