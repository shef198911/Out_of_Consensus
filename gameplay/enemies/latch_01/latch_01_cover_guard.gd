extends "res://gameplay/enemies/latch_01/latch_01.gd"

const LOW_COVER_APPROACH_CLEARANCE := 38.0
const CLOSE_COVER_BREACH_TRIGGER_DISTANCE := 126.0
const CLOSE_COVER_BREACH_TRACK_DISTANCE := 170.0
const CLOSE_COVER_BREACH_ATTACK_DISTANCE := 52.0
const CLOSE_COVER_BREACH_MEMORY_DURATION := 1.60
const LOW_COVER_ROUTE_RAY_OFFSETS: Array[float] = [-22.0, -12.0, -2.0]
const LOW_COVER_POINT_OFFSETS: Array[Vector2] = [
	Vector2.ZERO,
	Vector2(-8.0, 0.0),
	Vector2(8.0, 0.0),
]

var search_blocked_by_low_cover: bool = false
var search_cover_direction: float = 0.0
var close_cover_breach_active: bool = false
var close_cover_breach_timer: float = 0.0
var breached_low_cover: CollisionObject2D


func _physics_process(delta: float) -> void:
	_update_close_cover_breach(delta)
	super._physics_process(delta)


func set_combat_active(value: bool) -> void:
	_reset_cover_search_guard()
	_clear_close_cover_breach()
	super.set_combat_active(value)


func reset_enemy() -> void:
	_reset_cover_search_guard()
	_clear_close_cover_breach()
	super.reset_enemy()


func receive_combat_noise(
	noise_position: Vector2,
	noise_radius: float,
	source: Node
) -> void:
	if source == target:
		_try_activate_close_cover_breach()

	super.receive_combat_noise(noise_position, noise_radius, source)


func _on_damage_received(packet: DamagePacket, final_amount: float) -> void:
	_try_activate_close_cover_breach()
	super._on_damage_received(packet, final_amount)


func _can_detect_target_by_proximity() -> bool:
	if _has_close_cover_breach_contact():
		return true
	return super._can_detect_target_by_proximity()


func _update_patrol() -> void:
	if _has_valid_target() and _is_target_concealed_by_low_cover():
		var route := _get_low_cover_safe_route(target.global_position)
		if bool(route.get("blocked", false)):
			var safe_position: Vector2 = route.get("position", global_position)
			var cover_direction := float(route.get("cover_direction", facing_direction))
			var current_cover := _find_low_cover_at_position(global_position)

			if current_cover != null:
				_face_position(safe_position)
				velocity.x = facing_direction * patrol_speed
				return

			var moving_toward_cover := signf(patrol_direction) == signf(cover_direction)
			var reached_guard := (
				cover_direction > 0.0 and global_position.x >= safe_position.x
			) or (
				cover_direction < 0.0 and global_position.x <= safe_position.x
			)

			if moving_toward_cover and reached_guard:
				patrol_direction = -cover_direction
				facing_direction = patrol_direction
				velocity.x = patrol_direction * patrol_speed
				return

	super._update_patrol()


func _update_suspicious(delta: float) -> void:
	investigating_noise = true
	lost_target_timer = maxf(lost_target_timer - delta, 0.0)

	if alert_timer > 0.0:
		velocity.x = 0.0
		_face_position(last_seen_position)
		return

	var route := _get_low_cover_safe_route(last_seen_position)
	var route_position: Vector2 = route.get("position", last_seen_position)
	var investigation_delta := route_position.x - global_position.x

	if (
		absf(investigation_delta) <= INVESTIGATION_REACHED_DISTANCE
		or lost_target_timer <= 0.0
	):
		_begin_search(last_seen_position)
		return

	_face_position(route_position)
	velocity.x = facing_direction * patrol_speed * 0.78


func _update_combat(delta: float, has_target_contact: bool) -> void:
	investigating_noise = false

	if _has_close_cover_breach_contact():
		_remember_target_position()
		lost_target_timer = LOST_TARGET_DURATION

		var breach_delta := target.global_position.x - global_position.x
		_face_target()

		if absf(breach_delta) > CLOSE_COVER_BREACH_ATTACK_DISTANCE:
			velocity.x = facing_direction * patrol_speed * 0.82
			return

		velocity.x = 0.0
		if attack_cooldown <= 0.0:
			_begin_windup()
		return

	if has_target_contact:
		_remember_target_position()
		lost_target_timer = LOST_TARGET_DURATION
	else:
		lost_target_timer = maxf(lost_target_timer - delta, 0.0)
		if lost_target_timer <= 0.0:
			_begin_search(last_seen_position)
			return

	if has_target_contact:
		velocity.x = 0.0
		_face_target()
		if attack_cooldown <= 0.0:
			_begin_windup()
		return

	var route := _get_low_cover_safe_route(last_seen_position)
	var route_position: Vector2 = route.get("position", last_seen_position)
	var seek_delta := route_position.x - global_position.x

	if absf(seek_delta) > INVESTIGATION_REACHED_DISTANCE:
		_face_position(route_position)
		velocity.x = facing_direction * patrol_speed
	else:
		velocity.x = 0.0
		if bool(route.get("blocked", false)):
			var cover_direction := float(route.get("cover_direction", facing_direction))
			if not is_zero_approx(cover_direction):
				facing_direction = cover_direction
		else:
			_face_position(last_seen_position)


func _begin_search(anchor_position: Vector2) -> void:
	var route := _get_low_cover_safe_route(anchor_position)
	var safe_position: Vector2 = route.get("position", anchor_position)
	search_blocked_by_low_cover = bool(route.get("blocked", false))
	search_cover_direction = float(route.get("cover_direction", 0.0))

	super._begin_search(safe_position)

	if search_blocked_by_low_cover and not is_zero_approx(search_cover_direction):
		search_direction = search_cover_direction
		facing_direction = search_cover_direction


func _update_search(delta: float) -> void:
	if not search_blocked_by_low_cover:
		super._update_search(delta)
		return

	investigating_noise = true
	search_timer = maxf(search_timer - delta, 0.0)

	if search_timer <= 0.0:
		_begin_return()
		return

	var anchor_delta := search_anchor_position.x - global_position.x
	if absf(anchor_delta) > INVESTIGATION_REACHED_DISTANCE:
		_face_position(search_anchor_position)
		velocity.x = facing_direction * patrol_speed * 0.72
		return

	velocity.x = 0.0
	if not is_zero_approx(search_cover_direction):
		facing_direction = search_cover_direction


func _begin_return() -> void:
	_clear_close_cover_breach()
	super._begin_return()


func _finish_return_to_patrol() -> void:
	_reset_cover_search_guard()
	_clear_close_cover_breach()
	super._finish_return_to_patrol()


func _reset_cover_search_guard() -> void:
	search_blocked_by_low_cover = false
	search_cover_direction = 0.0


func _try_activate_close_cover_breach() -> bool:
	if not combat_active or is_defeated or not _has_valid_target():
		return false
	if not target.is_crouching:
		return false
	if global_position.distance_to(target.global_position) > CLOSE_COVER_BREACH_TRIGGER_DISTANCE:
		return false

	var target_cover := _find_low_cover_at_position(target.global_position)
	if target_cover == null:
		return false

	close_cover_breach_active = true
	close_cover_breach_timer = CLOSE_COVER_BREACH_MEMORY_DURATION
	breached_low_cover = target_cover
	search_blocked_by_low_cover = false
	search_cover_direction = 0.0
	return true


func _update_close_cover_breach(delta: float) -> void:
	if not close_cover_breach_active:
		return
	if not _has_valid_target():
		_clear_close_cover_breach()
		return
	if breached_low_cover == null or not is_instance_valid(breached_low_cover):
		_clear_close_cover_breach()
		return

	var target_cover := _find_low_cover_at_position(target.global_position)
	if target_cover != null and target_cover != breached_low_cover:
		_clear_close_cover_breach()
		return

	if (
		target.is_crouching
		and target_cover == breached_low_cover
		and global_position.distance_to(target.global_position)
		<= CLOSE_COVER_BREACH_TRACK_DISTANCE
	):
		close_cover_breach_timer = CLOSE_COVER_BREACH_MEMORY_DURATION
		return

	close_cover_breach_timer = maxf(close_cover_breach_timer - delta, 0.0)
	if close_cover_breach_timer <= 0.0:
		_clear_close_cover_breach()


func _has_close_cover_breach_contact() -> bool:
	if not close_cover_breach_active or not _has_valid_target():
		return false
	if not target.is_crouching:
		return false
	if breached_low_cover == null or not is_instance_valid(breached_low_cover):
		return false
	if global_position.distance_to(target.global_position) > CLOSE_COVER_BREACH_TRACK_DISTANCE:
		return false

	var target_cover := _find_low_cover_at_position(target.global_position)
	return target_cover == breached_low_cover


func _clear_close_cover_breach() -> void:
	close_cover_breach_active = false
	close_cover_breach_timer = 0.0
	breached_low_cover = null


func _get_low_cover_safe_route(destination: Vector2) -> Dictionary:
	var current_cover := _find_low_cover_at_position(global_position)
	if current_cover != null:
		var current_direction := _get_cover_approach_direction(
			current_cover,
			signf(destination.x - global_position.x)
		)
		return {
			"position": _get_safe_position_for_cover(
				current_cover,
				current_direction,
				destination.y
			),
			"blocked": true,
			"cover_direction": current_direction,
		}

	var route_direction := signf(destination.x - global_position.x)
	if is_zero_approx(route_direction):
		return {
			"position": destination,
			"blocked": false,
			"cover_direction": 0.0,
		}

	var route_cover := _find_first_low_cover_between(destination)
	if route_cover == null:
		return {
			"position": destination,
			"blocked": false,
			"cover_direction": 0.0,
		}

	return {
		"position": _get_safe_position_for_cover(route_cover, route_direction, destination.y),
		"blocked": true,
		"cover_direction": route_direction,
	}


func _find_low_cover_at_position(world_position: Vector2) -> CollisionObject2D:
	var point_query := PhysicsPointQueryParameters2D.new()
	point_query.collision_mask = LOW_COVER_LAYER
	point_query.collide_with_bodies = true
	point_query.collide_with_areas = false

	for offset in LOW_COVER_POINT_OFFSETS:
		point_query.position = world_position + offset
		var hits := get_world_2d().direct_space_state.intersect_point(point_query, 8)
		for hit in hits:
			var collider_variant: Variant = hit.get("collider")
			if collider_variant is CollisionObject2D:
				var collider := collider_variant as CollisionObject2D
				if collider.is_in_group(&"low_cover"):
					return collider

	return null


func _find_first_low_cover_between(destination: Vector2) -> CollisionObject2D:
	var best_cover: CollisionObject2D = null
	var best_distance := INF

	for y_offset in LOW_COVER_ROUTE_RAY_OFFSETS:
		var ray_start := global_position + Vector2(0.0, y_offset)
		var ray_end := Vector2(destination.x, ray_start.y)
		var query := PhysicsRayQueryParameters2D.create(
			ray_start,
			ray_end,
			LOW_COVER_LAYER
		)
		query.exclude = [get_rid()]
		query.collide_with_areas = false
		query.collide_with_bodies = true

		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue

		var collider_variant: Variant = hit.get("collider")
		if not (collider_variant is CollisionObject2D):
			continue

		var collider := collider_variant as CollisionObject2D
		if not collider.is_in_group(&"low_cover"):
			continue

		var hit_position: Vector2 = hit.get("position", ray_end)
		var hit_distance := absf(hit_position.x - global_position.x)
		if hit_distance < best_distance:
			best_distance = hit_distance
			best_cover = collider

	return best_cover


func _get_cover_approach_direction(
	cover: CollisionObject2D,
	fallback_direction: float
) -> float:
	var home_direction := signf(cover.global_position.x - home_position.x)
	if not is_zero_approx(home_direction):
		return home_direction
	if not is_zero_approx(fallback_direction):
		return fallback_direction
	if not is_zero_approx(facing_direction):
		return facing_direction
	return 1.0


func _get_safe_position_for_cover(
	cover: CollisionObject2D,
	approach_direction: float,
	destination_y: float
) -> Vector2:
	var bounds := _get_cover_bounds(cover)
	if not bounds.has_area():
		return Vector2(
			cover.global_position.x - approach_direction * LOW_COVER_APPROACH_CLEARANCE,
			destination_y
		)

	var safe_x := bounds.position.x - LOW_COVER_APPROACH_CLEARANCE
	if approach_direction < 0.0:
		safe_x = bounds.end.x + LOW_COVER_APPROACH_CLEARANCE
	return Vector2(safe_x, destination_y)


func _get_cover_bounds(cover: CollisionObject2D) -> Rect2:
	for child in cover.get_children():
		if not (child is CollisionShape2D):
			continue

		var collision_shape := child as CollisionShape2D
		if collision_shape.disabled or not (collision_shape.shape is RectangleShape2D):
			continue

		var rectangle := collision_shape.shape as RectangleShape2D
		var transform := collision_shape.global_transform
		var scale := Vector2(transform.x.length(), transform.y.length())
		var size := Vector2(
			rectangle.size.x * absf(scale.x),
			rectangle.size.y * absf(scale.y)
		)
		return Rect2(collision_shape.global_position - size * 0.5, size)

	return Rect2()
