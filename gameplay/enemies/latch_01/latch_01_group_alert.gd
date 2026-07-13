extends "res://gameplay/enemies/latch_01/latch_01_cover_guard.gd"

signal group_alert_received(source_enemy: Node2D)

const GROUP_ALERT_RADIUS := 380.0
const GROUP_ALERT_ESTIMATE_DISTANCE := 150.0
const GROUP_ALERT_COOLDOWN := 1.25
const LEDGE_PROBE_FORWARD := 30.0
const LEDGE_PROBE_START_Y := 14.0
const LEDGE_PROBE_DEPTH := 82.0

var group_alert_cooldown: float = 0.0


func _ready() -> void:
	add_to_group(&"enemy_group_alert_receiver")
	super._ready()


func _physics_process(delta: float) -> void:
	group_alert_cooldown = maxf(group_alert_cooldown - delta, 0.0)
	super._physics_process(delta)


func reset_enemy() -> void:
	group_alert_cooldown = 0.0
	super.reset_enemy()


func receive_group_alert(source_enemy: Node2D, threat_direction: Vector2) -> void:
	if source_enemy == null or source_enemy == self or is_defeated:
		return
	if global_position.distance_to(source_enemy.global_position) > GROUP_ALERT_RADIUS:
		return
	if state in [
		State.ALERT,
		State.COMBAT,
		State.WINDUP,
		State.BURST,
		State.STAGGER,
		State.DEAD,
	]:
		return

	if not combat_active:
		set_combat_active(true)

	var direction := threat_direction.normalized()
	if direction.is_zero_approx():
		direction = global_position.direction_to(source_enemy.global_position)
	if direction.is_zero_approx():
		direction = Vector2(facing_direction, 0.0)

	var horizontal_direction := signf(direction.x)
	if is_zero_approx(horizontal_direction):
		horizontal_direction = facing_direction

	var allowed_investigation_distance := minf(
		GROUP_ALERT_ESTIMATE_DISTANCE,
		maxf(patrol_half_width * 0.75, 18.0)
	)
	var estimated_position := Vector2(
		clampf(
			global_position.x + horizontal_direction * allowed_investigation_distance,
			home_position.x - patrol_half_width,
			home_position.x + patrol_half_width
		),
		global_position.y
	)
	_begin_suspicious(estimated_position)
	group_alert_received.emit(source_enemy)


func _update_patrol() -> void:
	super._update_patrol()
	if _would_walk_off_ledge(velocity.x):
		patrol_direction = -signf(velocity.x)
		if is_zero_approx(patrol_direction):
			patrol_direction = -facing_direction
		facing_direction = patrol_direction
		velocity.x = patrol_direction * patrol_speed


func _update_suspicious(delta: float) -> void:
	super._update_suspicious(delta)
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0
		_begin_search(global_position)


func _update_combat(delta: float, has_target_contact: bool) -> void:
	super._update_combat(delta, has_target_contact)
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0
		if _has_valid_target():
			_face_target()


func _update_search(delta: float) -> void:
	super._update_search(delta)
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0
		search_anchor_position = global_position


func _update_return() -> void:
	super._update_return()
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0


func _update_stagger(delta: float) -> void:
	super._update_stagger(delta)
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0


func _would_walk_off_ledge(horizontal_velocity: float) -> bool:
	if not is_on_floor() or is_zero_approx(horizontal_velocity):
		return false

	var direction := signf(horizontal_velocity)
	var ray_start := global_position + Vector2(
		direction * LEDGE_PROBE_FORWARD,
		LEDGE_PROBE_START_Y
	)
	var ray_end := ray_start + Vector2(0.0, LEDGE_PROBE_DEPTH)
	var query := PhysicsRayQueryParameters2D.create(ray_start, ray_end, 1 << 0)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _begin_alert() -> void:
	var was_alerted := alerted
	super._begin_alert()

	if not was_alerted:
		_broadcast_group_alert()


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
