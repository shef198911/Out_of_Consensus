extends "res://gameplay/player/player_controller.gd"

const LADDER_ENTRY_DEADZONE := 0.34
const LADDER_ENTRY_HORIZONTAL_RANGE := 70.0
const LADDER_ENTRY_VERTICAL_PADDING := 96.0
const LADDER_REENTRY_LOCK := 0.18
const LADDER_SIDE_EXIT_THRESHOLD := 0.62
const LADDER_SIDE_EXIT_WINDOW := 22.0

@export var ladder_climb_speed: float = 138.0
@export var ladder_side_jump_speed: float = 175.0
@export var ladder_jump_vertical_factor: float = 0.82
@export var ladder_drop_speed: float = 105.0

var ladder_active: bool = false
var active_ladder: LadderArea
var ladder_reentry_timer: float = 0.0
var ladder_saved_z_index: int = 0


func _input(event: InputEvent) -> void:
	if _should_consume_ladder_input(event):
		get_viewport().set_input_as_handled()
		return

	super._input(event)


func _physics_process(delta: float) -> void:
	ladder_reentry_timer = maxf(ladder_reentry_timer - delta, 0.0)

	if ladder_active:
		_update_ladder_motion(delta)
		return

	if not is_dead and hitstun_timer <= 0.0 and ladder_reentry_timer <= 0.0:
		var vertical_axis := _read_ladder_vertical_axis()
		if absf(vertical_axis) >= LADDER_ENTRY_DEADZONE:
			var candidate := _find_nearby_ladder()
			if candidate != null and _can_enter_ladder(candidate, vertical_axis):
				_enter_ladder(candidate)
				_update_ladder_motion(delta)
				return

	super._physics_process(delta)


func reset_to(world_position: Vector2) -> void:
	_force_leave_ladder()
	super.reset_to(world_position)


func recover_to_last_floor() -> void:
	_force_leave_ladder()
	super.recover_to_last_floor()


func _enter_ladder(ladder: LadderArea) -> void:
	active_ladder = ladder
	ladder_active = true
	ladder_reentry_timer = 0.0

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
	var near_top := global_position.y <= top_y + LADDER_SIDE_EXIT_WINDOW
	var near_bottom := global_position.y >= bottom_y - LADDER_SIDE_EXIT_WINDOW

	if absf(horizontal_axis) >= LADDER_SIDE_EXIT_THRESHOLD and (near_top or near_bottom):
		global_position.y = top_y if near_top else bottom_y
		_leave_ladder(false)
		velocity.x = signf(horizontal_axis) * config.max_run_speed * 0.72
		facing_direction = signf(horizontal_axis)
		camera_look_direction = facing_direction
		visual_root.scale.x = facing_direction * absf(visual_root.scale.x)
		last_floor_position = global_position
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
	global_position.x = active_ladder.get_center_x()
	global_position.y = exit_y
	_leave_ladder(false)
	velocity = Vector2.ZERO
	last_floor_position = global_position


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
		var horizontal_distance := absf(global_position.x - ladder.get_center_x())
		if horizontal_distance > LADDER_ENTRY_HORIZONTAL_RANGE:
			continue

		var top_limit := ladder.get_top_exit_y() - LADDER_ENTRY_VERTICAL_PADDING
		var bottom_limit := ladder.get_bottom_world_y() + LADDER_ENTRY_VERTICAL_PADDING
		if global_position.y < top_limit or global_position.y > bottom_limit:
			continue

		if horizontal_distance < best_distance:
			best_distance = horizontal_distance
			best_ladder = ladder

	return best_ladder


func _can_enter_ladder(ladder: LadderArea, vertical_axis: float) -> bool:
	var top_y := ladder.get_top_exit_y()
	var bottom_y := ladder.get_bottom_exit_y()
	var middle_y := (top_y + bottom_y) * 0.5

	if global_position.y >= middle_y:
		return vertical_axis < -LADDER_ENTRY_DEADZONE

	return vertical_axis > LADDER_ENTRY_DEADZONE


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
		var device_axis := Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)
		if Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_UP):
			device_axis = -1.0
		elif Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_DOWN):
			device_axis = 1.0

		if absf(device_axis) > absf(strongest_axis):
			strongest_axis = device_axis

	return strongest_axis if absf(strongest_axis) >= LADDER_ENTRY_DEADZONE else 0.0


func _should_consume_ladder_input(event: InputEvent) -> bool:
	if ladder_active:
		if event is InputEventKey:
			var key_event := event as InputEventKey
			var code := key_event.physical_keycode
			if code == 0:
				code = key_event.keycode
			return code in [KEY_W, KEY_S, KEY_UP, KEY_DOWN, KEY_SPACE]

		if event is InputEventJoypadButton:
			var button_event := event as InputEventJoypadButton
			return button_event.button_index in [
				JOY_BUTTON_A,
				JOY_BUTTON_DPAD_UP,
				JOY_BUTTON_DPAD_DOWN,
			]

		if event is InputEventJoypadMotion:
			return (event as InputEventJoypadMotion).axis == JOY_AXIS_LEFT_Y

		return false

	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode
		if code == 0:
			code = key_event.keycode
		if code not in [KEY_W, KEY_S, KEY_UP, KEY_DOWN]:
			return false
		return _find_nearby_ladder() != null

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
