extends Node

const TURN_DEADZONE := 0.40
const ACTIVE_AIM_DEADZONE := 0.08

var player: Node2D
var visual_root: Node2D
var weapon: Node
var configured := false
var ladder_body_direction := 0.0


func configure(_level: Node, p_player: Node2D, _blockout: Node2D) -> void:
	player = p_player
	configured = true
	if is_node_ready():
		_capture_nodes()
		set_process(true)


func _ready() -> void:
	# WeaponController updates stepped aim first. This node runs afterwards,
	# turns Rin's body, but never destroys the selected 30/50/70/90 degree aim.
	process_priority = 1000
	set_process(configured)
	if configured:
		_capture_nodes()


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	if not bool(player.get("ladder_active")):
		ladder_body_direction = 0.0
		return

	if weapon == null or not is_instance_valid(weapon):
		_capture_nodes()

	var horizontal_axis := _read_horizontal_axis()
	var weapon_aim_active := _is_weapon_aim_active()
	var weapon_direction := _get_weapon_direction()

	# Explicit weapon aim owns body direction while aiming on the ladder.
	# A pure 90-degree upward aim keeps the last horizontal body direction.
	if (
		weapon_aim_active
		and absf(weapon_direction.x) >= ACTIVE_AIM_DEADZONE
	):
		ladder_body_direction = signf(weapon_direction.x)
	elif absf(horizontal_axis) >= TURN_DEADZONE:
		ladder_body_direction = signf(horizontal_axis)
		_set_weapon_rest_direction(ladder_body_direction)

	if is_zero_approx(ladder_body_direction):
		ladder_body_direction = float(player.get("facing_direction"))
	if is_zero_approx(ladder_body_direction):
		ladder_body_direction = 1.0

	_apply_body_facing(ladder_body_direction)


func _capture_nodes() -> void:
	if player == null:
		return
	visual_root = player.find_child("VisualRoot", true, false) as Node2D
	if player.has_method(&"get_weapon_controller"):
		weapon = player.call(&"get_weapon_controller")


func _read_horizontal_axis() -> float:
	var keyboard_axis := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard_axis -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard_axis += 1.0
	if not is_zero_approx(keyboard_axis):
		return clampf(keyboard_axis, -1.0, 1.0)

	return Input.get_axis(&"move_left", &"move_right")


func _is_weapon_aim_active() -> bool:
	if weapon == null:
		return false
	return float(weapon.get("aim_input_strength")) > 0.0


func _get_weapon_direction() -> Vector2:
	if weapon == null:
		return Vector2.ZERO
	var direction_variant = weapon.get("aim_direction")
	if direction_variant is Vector2:
		return direction_variant as Vector2
	return Vector2.ZERO


func _set_weapon_rest_direction(direction: float) -> void:
	if weapon == null or is_zero_approx(direction):
		return
	if _is_weapon_aim_active():
		# Never overwrite an active stepped upward aim.
		return

	var horizontal_direction := Vector2(signf(direction), 0.0)
	weapon.set("gamepad_rest_direction", horizontal_direction)
	weapon.set("last_gamepad_aim", horizontal_direction)
	weapon.set("aim_direction", horizontal_direction)
	weapon.set("gamepad_aim_mode", &"ladder_rest")


func _apply_body_facing(direction: float) -> void:
	var horizontal_direction := signf(direction)
	if is_zero_approx(horizontal_direction):
		return

	player.set("facing_direction", horizontal_direction)
	player.set("camera_look_direction", horizontal_direction)

	if visual_root == null or not is_instance_valid(visual_root):
		visual_root = player.find_child("VisualRoot", true, false) as Node2D
	if visual_root != null:
		visual_root.scale.x = horizontal_direction * absf(visual_root.scale.x)
