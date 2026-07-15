extends "res://gameplay/player/player_controller_ladder.gd"

const LEDGE_WORLD_MASK := (1 << 0) | (1 << 11)
const LEDGE_REGRAB_LOCK := 0.22
const LEDGE_VERTICAL_DETECTION_RANGE := 46.0
const LEDGE_HORIZONTAL_DETECTION_RANGE := 52.0
const LEDGE_MAX_UPWARD_SPEED := -235.0
const LEDGE_MIN_FALL_SPEED := -12.0
const LEDGE_HAND_Y_ABOVE_TOLERANCE := 12.0
const LEDGE_APPROACH_MIN_SPEED := 12.0
const LEDGE_DIRECTION_INPUT_THRESHOLD := 0.42
const LEDGE_STAND_FLOOR_PROBE_Y := 22.0
const LEDGE_STAND_FLOOR_PROBE_DISTANCE := 12.0

@export var ledge_pull_up_duration: float = 0.24
@export var ledge_directional_jump_speed: float = 150.0
@export var ledge_drop_speed: float = 95.0

var ledge_active: bool = false
var ledge_pulling_up: bool = false
var active_ledge: LedgeAnchor
var ledge_regrab_timer: float = 0.0
var ledge_pull_timer: float = 0.0
var ledge_saved_z_index: int = 0


func _input(event: InputEvent) -> void:
	if _should_consume_ledge_input(event):
		get_viewport().set_input_as_handled()
		return

	super._input(event)


func _physics_process(delta: float) -> void:
	ledge_regrab_timer = maxf(ledge_regrab_timer - delta, 0.0)

	if ledge_active:
		_update_ledge_state(delta)
		return

	super._physics_process(delta)

	if (
		ladder_active
		or ledge_regrab_timer > 0.0
		or is_dead
		or hitstun_timer > 0.0
		or is_on_floor()
		or velocity.y < LEDGE_MAX_UPWARD_SPEED
		or velocity.y < LEDGE_MIN_FALL_SPEED
	):
		return

	var candidate := _find_ledge_candidate()
	if candidate != null:
		_enter_ledge(candidate)


func reset_to(world_position: Vector2) -> void:
	_force_leave_ledge()
	super.reset_to(world_position)


func recover_to_last_floor() -> void:
	_force_leave_ledge()
	super.recover_to_last_floor()


func _on_health_damage_received(packet: DamagePacket, final_amount: float) -> void:
	if ledge_active:
		_leave_ledge(true)
	super._on_health_damage_received(packet, final_amount)


func _on_health_died(packet: DamagePacket) -> void:
	_force_leave_ledge()
	super._on_health_died(packet)


func _enter_ledge(ledge: LedgeAnchor) -> void:
	if ledge == null or not is_instance_valid(ledge):
		return
	if not _is_hang_position_clear(ledge):
		return
	if not _is_pull_up_position_clear(ledge):
		return

	if ladder_active:
		_force_leave_ladder()

	active_ledge = ledge
	ledge_active = true
	ledge_pulling_up = false
	ledge_pull_timer = 0.0
	ledge_regrab_timer = 0.0

	if is_crouching:
		_set_crouching(false, true)

	ledge_saved_z_index = z_index
	z_index = 20
	global_position = active_ledge.get_hang_position()
	velocity = Vector2.ZERO
	movement_input = 0.0
	facing_direction = active_ledge.get_approach_direction()
	camera_look_direction = facing_direction
	visual_root.scale.x = facing_direction * absf(visual_root.scale.x)

	double_jump_available = false
	short_jump_cut_pending = false
	coyote_timer = 0.0
	_clear_ledge_conflicting_input()


func _update_ledge_state(delta: float) -> void:
	if (
		is_dead
		or hitstun_timer > 0.0
		or active_ledge == null
		or not is_instance_valid(active_ledge)
		or not active_ledge.enabled
	):
		_leave_ledge(true)
		return

	if ledge_pulling_up:
		_update_pull_up(delta)
		return

	global_position = active_ledge.get_hang_position()
	velocity = Vector2.ZERO
	movement_input = 0.0
	_clear_ledge_conflicting_input()

	var vertical_axis := _read_ladder_vertical_axis()
	var horizontal_axis := Input.get_axis(&"move_left", &"move_right")
	var horizontal_direction := 0.0
	if absf(horizontal_axis) >= LEDGE_DIRECTION_INPUT_THRESHOLD:
		horizontal_direction = signf(horizontal_axis)
		_face_ledge_jump_direction(horizontal_direction)

	var jump_pressed := Input.is_action_just_pressed(&"jump")
	if jump_pressed:
		if not is_zero_approx(horizontal_direction):
			_jump_from_ledge(horizontal_direction)
		else:
			_begin_pull_up()
		return

	if vertical_axis < -0.45:
		_begin_pull_up()
		return

	if vertical_axis > 0.45 or Input.is_action_pressed(&"crouch"):
		_drop_from_ledge()
		return


func _begin_pull_up() -> void:
	if active_ledge == null or not active_ledge.allow_pull_up:
		return
	if not _is_pull_up_position_clear(active_ledge):
		return

	ledge_pulling_up = true
	ledge_pull_timer = 0.0
	velocity = Vector2.ZERO
	_clear_ledge_conflicting_input()


func _update_pull_up(delta: float) -> void:
	ledge_pull_timer = minf(
		ledge_pull_timer + delta,
		maxf(ledge_pull_up_duration, 0.01)
	)

	var progress := ledge_pull_timer / maxf(ledge_pull_up_duration, 0.01)
	var smooth_progress := progress * progress * (3.0 - 2.0 * progress)
	var hang_position := active_ledge.get_hang_position()
	var stand_position := active_ledge.get_stand_position()

	global_position = hang_position.lerp(stand_position, smooth_progress)
	velocity = Vector2.ZERO
	movement_input = 0.0
	_clear_ledge_conflicting_input()

	if progress >= 1.0:
		_finish_pull_up()


func _finish_pull_up() -> void:
	if active_ledge == null or not is_instance_valid(active_ledge):
		_leave_ledge(false)
		return

	var stand_position := active_ledge.get_stand_position()
	z_index = ledge_saved_z_index
	ledge_active = false
	ledge_pulling_up = false
	active_ledge = null
	ledge_pull_timer = 0.0
	ledge_regrab_timer = LEDGE_REGRAB_LOCK

	global_position = stand_position
	velocity = Vector2.ZERO
	movement_input = 0.0
	last_floor_position = stand_position
	_clear_ledge_conflicting_input()


func _drop_from_ledge() -> void:
	var outward_direction := active_ledge.get_hang_side()
	_leave_ledge(false)
	velocity = Vector2(outward_direction * 24.0, ledge_drop_speed)
	double_jump_available = true
	short_jump_cut_pending = false
	coyote_timer = 0.0


func _face_ledge_jump_direction(direction: float) -> void:
	if is_zero_approx(direction):
		return

	facing_direction = direction
	camera_look_direction = direction
	visual_root.scale.x = direction * absf(visual_root.scale.x)


func _jump_from_ledge(direction: float) -> void:
	if is_zero_approx(direction):
		return

	var jump_direction := signf(direction)
	_leave_ledge(false)
	velocity = Vector2(
		jump_direction * maxf(
			ledge_directional_jump_speed,
			config.keyboard_jump_min_horizontal_speed
		),
		config.jump_velocity
	)
	facing_direction = jump_direction
	camera_look_direction = jump_direction
	visual_root.scale.x = jump_direction * absf(visual_root.scale.x)
	double_jump_available = true
	short_jump_cut_pending = true
	jump_input_lock_timer = config.jump_input_lock_time
	coyote_timer = 0.0


func _leave_ledge(preserve_velocity: bool) -> void:
	if not ledge_active:
		return

	var saved_velocity := velocity
	z_index = ledge_saved_z_index
	ledge_active = false
	ledge_pulling_up = false
	active_ledge = null
	ledge_pull_timer = 0.0
	ledge_regrab_timer = LEDGE_REGRAB_LOCK
	_clear_ledge_conflicting_input()

	velocity = saved_velocity if preserve_velocity else Vector2.ZERO


func _force_leave_ledge() -> void:
	if ledge_active:
		_leave_ledge(false)


func _find_ledge_candidate() -> LedgeAnchor:
	var best_ledge: LedgeAnchor = null
	var best_score := INF
	var hand_position := global_position + Vector2(0.0, -17.0)

	for node in get_tree().get_nodes_in_group(&"ledge_anchor"):
		if not (node is LedgeAnchor):
			continue

		var ledge := node as LedgeAnchor
		if not ledge.enabled:
			continue

		var edge_position := ledge.get_edge_position()
		var relative_x := global_position.x - edge_position.x
		var side := ledge.get_hang_side()

		if absf(relative_x) > 4.0 and signf(relative_x) != side:
			continue

		var hang_position := ledge.get_hang_position()
		var horizontal_distance := absf(global_position.x - hang_position.x)
		var hand_edge_delta := hand_position.y - edge_position.y
		var vertical_distance := absf(hand_edge_delta)

		if horizontal_distance > LEDGE_HORIZONTAL_DETECTION_RANGE:
			continue
		if hand_edge_delta < -LEDGE_HAND_Y_ABOVE_TOLERANCE:
			continue
		if vertical_distance > LEDGE_VERTICAL_DETECTION_RANGE:
			continue
		if not _is_approaching_ledge(ledge):
			continue
		if not _is_real_open_ledge_edge(ledge):
			continue
		if not _is_hang_position_clear(ledge):
			continue
		if not _is_pull_up_position_clear(ledge):
			continue

		var score := horizontal_distance + vertical_distance * 1.35
		if score < best_score:
			best_score = score
			best_ledge = ledge

	return best_ledge


func _is_approaching_ledge(ledge: LedgeAnchor) -> bool:
	var approach_direction := ledge.get_approach_direction()

	if (
		absf(velocity.x) >= LEDGE_APPROACH_MIN_SPEED
		and signf(velocity.x) == approach_direction
	):
		return true

	if (
		absf(movement_input) >= 0.20
		and signf(movement_input) == approach_direction
	):
		return true

	return facing_direction == approach_direction


func _is_real_open_ledge_edge(ledge: LedgeAnchor) -> bool:
	var edge_position := ledge.get_edge_position()
	var outside_direction := ledge.get_hang_side()
	var inside_direction := -outside_direction
	var inside_probe := edge_position + Vector2(inside_direction * 10.0, -8.0)
	var outside_probe := edge_position + Vector2(outside_direction * 10.0, -8.0)

	return (
		_has_floor_below_probe(inside_probe, 28.0)
		and not _has_floor_below_probe(outside_probe, 28.0)
	)


func _has_floor_below_probe(start_position: Vector2, distance: float) -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		start_position,
		start_position + Vector2(0.0, distance),
		LEDGE_WORLD_MASK
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _is_hang_position_clear(ledge: LedgeAnchor) -> bool:
	# While hanging, the player's capsule is expected to overlap the platform lip.
	# Exclude only the platform that owns this ledge; other walls still block the grab.
	return _is_player_shape_clear_at(ledge.get_hang_position(), ledge.get_support_body())


func _is_pull_up_position_clear(ledge: LedgeAnchor) -> bool:
	if not ledge.allow_pull_up:
		return false

	var support_body := ledge.get_support_body()
	var stand_position := ledge.get_stand_position()
	if not _is_player_shape_clear_at(stand_position, support_body):
		return false

	var floor_probe := stand_position + Vector2(0.0, LEDGE_STAND_FLOOR_PROBE_Y)
	return _has_floor_below_probe(floor_probe, LEDGE_STAND_FLOOR_PROBE_DISTANCE)


func _is_player_shape_clear_at(
	world_position: Vector2,
	ignored_body: CollisionObject2D = null
) -> bool:
	if standing_shape == null:
		return false

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = standing_shape
	query.transform = Transform2D(0.0, world_position)
	query.collision_mask = LEDGE_WORLD_MASK
	query.exclude = _get_shape_query_excludes(ignored_body)
	query.collide_with_bodies = true
	query.collide_with_areas = false

	return get_world_2d().direct_space_state.intersect_shape(query, 8).is_empty()


func _get_shape_query_excludes(ignored_body: CollisionObject2D = null) -> Array[RID]:
	var excludes: Array[RID] = [get_rid()]
	if ignored_body != null and is_instance_valid(ignored_body):
		excludes.append(ignored_body.get_rid())
	return excludes


func _should_consume_ledge_input(event: InputEvent) -> bool:
	if not ledge_active:
		return false

	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode
		if code == 0:
			code = key_event.keycode
		return code in [
			KEY_W,
			KEY_S,
			KEY_UP,
			KEY_DOWN,
			KEY_A,
			KEY_D,
			KEY_LEFT,
			KEY_RIGHT,
			KEY_SPACE,
		]

	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		return button_event.button_index in [
			JOY_BUTTON_A,
			JOY_BUTTON_DPAD_UP,
			JOY_BUTTON_DPAD_DOWN,
			JOY_BUTTON_DPAD_LEFT,
			JOY_BUTTON_DPAD_RIGHT,
		]

	if event is InputEventJoypadMotion:
		var motion_event := event as InputEventJoypadMotion
		return motion_event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]

	return false


func _clear_ledge_conflicting_input() -> void:
	keyboard_jump_queued = false
	keyboard_jump_direction_queued = 0.0
	gamepad_jump_queued = false
	jump_buffer_timer = 0.0
	buffered_jump_source = JumpInputSource.NONE
	buffered_jump_direction = 0.0
	keyboard_left_held = false
	keyboard_right_held = false
	keyboard_w_held = false
	keyboard_up_held = false
	keyboard_crouch_held = false
	keyboard_jump_held = keyboard_space_held


func get_debug_snapshot() -> Dictionary:
	var snapshot := super.get_debug_snapshot()
	snapshot["ledge_active"] = ledge_active
	snapshot["ledge_pulling_up"] = ledge_pulling_up
	snapshot["ledge_regrab"] = ledge_regrab_timer
	return snapshot
