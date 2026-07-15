extends "res://gameplay/player/player_controller.gd"

const LADDER_ENTRY_DEADZONE := 0.34
const LADDER_ENTRY_HORIZONTAL_RANGE := 88.0
const LADDER_ENTRY_VERTICAL_PADDING := 96.0
const LADDER_END_ENTRY_ZONE := 46.0
const LADDER_REENTRY_LOCK := 0.34
const LADDER_SIDE_EXIT_THRESHOLD := 0.52
const LADDER_ENTRY_HORIZONTAL_DOMINANCE := 1.18
const LADDER_SIDE_EXIT_LOCK := 0.16
const LADDER_END_EXIT_WINDOW := 24.0
const LADDER_WORLD_MASK := (1 << 0) | (1 << 11)
const LADDER_PLAYER_HALF_HEIGHT := 24.0
const LADDER_SIDE_EXIT_VERTICAL_TOLERANCE := 31.0
const LADDER_SIDE_EXIT_PROBE_UP := 36.0
const LADDER_SIDE_EXIT_PROBE_DOWN := 40.0
const LADDER_SIDE_EXIT_PROBE_DISTANCES := [30.0, 44.0, 58.0]
const LADDER_EXIT_SURFACE_OFFSET := 1.5

@export var ladder_climb_speed: float = 138.0
@export var ladder_side_jump_speed: float = 175.0
@export var ladder_jump_vertical_factor: float = 0.82
@export var ladder_drop_speed: float = 105.0

var ladder_active: bool = false
var active_ladder: LadderArea
var ladder_reentry_timer: float = 0.0
var ladder_saved_z_index: int = 0
var ladder_requires_vertical_neutral: bool = false
var ladder_side_exit_lock_timer: float = 0.0


func _input(event: InputEvent) -> void:
	if _should_consume_ladder_input(event):
		get_viewport().set_input_as_handled()
		return

	super._input(event)


func _physics_process(delta: float) -> void:
	ladder_reentry_timer = maxf(ladder_reentry_timer - delta, 0.0)
	ladder_side_exit_lock_timer = maxf(ladder_side_exit_lock_timer - delta, 0.0)

	var vertical_axis := _read_ladder_vertical_axis()
	var horizontal_axis := Input.get_axis(&"move_left", &"move_right")
	if (
		ladder_requires_vertical_neutral
		and absf(vertical_axis) < LADDER_ENTRY_DEADZONE
	):
		ladder_requires_vertical_neutral = false

	if ladder_active:
		_update_ladder_motion(delta)
		return

	if (
		not is_dead
		and hitstun_timer <= 0.0
		and ladder_reentry_timer <= 0.0
		and not ladder_requires_vertical_neutral
		and _has_ladder_entry_intent(vertical_axis, horizontal_axis)
	):
		var candidate := _find_nearby_ladder()
		if candidate != null and _can_enter_ladder(candidate, vertical_axis):
			_enter_ladder(candidate)
			_update_ladder_motion(delta)
			return

	super._physics_process(delta)


func reset_to(world_position: Vector2) -> void:
	_force_leave_ladder()
	ladder_requires_vertical_neutral = true
	super.reset_to(world_position)


func recover_to_last_floor() -> void:
	_force_leave_ladder()
	ladder_requires_vertical_neutral = true
	super.recover_to_last_floor()


func _enter_ladder(ladder: LadderArea) -> void:
	active_ladder = ladder
	ladder_active = true
	ladder_reentry_timer = 0.0
	ladder_requires_vertical_neutral = false
	ladder_side_exit_lock_timer = LADDER_SIDE_EXIT_LOCK

	if is_crouching:
		_set_crouching(false, true)

	ladder_saved_z_index = z_index
	z_index = 20
	velocity = Vector2.ZERO
	movement_input = 0.0
	global_position.x = ladder.get_center_x()
	global_position.y = clampf(
		global_position.y,
		ladder.get_climb_min_y(),
		ladder.get_climb_max_y()
	)

	double_jump_available = false
	short_jump_cut_pending = false
	coyote_timer = 0.0
	_clear_ladder_conflicting_input()


func _update_ladder_motion(delta: float) -> void:
	if (
		is_dead
		or hitstun_timer > 0.0
		or active_ladder == null
		or not is_instance_valid(active_ladder)
	):
		_leave_ladder(true)
		return

	var vertical_axis := _read_ladder_vertical_axis()
	var horizontal_axis := Input.get_axis(&"move_left", &"move_right")

	if Input.is_action_just_pressed(&"jump"):
		if vertical_axis > 0.45 and absf(horizontal_axis) < 0.25:
			_drop_from_ladder()
		else:
			_jump_from_ladder(horizontal_axis)
		return

	var top_y := active_ladder.get_top_exit_y()
	var bottom_y := active_ladder.get_bottom_exit_y()
	var near_top := global_position.y <= top_y + LADDER_END_EXIT_WINDOW
	var near_bottom := global_position.y >= bottom_y - LADDER_END_EXIT_WINDOW

	if (
		ladder_side_exit_lock_timer <= 0.0
		and absf(horizontal_axis) >= LADDER_SIDE_EXIT_THRESHOLD
	):
		var side_direction := signf(horizontal_axis)
		var side_exit := _find_side_platform_exit(side_direction)
		if not side_exit.is_empty():
			var exit_position: Vector2 = side_exit.get(
				"position",
				global_position
			)
			_exit_ladder_to_side(exit_position, side_direction)
			return

		if near_top or near_bottom:
			var end_y := top_y if near_top else bottom_y
			_exit_ladder_to_side(
				_resolve_floor_exit_position(end_y),
				side_direction
			)
			return

	var next_y := global_position.y
	if absf(vertical_axis) >= LADDER_ENTRY_DEADZONE:
		next_y += vertical_axis * ladder_climb_speed * delta

	global_position.x = active_ladder.get_center_x()
	global_position.y = clampf(next_y, top_y, bottom_y)
	velocity = Vector2.ZERO
	movement_input = 0.0
	_clear_ladder_conflicting_input()

	if vertical_axis < -LADDER_ENTRY_DEADZONE and global_position.y <= top_y + 0.5:
		_exit_ladder_to_platform(top_y)
		return

	if vertical_axis > LADDER_ENTRY_DEADZONE and global_position.y >= bottom_y - 0.5:
		_exit_ladder_to_platform(bottom_y)


func _exit_ladder_to_platform(exit_y: float) -> void:
	var exit_position := _resolve_floor_exit_position(exit_y)
	global_position = exit_position
	_leave_ladder(false)
	velocity = Vector2.ZERO
	last_floor_position = exit_position


func _exit_ladder_to_side(
	exit_position: Vector2,
	horizontal_direction: float
) -> void:
	var direction := signf(horizontal_direction)
	if is_zero_approx(direction):
		direction = facing_direction
	if is_zero_approx(direction):
		direction = 1.0

	global_position = exit_position
	_leave_ladder(false)
	velocity = Vector2(
		direction * config.max_run_speed * 0.66,
		0.0
	)
	facing_direction = direction
	camera_look_direction = direction
	visual_root.scale.x = direction * absf(visual_root.scale.x)
	last_floor_position = exit_position
	_update_movement_state(is_on_floor())


func _find_side_platform_exit(direction: float) -> Dictionary:
	if active_ladder == null or is_zero_approx(direction):
		return {}

	var foot_y := global_position.y + LADDER_PLAYER_HALF_HEIGHT
	var space_state := get_world_2d().direct_space_state

	for probe_distance in LADDER_SIDE_EXIT_PROBE_DISTANCES:
		var probe_x := (
			active_ladder.get_center_x()
			+ direction * float(probe_distance)
		)
		var ray_start := Vector2(
			probe_x,
			foot_y - LADDER_SIDE_EXIT_PROBE_UP
		)
		var ray_end := Vector2(
			probe_x,
			foot_y + LADDER_SIDE_EXIT_PROBE_DOWN
		)
		var query := PhysicsRayQueryParameters2D.create(
			ray_start,
			ray_end,
			LADDER_WORLD_MASK
		)
		query.exclude = [get_rid()]
		query.collide_with_areas = false
		query.collide_with_bodies = true

		var hit := space_state.intersect_ray(query)
		if hit.is_empty():
			continue

		var hit_position: Vector2 = hit.get("position", ray_end)
		if (
			absf(hit_position.y - foot_y)
			> LADDER_SIDE_EXIT_VERTICAL_TOLERANCE
		):
			continue

		var support_body := hit.get("collider") as CollisionObject2D
		var exit_position := Vector2(
			probe_x,
			hit_position.y
			- LADDER_PLAYER_HALF_HEIGHT
			- LADDER_EXIT_SURFACE_OFFSET
		)

		if not _is_ladder_exit_position_clear(
			exit_position,
			support_body
		):
			continue

		return {
			"position": exit_position,
			"support": support_body,
		}

	return {}


func _resolve_floor_exit_position(exit_y: float) -> Vector2:
	if active_ladder == null:
		return Vector2(global_position.x, exit_y)

	var probe_x := active_ladder.get_center_x()
	var expected_foot_y := exit_y + LADDER_PLAYER_HALF_HEIGHT
	var ray_start := Vector2(probe_x, expected_foot_y - 30.0)
	var ray_end := Vector2(probe_x, expected_foot_y + 48.0)
	var query := PhysicsRayQueryParameters2D.create(
		ray_start,
		ray_end,
		LADDER_WORLD_MASK
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector2(probe_x, exit_y)

	var hit_position: Vector2 = hit.get("position", ray_end)
	return Vector2(
		probe_x,
		hit_position.y
		- LADDER_PLAYER_HALF_HEIGHT
		- LADDER_EXIT_SURFACE_OFFSET
	)


func _is_ladder_exit_position_clear(
	exit_position: Vector2,
	support_body: CollisionObject2D
) -> bool:
	if standing_shape == null:
		return true

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = standing_shape
	query.transform = Transform2D(0.0, exit_position)
	query.collision_mask = LADDER_WORLD_MASK
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var excludes: Array[RID] = [get_rid()]
	if support_body != null:
		excludes.append(support_body.get_rid())
	query.exclude = excludes

	return get_world_2d().direct_space_state.intersect_shape(
		query,
		8
	).is_empty()


func _jump_from_ladder(horizontal_axis: float) -> void:
	var jump_direction := signf(horizontal_axis)
	if is_zero_approx(jump_direction):
		jump_direction = facing_direction
	if is_zero_approx(jump_direction):
		jump_direction = 1.0

	_leave_ladder(false)
	velocity = Vector2(
		jump_direction * ladder_side_jump_speed,
		config.jump_velocity * ladder_jump_vertical_factor
	)
	facing_direction = jump_direction
	camera_look_direction = jump_direction
	visual_root.scale.x = jump_direction * absf(visual_root.scale.x)
	double_jump_available = true
	short_jump_cut_pending = true
	jump_input_lock_timer = config.jump_input_lock_time
	coyote_timer = 0.0


func _drop_from_ladder() -> void:
	_leave_ladder(false)
	velocity = Vector2(0.0, ladder_drop_speed)
	double_jump_available = true
	short_jump_cut_pending = false
	coyote_timer = 0.0


func _leave_ladder(preserve_velocity: bool) -> void:
	if not ladder_active:
		return

	var saved_velocity := velocity
	z_index = ladder_saved_z_index
	ladder_active = false
	active_ladder = null
	ladder_reentry_timer = LADDER_REENTRY_LOCK
	ladder_requires_vertical_neutral = true
	_clear_ladder_conflicting_input()

	velocity = saved_velocity if preserve_velocity else Vector2.ZERO


func _force_leave_ladder() -> void:
	if ladder_active:
		_leave_ladder(false)


func _find_nearby_ladder() -> LadderArea:
	var best_ladder: LadderArea = null
	var best_distance := INF

	for node in get_tree().get_nodes_in_group(&"ladder_area"):
		if not (node is LadderArea):
			continue

		var ladder := node as LadderArea
		var horizontal_distance := absf(
			global_position.x - ladder.get_center_x()
		)
		if horizontal_distance > LADDER_ENTRY_HORIZONTAL_RANGE:
			continue

		var top_limit := (
			ladder.get_top_exit_y()
			- LADDER_ENTRY_VERTICAL_PADDING
		)
		var bottom_limit := (
			ladder.get_bottom_world_y()
			+ LADDER_ENTRY_VERTICAL_PADDING
		)
		if global_position.y < top_limit or global_position.y > bottom_limit:
			continue

		if horizontal_distance < best_distance:
			best_distance = horizontal_distance
			best_ladder = ladder

	return best_ladder


func _has_ladder_entry_intent(vertical_axis: float, horizontal_axis: float) -> bool:
	if absf(vertical_axis) < LADDER_ENTRY_DEADZONE:
		return false
	return absf(vertical_axis) >= absf(horizontal_axis) * LADDER_ENTRY_HORIZONTAL_DOMINANCE


func _can_enter_ladder(ladder: LadderArea, vertical_axis: float) -> bool:
	if not _has_ladder_entry_intent(vertical_axis, Input.get_axis(&"move_left", &"move_right")):
		return false

	var top_y := ladder.get_top_exit_y()
	var bottom_y := ladder.get_bottom_exit_y()
	var distance_to_top := absf(global_position.y - top_y)
	var distance_to_bottom := absf(global_position.y - bottom_y)
	var near_top_end := distance_to_top <= LADDER_END_ENTRY_ZONE
	var near_bottom_end := distance_to_bottom <= LADDER_END_ENTRY_ZONE

	# At the real ends, preserve natural one-way entry:
	# down from the top platform, up from the bottom floor.
	if near_top_end and not near_bottom_end:
		return vertical_axis > LADDER_ENTRY_DEADZONE
	if near_bottom_end and not near_top_end:
		return vertical_axis < -LADDER_ENTRY_DEADZONE

	# A platform crossing the middle of a long ladder is a two-way entry.
	# Up starts climbing upward, down starts descending immediately.
	return true


func _read_ladder_vertical_axis() -> float:
	var keyboard_axis := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard_axis -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard_axis += 1.0

	if not is_zero_approx(keyboard_axis):
		return clampf(keyboard_axis, -1.0, 1.0)

	var strongest_axis := 0.0
	for device_id in Input.get_connected_joypads():
		var device_axis := Input.get_joy_axis(
			device_id,
			JOY_AXIS_LEFT_Y
		)
		if Input.is_joy_button_pressed(
			device_id,
			JOY_BUTTON_DPAD_UP
		):
			device_axis = -1.0
		elif Input.is_joy_button_pressed(
			device_id,
			JOY_BUTTON_DPAD_DOWN
		):
			device_axis = 1.0

		if absf(device_axis) > absf(strongest_axis):
			strongest_axis = device_axis

	return (
		strongest_axis
		if absf(strongest_axis) >= LADDER_ENTRY_DEADZONE
		else 0.0
	)


func _should_consume_ladder_input(event: InputEvent) -> bool:
	if ladder_active:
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
				KEY_SPACE,
			]

		if event is InputEventJoypadButton:
			var button_event := event as InputEventJoypadButton
			return button_event.button_index in [
				JOY_BUTTON_A,
				JOY_BUTTON_DPAD_UP,
				JOY_BUTTON_DPAD_DOWN,
			]

		if event is InputEventJoypadMotion:
			return (
				(event as InputEventJoypadMotion).axis
				== JOY_AXIS_LEFT_Y
			)

		return false

	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode
		if code == 0:
			code = key_event.keycode
		if code not in [KEY_W, KEY_S, KEY_UP, KEY_DOWN]:
			return false
		if ladder_requires_vertical_neutral:
			return false

		var candidate := _find_nearby_ladder()
		if candidate == null:
			return false

		var requested_axis := (
			-1.0
			if code in [KEY_W, KEY_UP]
			else 1.0
		)
		return _can_enter_ladder(candidate, requested_axis)

	return false


func _clear_ladder_conflicting_input() -> void:
	keyboard_jump_queued = false
	keyboard_jump_direction_queued = 0.0
	gamepad_jump_queued = false
	jump_buffer_timer = 0.0
	buffered_jump_source = JumpInputSource.NONE
	buffered_jump_direction = 0.0
	keyboard_w_held = false
	keyboard_up_held = false
	keyboard_crouch_held = false
	keyboard_jump_held = keyboard_space_held
