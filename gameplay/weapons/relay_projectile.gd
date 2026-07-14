class_name RelayProjectile
extends Area2D

const WORLD_MASK := 1 << 0
const ENEMY_HURTBOX_MASK := 1 << 4
const LOW_COVER_MASK := 1 << 12
const COLLISION_MASK := WORLD_MASK | ENEMY_HURTBOX_MASK | LOW_COVER_MASK
const SPAWN_CLEARANCE := 8.0
const SOURCE_SKIP_STEP := 2.0
const MAX_RAY_HITS := 16

var direction: Vector2 = Vector2.RIGHT
var speed: float = 1450.0
var maximum_distance: float = 800.0
var travelled_distance: float = 0.0
var damage_packet: DamagePacket
var source_node: Node
var excluded_rids: Array[RID] = []


func setup(
	p_direction: Vector2,
	definition: WeaponDefinition,
	source: Node
) -> void:
	direction = p_direction.normalized()
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	speed = definition.projectile_speed
	maximum_distance = definition.projectile_range
	source_node = source
	damage_packet = DamagePacket.create(
		definition.damage,
		definition.damage_type,
		definition.stagger,
		source,
		direction
	)
	rotation = direction.angle()
	_cache_source_exclusions()
	global_position += direction * SPAWN_CLEARANCE


func _physics_process(delta: float) -> void:
	if damage_packet == null:
		queue_free()
		return

	var remaining_distance := speed * delta
	var ray_start := global_position

	for _attempt in range(MAX_RAY_HITS):
		if remaining_distance <= 0.0:
			return

		var ray_end := ray_start + direction * remaining_distance
		var query := PhysicsRayQueryParameters2D.create(
			ray_start,
			ray_end,
			COLLISION_MASK,
			excluded_rids
		)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		query.hit_from_inside = false

		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			global_position = ray_end
			travelled_distance += remaining_distance
			_check_maximum_distance()
			return

		var hit_position: Vector2 = hit.get("position", ray_start)
		var segment_distance := ray_start.distance_to(hit_position)
		travelled_distance += segment_distance
		global_position = hit_position

		var collider: Object = hit.get("collider")
		if _belongs_to_source(collider):
			_exclude_collider(collider)
			var skipped_distance := segment_distance + SOURCE_SKIP_STEP
			remaining_distance = maxf(remaining_distance - skipped_distance, 0.0)
			ray_start = hit_position + direction * SOURCE_SKIP_STEP
			global_position = ray_start
			continue

		var receiver := _find_damage_receiver(collider)
		if receiver != null:
			receiver.call(&"receive_damage", damage_packet)
			queue_free()
			return

		# Ladders, interaction triggers and other service Area2D nodes are not
		# physical bullet blockers. Ignore them and continue the same ray segment.
		if _is_nonblocking_area(collider):
			_exclude_collider(collider)
			var skipped_distance := segment_distance + SOURCE_SKIP_STEP
			remaining_distance = maxf(remaining_distance - skipped_distance, 0.0)
			ray_start = hit_position + direction * SOURCE_SKIP_STEP
			global_position = ray_start
			continue

		queue_free()
		return

	queue_free()


func _cache_source_exclusions() -> void:
	excluded_rids.clear()
	if source_node == null or not is_instance_valid(source_node):
		return
	_add_collision_rid(source_node)
	for candidate in source_node.find_children("*", "CollisionObject2D", true, false):
		_add_collision_rid(candidate)


func _add_collision_rid(candidate: Object) -> void:
	if not (candidate is CollisionObject2D):
		return
	var collision_object := candidate as CollisionObject2D
	var object_rid := collision_object.get_rid()
	if object_rid.is_valid() and object_rid not in excluded_rids:
		excluded_rids.append(object_rid)


func _exclude_collider(collider: Object) -> void:
	_add_collision_rid(collider)


func _belongs_to_source(collider: Object) -> bool:
	if source_node == null or collider == null or not (collider is Node):
		return false
	var current := collider as Node
	while current != null:
		if current == source_node:
			return true
		current = current.get_parent()
	return false


func _is_nonblocking_area(collider: Object) -> bool:
	if not (collider is Area2D):
		return false

	# Damageable areas were handled before this check. Every remaining Area2D
	# is a detector or trigger and must not consume the projectile.
	return _find_damage_receiver(collider) == null


func _find_damage_receiver(collider: Object) -> Node:
	if collider == null or not (collider is Node):
		return null
	var current := collider as Node
	while current != null:
		if current.has_method(&"receive_damage"):
			return current
		current = current.get_parent()
	return null


func _check_maximum_distance() -> void:
	if travelled_distance >= maximum_distance:
		queue_free()
