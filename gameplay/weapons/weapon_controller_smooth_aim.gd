extends "res://gameplay/weapons/weapon_controller.gd"

const STEPPED_REST_SIDE_THRESHOLD := 0.35
const STEPPED_VERTICAL_READ_DEADZONE := 0.18
const STEPPED_DOWN_ENTRY_THRESHOLD := 0.78
const STEPPED_DOWN_LENGTH_THRESHOLD := 0.82
const STEPPED_UP_30_THRESHOLD := 15.0
const STEPPED_UP_50_THRESHOLD := 40.0
const STEPPED_UP_70_THRESHOLD := 60.0
const STEPPED_UP_90_THRESHOLD := 80.0
const STEPPED_DOWN_ANGLE := 30.0

# Generic and DirectInput pads may expose right-stick Y on 3, 4 or 5.
# Keep a separate baseline for each candidate instead of relying on the base
# controller's simplified diagonal/vertical snap reader.
const STEPPED_VERTICAL_AXIS_CANDIDATES := [3, 4, 5]

var stepped_axis_baselines: Dictionary = {}


func _enter_tree() -> void:
	_capture_stepped_axis_baselines()


func _capture_stepped_axis_baselines() -> void:
	for device_id in Input.get_connected_joypads():
		for axis_index in STEPPED_VERTICAL_AXIS_CANDIDATES:
			var axis_key := "%d:%d" % [device_id, axis_index]
			stepped_axis_baselines[axis_key] = Input.get_joy_axis(device_id, axis_index)


func _ensure_stepped_axis_baseline(device_id: int, axis_index: int) -> void:
	var axis_key := "%d:%d" % [device_id, axis_index]
	if stepped_axis_baselines.has(axis_key):
		return

	var current_value := Input.get_joy_axis(device_id, axis_index)
	var inferred_baseline := 0.0
	if current_value <= -0.75:
		inferred_baseline = -1.0
	elif current_value >= 0.75:
		inferred_baseline = 1.0
	stepped_axis_baselines[axis_key] = inferred_baseline


func _read_stepped_axis_delta(device_id: int, axis_index: int) -> float:
	_ensure_stepped_axis_baseline(device_id, axis_index)
	var axis_key := "%d:%d" % [device_id, axis_index]
	var baseline := float(stepped_axis_baselines.get(axis_key, 0.0))

	# Trigger-style axes rest at -1 or +1. They are not suitable for gradual
	# vertical aiming and must not replace the real right-stick axis.
	if absf(baseline) >= 0.75:
		return 0.0

	return clampf(Input.get_joy_axis(device_id, axis_index) - baseline, -1.0, 1.0)


func _read_gamepad_aim_vector() -> Vector2:
	var mapped_vector := Vector2(
		Input.get_action_raw_strength(&"aim_right") - Input.get_action_raw_strength(&"aim_left"),
		Input.get_action_raw_strength(&"aim_down") - Input.get_action_raw_strength(&"aim_up")
	)
	var strongest_vector := mapped_vector

	for device_id in Input.get_connected_joypads():
		var right_x := Input.get_joy_axis(device_id, GAMEPAD_RIGHT_X_AXIS)
		var right_y := 0.0

		for axis_index in STEPPED_VERTICAL_AXIS_CANDIDATES:
			if _is_axis_bound_to_fire(axis_index):
				continue
			var candidate_y := _read_stepped_axis_delta(device_id, axis_index)
			if absf(candidate_y) > absf(right_y):
				right_y = candidate_y

		var device_vector := Vector2(right_x, right_y)
		if device_vector.length_squared() > strongest_vector.length_squared():
			strongest_vector = device_vector

	if strongest_vector.length() > definition.gamepad_aim_deadzone:
		return strongest_vector.limit_length(1.0)
	return Vector2.ZERO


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

	if raw_stick.y >= STEPPED_DOWN_ENTRY_THRESHOLD and raw_length >= STEPPED_DOWN_LENGTH_THRESHOLD:
		aim_direction = _stepped_direction_from_degrees(side, STEPPED_DOWN_ANGLE)
		last_gamepad_aim = aim_direction
		gamepad_aim_mode = &"down_30"
		return

	if raw_stick.y < -STEPPED_VERTICAL_READ_DEADZONE:
		var stick_angle := rad_to_deg(atan2(-raw_stick.y, maxf(absf(raw_stick.x), 0.0001)))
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
