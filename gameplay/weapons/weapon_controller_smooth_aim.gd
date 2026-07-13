extends "res://gameplay/weapons/weapon_controller.gd"

const STEPPED_REST_SIDE_THRESHOLD := 0.35
const STEPPED_UP_READ_DEADZONE := 0.18
const STEPPED_DOWN_ENTRY_THRESHOLD := 0.78
const STEPPED_DOWN_LENGTH_THRESHOLD := 0.82
const STEPPED_UP_30_THRESHOLD := 15.0
const STEPPED_UP_50_THRESHOLD := 40.0
const STEPPED_UP_70_THRESHOLD := 60.0
const STEPPED_UP_90_THRESHOLD := 80.0
const STEPPED_DOWN_ANGLE := 30.0


func _read_gamepad_aim_vector() -> Vector2:
	var mapped_vector := Vector2(
		Input.get_action_raw_strength("aim_right")
			- Input.get_action_raw_strength("aim_left"),
		Input.get_action_raw_strength("aim_down")
			- Input.get_action_raw_strength("aim_up")
	)
	var strongest_vector := mapped_vector

	for device_id in Input.get_connected_joypads():
		_ensure_gamepad_axis_baseline(device_id)
		var right_x := Input.get_joy_axis(device_id, GAMEPAD_RIGHT_X_AXIS)
		var right_y := _read_device_vertical_aim(device_id, right_x)
		var device_vector := Vector2(right_x, right_y)
		if device_vector.length_squared() > strongest_vector.length_squared():
			strongest_vector = device_vector

	if strongest_vector.length() > definition.gamepad_aim_deadzone:
		return strongest_vector.limit_length(1.0)
	return Vector2.ZERO


func _read_device_vertical_aim(device_id: int, right_x: float) -> float:
	var standard_y := Input.get_joy_axis(device_id, GAMEPAD_RIGHT_Y_AXIS)
	if absf(standard_y) > GAMEPAD_ALTERNATE_AXIS_DEADZONE:
		confirmed_vertical_axis_by_device[device_id] = GAMEPAD_RIGHT_Y_AXIS
		return standard_y

	var confirmed_axis := int(
		confirmed_vertical_axis_by_device.get(device_id, GAMEPAD_RIGHT_Y_AXIS)
	)

	# Fire is mapped to a joypad motion axis on generic/DirectInput pads.
	# A trigger press must never be retained as vertical aim input.
	if (
		confirmed_axis != GAMEPAD_RIGHT_Y_AXIS
		and _is_axis_bound_to_fire(confirmed_axis)
	):
		confirmed_vertical_axis_by_device[device_id] = GAMEPAD_RIGHT_Y_AXIS
		confirmed_axis = GAMEPAD_RIGHT_Y_AXIS

	if confirmed_axis != GAMEPAD_RIGHT_Y_AXIS:
		var confirmed_value := _read_axis_delta(device_id, confirmed_axis)
		if absf(confirmed_value) > GAMEPAD_ALTERNATE_AXIS_DEADZONE:
			return confirmed_value

	var strongest_value := 0.0
	var strongest_axis := -1
	for axis_index in GAMEPAD_VERTICAL_AXIS_CANDIDATES:
		if _is_axis_bound_to_fire(axis_index):
			continue

		var candidate_value := _read_axis_delta(device_id, axis_index)
		if absf(candidate_value) <= GAMEPAD_ALTERNATE_AXIS_DEADZONE:
			continue
		if (
			(
				candidate_value < 0.0
				or confirmed_axis == axis_index
				or absf(right_x) > definition.gamepad_aim_deadzone
			)
			and absf(candidate_value) > absf(strongest_value)
		):
			strongest_value = candidate_value
			strongest_axis = axis_index

	if strongest_axis >= 0:
		confirmed_vertical_axis_by_device[device_id] = strongest_axis
	return strongest_value


func _is_axis_bound_to_fire(axis_index: int) -> bool:
	for input_event in InputMap.action_get_events(&"fire"):
		if not (input_event is InputEventJoypadMotion):
			continue
		var motion_event := input_event as InputEventJoypadMotion
		if motion_event.axis == axis_index:
			return true
	return false


func _update_gamepad_aim(_delta: float, raw_stick: Vector2) -> void:
	aim_source = &"gamepad"
	mouse_aim_distance = 0.0
	var raw_length := minf(raw_stick.length(), 1.0)

	if raw_length <= definition.gamepad_aim_deadzone:
		aim_input_strength = 0.0
		aim_direction = gamepad_rest_direction
		last_gamepad_aim = aim_direction
		gamepad_aim_mode = &"rest"
		return

	aim_input_strength = 1.0
	if absf(raw_stick.x) >= STEPPED_REST_SIDE_THRESHOLD:
		gamepad_rest_direction = Vector2(signf(raw_stick.x), 0.0)

	var side := signf(gamepad_rest_direction.x)
	if is_zero_approx(side):
		side = 1.0

	if (
		raw_stick.y >= STEPPED_DOWN_ENTRY_THRESHOLD
		and raw_length >= STEPPED_DOWN_LENGTH_THRESHOLD
	):
		aim_direction = _stepped_direction_from_degrees(side, STEPPED_DOWN_ANGLE)
		last_gamepad_aim = aim_direction
		gamepad_aim_mode = &"down_30"
		return

	if raw_stick.y < -STEPPED_UP_READ_DEADZONE:
		var stick_angle := rad_to_deg(
			atan2(-raw_stick.y, maxf(absf(raw_stick.x), 0.0001))
		)
		var snapped_angle := _select_stepped_upward_angle(stick_angle)
		aim_direction = _stepped_direction_from_degrees(side, -snapped_angle)
		last_gamepad_aim = aim_direction
		gamepad_aim_mode = StringName("up_%d" % roundi(snapped_angle))
		return

	aim_direction = gamepad_rest_direction
	last_gamepad_aim = aim_direction
	gamepad_aim_mode = &"horizontal"


func _select_stepped_upward_angle(stick_angle: float) -> float:
	if stick_angle < STEPPED_UP_30_THRESHOLD:
		return 0.0
	if stick_angle < STEPPED_UP_50_THRESHOLD:
		return 30.0
	if stick_angle < STEPPED_UP_70_THRESHOLD:
		return 50.0
	if stick_angle < STEPPED_UP_90_THRESHOLD:
		return 70.0
	return 90.0


func _stepped_direction_from_degrees(side: float, degrees: float) -> Vector2:
	var radians := deg_to_rad(absf(degrees))
	var vertical_sign := -1.0 if degrees < 0.0 else 1.0
	return Vector2(cos(radians) * side, sin(radians) * vertical_sign).normalized()


func align_rest_aim_to_direction(horizontal_direction: float) -> void:
	if InputDeviceManager.active_device != &"gamepad":
		return
	if aim_input_strength > 0.0 or is_zero_approx(horizontal_direction):
		return
	gamepad_rest_direction = Vector2(signf(horizontal_direction), 0.0)
	aim_direction = gamepad_rest_direction
	last_gamepad_aim = aim_direction
	gamepad_aim_mode = &"movement_rest"
