class_name RelayProjectile
extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 1450.0
var maximum_distance: float = 800.0
var travelled_distance: float = 0.0
var damage_packet: DamagePacket

func setup(
    p_direction: Vector2,
    definition: WeaponDefinition,
    source: Node
) -> void:
    direction = p_direction.normalized()
    speed = definition.projectile_speed
    maximum_distance = definition.projectile_range
    damage_packet = DamagePacket.create(
        definition.damage,
        definition.damage_type,
        definition.stagger,
        source,
        direction
    )
    rotation = direction.angle()

func _physics_process(delta: float) -> void:
    if damage_packet == null:
        queue_free()
        return

    var step := direction * speed * delta
    var from := global_position
    var to := from + step
    var query := PhysicsRayQueryParameters2D.create(from, to)
    query.collision_mask = 4117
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
    if collider.has_method("receive_damage"):
        collider.call("receive_damage", damage_packet)
        return
    if collider is Node:
        var parent := (collider as Node).get_parent()
        if parent != null and parent.has_method("receive_damage"):
            parent.call("receive_damage", damage_packet)
