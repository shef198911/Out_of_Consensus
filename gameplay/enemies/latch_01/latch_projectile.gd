class_name LatchProjectile
extends Node2D

const COLLISION_MASK := (1 << 0) | (1 << 3) | (1 << 12)

var direction: Vector2 = Vector2.LEFT
var speed: float = 620.0
var maximum_distance: float = 760.0
var travelled_distance: float = 0.0
var damage_packet: DamagePacket


func setup(p_direction: Vector2, source: Node) -> void:
	direction = p_direction.normalized()
	if direction.is_zero_approx():
		direction = Vector2.LEFT
	damage_packet = DamagePacket.create(
		10.0,
		DamagePacket.DamageType.KINETIC,
		0.0,
		source,
		direction,
		&"latch_01_burst",
		DamagePacket.Faction.ENEMY
	)
	damage_packet.knockback = Vector2(direction.x * 120.0, -45.0)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	if damage_packet == null:
		queue_free()
		return

	var step := direction * speed * delta
	var from := global_position
	var to := from + step
	var query := PhysicsRayQueryParameters2D.create(from, to, COLLISION_MASK)
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var hit := get_world_2d().direct_space_state.intersect_ray(query)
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
		var parent := (collider as Node).get_parent()
		if parent != null and parent.has_method(&"receive_damage"):
			parent.call(&"receive_damage", damage_packet)
