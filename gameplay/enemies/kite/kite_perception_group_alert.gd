extends "res://gameplay/enemies/kite/kite.gd"

signal group_alarm_started(enemy: KiteScout)
signal group_alert_received(source_enemy: Node2D)

const HEARING_RANGE := 560.0
const PROXIMITY_RANGE := 132.0
const GROUP_ALERT_RADIUS := 380.0
const GROUP_ALERT_SIGNAL_DURATION := 0.80
const GROUP_ALERT_COOLDOWN := 1.25
const GROUP_ESTIMATE_DISTANCE := 170.0
const NOISE_INVESTIGATION_DURATION := 2.60
const LOST_POSITION_SEARCH_DURATION := 2.40
const INVESTIGATION_REACHED_DISTANCE := 30.0
const BLOCKED_NOISE_DISTANCE_FACTOR := 0.55
const SENSOR_INVESTIGATE_COLOR := Color(1.0, 0.86, 0.30, 1.0)

var group_investigating: bool = false
var investigation_position: Vector2 = Vector2.ZERO
var investigation_timer: float = 0.0
var group_alarm_pending: bool = false
var group_alarm_timer: float = 0.0
var group_alert_cooldown: float = 0.0


func _ready() -> void:
	add_to_group(&"combat_noise_listener")
	add_to_group(&"enemy_group_alert_receiver")
	super._ready()


func _physics_process(delta: float) -> void:
	group_alert_cooldown = maxf(group_alert_cooldown - delta, 0.0)

	if group_investigating:
		_update_group_investigation_frame(delta)
		return

	super._physics_process(delta)


func set_combat_active(value: bool) -> void:
	_clear_group_investigation()
	_cancel_group_alarm()
	super.set_combat_active(value)


func reset_enemy() -> void:
	_clear_group_investigation()
	_cancel_group_alarm()
	group_alert_cooldown = 0.0
	super.reset_enemy()


func suppress_as_completed() -> void:
	_clear_group_investigation()
	_cancel_group_alarm()
	super.suppress_as_completed()


func receive_combat_noise(
	noise_position: Vector2,
	noise_radius: float,
	source: Node
) -> void:
	if not combat_active or is_defeated or not _has_valid_target():
		return
	if source != target:
		return

	var effective_radius := minf(maxf(noise_radius, 0.0), HEARING_RANGE)
	if global_position.distance_to(noise_position) > effective_radius:
		return

	if _can_see_target():
		if not alerted:
			_begin_alert()
		return

	_begin_group_investigation(
		_get_perceived_noise_position(noise_position),
		NOISE_INVESTIGATION_DURATION
	)


func receive_group_alert(source_enemy: Node2D, threat_direction: Vector2) -> void:
	if source_enemy == null or source_enemy == self or is_defeated:
		return
	if global_position.distance_to(source_enemy.global_position) > GROUP_ALERT_RADIUS:
		return
	if alerted or group_investigating or group_alarm_pending:
		return

	if not combat_active:
		set_combat_active(true)

	var direction := threat_direction.normalized()
	if direction.is_zero_approx():
		direction = global_position.direction_to(source_enemy.global_position)
	if direction.is_zero_approx():
		direction = Vector2(facing_direction, 0.0)

	var estimated_position := global_position + direction * GROUP_ESTIMATE_DISTANCE
	_begin_group_investigation(estimated_position, NOISE_INVESTIGATION_DURATION)
	group_alert_received.emit(source_enemy)


func _begin_alert() -> void:
	var was_alerted := alerted
	_clear_group_investigation()
	super._begin_alert()

	if not was_alerted and alarm_enabled:
		group_alarm_pending = true
		group_alarm_timer = GROUP_ALERT_SIGNAL_DURATION
		velocity = Vector2.ZERO
		group_alarm_started.emit(self)


func _update_alerted_behavior(delta: float, can_see_target: bool) -> void:
	if group_alarm_pending:
		if can_see_target and _has_valid_target():
			last_seen_position = target.global_position
			lost_target_timer = LOST_TARGET_DURATION
			_face_target()
		else:
			lost_target_timer = maxf(lost_target_timer - delta, 0.0)
			_face_position(last_seen_position)

		velocity = Vector2.ZERO
		group_alarm_timer = maxf(group_alarm_timer - delta, 0.0)

		if group_alarm_timer <= 0.0:
			group_alarm_pending = false
			group_alarm_timer = 0.0
			alarm_requested.emit(self)
			state = State.ALERT
			alert_timer = ALERT_DELAY
		return

	var was_alerted := alerted
	var remembered_position := last_seen_position
	super._update_alerted_behavior(delta, can_see_target)

	if was_alerted and not alerted and not can_see_target:
		_begin_group_investigation(
			remembered_position,
			LOST_POSITION_SEARCH_DURATION
		)


func _can_see_target() -> bool:
	if super._can_see_target():
		return true
	if not _has_valid_target():
		return false
	if global_position.distance_to(target.global_position) > PROXIMITY_RANGE:
		return false
	return _has_clear_path_to_position(target.global_position + Vector2(0.0, -8.0))


func _update_group_investigation_frame(delta: float) -> void:
	if not combat_active or is_defeated:
		velocity = Vector2.ZERO
		return

	hover_time += delta
	_update_timers(delta)

	if _has_valid_target() and _can_see_target():
		_clear_group_investigation()
		_begin_alert()
		super._physics_process(delta)
		return

	investigation_timer = maxf(investigation_timer - delta, 0.0)
	if investigation_timer <= 0.0:
		_clear_group_investigation()
		state = State.HOVER
		super._physics_process(delta)
		return

	var to_investigation := investigation_position - global_position
	if to_investigation.length() > INVESTIGATION_REACHED_DISTANCE:
		velocity = to_investigation.normalized() * movement_speed * 0.72
		_face_position(investigation_position)
	else:
		var hover_target := investigation_position + Vector2(
			sin(hover_time * 2.1) * 24.0,
			sin(hover_time * 2.8) * 10.0
		)
		velocity = global_position.direction_to(hover_target) * minf(
			movement_speed * 0.34,
			global_position.distance_to(hover_target) / maxf(delta, 0.001)
		)
		_face_position(investigation_position)

	move_and_slide()
	_clamp_to_roam_bounds()
	_refresh_visuals()


func _begin_group_investigation(world_position: Vector2, duration: float) -> void:
	if is_defeated:
		return

	group_investigating = true
	investigation_position = Vector2(
		clampf(
			world_position.x,
			home_position.x - horizontal_roam_half_width,
			home_position.x + horizontal_roam_half_width
		),
		clampf(
			world_position.y,
			home_position.y - vertical_roam_half_height,
			home_position.y + vertical_roam_half_height
		)
	)
	investigation_timer = maxf(duration, 0.1)
	alerted = false
	state = State.HOVER
	velocity = Vector2.ZERO
	aim_line.visible = false
	_cancel_group_alarm()
	_face_position(investigation_position)
	_refresh_visuals()


func _clear_group_investigation() -> void:
	group_investigating = false
	investigation_position = home_position
	investigation_timer = 0.0


func _cancel_group_alarm() -> void:
	group_alarm_pending = false
	group_alarm_timer = 0.0


func _broadcast_group_alert() -> void:
	if group_alert_cooldown > 0.0:
		return

	var direction := last_seen_position - global_position
	if direction.is_zero_approx() and _has_valid_target():
		direction = target.global_position - global_position
	if direction.is_zero_approx():
		direction = Vector2(facing_direction, 0.0)
	direction = direction.normalized()

	for candidate in get_tree().get_nodes_in_group(&"enemy_group_alert_receiver"):
		if candidate == self or not (candidate is Node2D):
			continue
		var receiver := candidate as Node2D
		if global_position.distance_to(receiver.global_position) > GROUP_ALERT_RADIUS:
			continue
		if receiver.has_method(&"receive_group_alert"):
			receiver.call(&"receive_group_alert", self, direction)

	group_alert_cooldown = GROUP_ALERT_COOLDOWN


func _get_perceived_noise_position(noise_position: Vector2) -> Vector2:
	if _has_clear_path_to_position(noise_position):
		return noise_position

	var to_noise := noise_position - global_position
	if to_noise.is_zero_approx():
		return global_position

	var estimated_distance := clampf(
		to_noise.length() * BLOCKED_NOISE_DISTANCE_FACTOR,
		90.0,
		HEARING_RANGE * 0.60
	)
	return global_position + to_noise.normalized() * estimated_distance


func _has_clear_path_to_position(world_position: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		muzzle.global_position,
		world_position,
		(1 << 0) | (1 << 12)
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _has_valid_target() -> bool:
	return target != null and is_instance_valid(target) and not target.is_dead


func _face_position(world_position: Vector2) -> void:
	var horizontal_delta := world_position.x - global_position.x
	if not is_zero_approx(horizontal_delta):
		facing_direction = signf(horizontal_delta)


func _refresh_visuals() -> void:
	super._refresh_visuals()
	if group_investigating:
		sensor.color = SENSOR_INVESTIGATE_COLOR
