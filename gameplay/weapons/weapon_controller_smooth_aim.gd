extends "res://gameplay/weapons/weapon_controller.gd"

const GAMEPAD_REST_TURN_SPEED := 7.0
const GAMEPAD_MIN_TURN_SPEED := 4.0
const GAMEPAD_MAX_TURN_SPEED := 11.0
const GAMEPAD_REST_SIDE_THRESHOLD := 0.35
const VECTOR_EPSILON_SQUARED := 0.000001


func _update_gamepad_aim(delta: float, raw_stick: Vector2) -> void:
	aim_source = &"gamepad"
	mouse_aim_distance = 0.0
	var raw_length := minf(raw_stick.length(), 1.0)
	var target_direction := gamepad_rest_direction
	var turn_speed := GAMEPAD_REST_TURN_SPEED

	if raw_length > definition.gamepad_aim_deadzone:
		var remapped_strength := (
			(raw_length - definition.gamepad_aim_deadzone)
			/ maxf(1.0 - definition.gamepad_aim_deadzone, 0.001)
		)
		aim_input_strength = pow(
			clampf(remapped_strength, 0.0, 1.0), definition.gamepad_response_curve
		)

		if absf(raw_stick.x) >= GAMEPAD_REST_SIDE_THRESHOLD:
			gamepad_rest_direction = Vector2(signf(raw_stick.x), 0.0)

		target_direction = _clamp_gamepad_downward_aim(raw_stick.normalized())
		var sensitivity := SettingsManager.get_controller_aim_sensitivity()
		var sensitivity_alpha := clampf((sensitivity - 0.2) / 1.3, 0.0, 1.0)
		turn_speed = lerpf(GAMEPAD_MIN_TURN_SPEED, GAMEPAD_MAX_TURN_SPEED, sensitivity_alpha)
		turn_speed *= lerpf(0.58, 1.0, aim_input_strength)
		gamepad_aim_mode = &"free_clamped"
	else:
		aim_input_strength = 0.0
		target_direction = gamepad_rest_direction
		gamepad_aim_mode = &"rest_smooth"

	var smoothing_weight := 1.0 - exp(-turn_speed * maxf(delta, 0.0))
	var smoothed_angle := lerp_angle(
		aim_direction.angle(), target_direction.angle(), clampf(smoothing_weight, 0.0, 1.0)
	)
	aim_direction = Vector2.RIGHT.rotated(smoothed_angle).normalized()
	last_gamepad_aim = aim_direction


func _clamp_gamepad_downward_aim(direction: Vector2) -> Vector2:
	if direction.length_squared() <= VECTOR_EPSILON_SQUARED:
		return gamepad_rest_direction

	var normalized_direction := direction.normalized()
	if normalized_direction.y <= 0.0:
		return normalized_direction

	if normalized_direction.y <= absf(normalized_direction.x):
		return normalized_direction

	var side := signf(normalized_direction.x)
	if is_zero_approx(side):
		side = signf(gamepad_rest_direction.x)
	if is_zero_approx(side):
		side = 1.0
	return Vector2(side, 1.0).normalized()


func align_rest_aim_to_direction(horizontal_direction: float) -> void:
	if InputDeviceManager.active_device != &"gamepad":
		return
	if aim_input_strength > 0.0 or is_zero_approx(horizontal_direction):
		return
	gamepad_rest_direction = Vector2(signf(horizontal_direction), 0.0)
	gamepad_aim_mode = &"movement_rest_smooth"
