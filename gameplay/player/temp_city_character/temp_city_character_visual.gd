extends Node2D

const FRAME_ROOT := "res://gameplay/player/temp_city_character/frames"
const AIM_UP_THRESHOLD := -0.30
const AIM_DOWN_THRESHOLD := 0.30
const GAMEPAD_VERTICAL_DEADZONE := 0.38

var player: PlayerController
var animated_sprite: AnimatedSprite2D
var hidden_visuals: Array[CanvasItem] = []
var last_ladder_active: bool = false
var last_ledge_active: bool = false


func _ready() -> void:
	player = get_parent().get_parent() as PlayerController
	if player == null:
		set_process(false)
		return

	animated_sprite = AnimatedSprite2D.new()
	animated_sprite.name = "CityTemporaryAnimatedSprite"
	animated_sprite.sprite_frames = _build_sprite_frames()
	animated_sprite.position = Vector2(0.0, -5.0)
	animated_sprite.centered = true
	animated_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animated_sprite.z_index = 5
	add_child(animated_sprite)

	_collect_and_hide_placeholder_visuals()

	if not player.movement_state_changed.is_connected(_on_movement_state_changed):
		player.movement_state_changed.connect(_on_movement_state_changed)

	_refresh_animation(true)


func _process(_delta: float) -> void:
	if player == null or animated_sprite == null:
		return

	_keep_placeholder_visuals_hidden()

	var ladder_active := bool(player.get("ladder_active"))
	var ledge_active := bool(player.get("ledge_active"))
	var traversal_changed := (
		ladder_active != last_ladder_active
		or ledge_active != last_ledge_active
	)
	last_ladder_active = ladder_active
	last_ledge_active = ledge_active

	_refresh_animation(traversal_changed)


func _on_movement_state_changed(_previous_state: int, new_state: int) -> void:
	var restart := new_state in [
		PlayerController.MovementState.JUMP_RISE,
		PlayerController.MovementState.HURT,
		PlayerController.MovementState.DEAD,
	]
	_refresh_animation(restart)


func _refresh_animation(force_restart: bool) -> void:
	if animated_sprite == null or player == null:
		return

	var desired_animation := _get_desired_animation()
	if animated_sprite.animation != desired_animation:
		animated_sprite.play(desired_animation)
		return

	if force_restart:
		animated_sprite.stop()
		animated_sprite.play(desired_animation)


func _get_desired_animation() -> StringName:
	if player.is_dead:
		return &"death"

	if bool(player.get("ladder_active")):
		return &"climb" if _has_vertical_input() else &"climb_idle"

	if bool(player.get("ledge_active")):
		return &"ledge"

	match player.movement_state:
		PlayerController.MovementState.RUN:
			return _aim_animation(&"run")
		PlayerController.MovementState.CROUCH_MOVE:
			return &"run_down"
		PlayerController.MovementState.CROUCH_IDLE:
			return &"idle_down"
		PlayerController.MovementState.JUMP_RISE, PlayerController.MovementState.FALL:
			return &"jump"
		PlayerController.MovementState.HURT:
			return &"hurt"
		PlayerController.MovementState.DEAD:
			return &"death"
		_:
			return _aim_animation(&"idle")


func _aim_animation(prefix: StringName) -> StringName:
	var aim_y := _get_aim_y()
	if aim_y <= AIM_UP_THRESHOLD:
		return StringName("%s_up" % String(prefix))
	if aim_y >= AIM_DOWN_THRESHOLD:
		return StringName("%s_down" % String(prefix))
	return StringName("%s_forward" % String(prefix))


func _get_aim_y() -> float:
	var weapon_controller := player.get_node_or_null("WeaponController")
	if weapon_controller == null:
		return 0.0

	var aim_value: Variant = weapon_controller.get("aim_direction")
	if aim_value is Vector2:
		return (aim_value as Vector2).y
	return 0.0


func _has_vertical_input() -> bool:
	if (
		Input.is_key_pressed(KEY_W)
		or Input.is_key_pressed(KEY_S)
		or Input.is_key_pressed(KEY_UP)
		or Input.is_key_pressed(KEY_DOWN)
	):
		return true

	for device_id in Input.get_connected_joypads():
		if (
			Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_UP)
			or Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_DOWN)
		):
			return true
		if absf(Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)) >= GAMEPAD_VERTICAL_DEADZONE:
			return true

	return false


func _build_sprite_frames() -> SpriteFrames:
	var result := SpriteFrames.new()
	if result.has_animation(&"default"):
		result.remove_animation(&"default")

	_add_animation(result, &"idle_forward", [0], 1.0, true)
	_add_animation(result, &"idle_up", [8], 1.0, true)
	_add_animation(result, &"idle_down", [16], 1.0, true)
	_add_animation(result, &"run_forward", [0, 1, 2, 3, 4, 5, 6, 7], 10.0, true)
	_add_animation(result, &"run_up", [8, 9, 10, 11, 12, 13, 14, 15], 10.0, true)
	_add_animation(result, &"run_down", [16, 17, 18, 19, 20, 21, 22, 23], 10.0, true)
	_add_animation(result, &"jump", [24, 25, 26, 27, 28, 29, 30, 31], 12.0, false)
	_add_animation(result, &"climb_idle", [8], 1.0, true)
	_add_animation(result, &"climb", [8, 10, 12, 14], 6.0, true)
	_add_animation(result, &"ledge", [24], 1.0, true)
	_add_animation(result, &"hurt", [33], 1.0, true)
	_add_animation(result, &"death", [32, 33, 34, 35, 36, 37], 8.0, false)
	return result


func _add_animation(
	frames: SpriteFrames,
	animation_name: StringName,
	frame_indices: Array,
	speed: float,
	looped: bool
) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, looped)

	for frame_index in frame_indices:
		var texture_path := "%s/frame_%02d.png" % [FRAME_ROOT, int(frame_index)]
		var texture := load(texture_path) as Texture2D
		if texture != null:
			frames.add_frame(animation_name, texture)


func _collect_and_hide_placeholder_visuals() -> void:
	hidden_visuals.clear()
	var visual_root := get_parent()
	for node_name in ["Body", "Core", "FaceMarker", "FootMarker"]:
		var visual := visual_root.get_node_or_null(node_name) as CanvasItem
		if visual != null:
			hidden_visuals.append(visual)

	for node_path in [
		"WeaponController/AimPivot/WeaponLine",
		"WeaponController/AimPivot/WeaponCore",
	]:
		var weapon_visual := player.get_node_or_null(node_path) as CanvasItem
		if weapon_visual != null:
			hidden_visuals.append(weapon_visual)

	_keep_placeholder_visuals_hidden()


func _keep_placeholder_visuals_hidden() -> void:
	for visual in hidden_visuals:
		if visual == null or not is_instance_valid(visual):
			continue
		var hidden_modulate := visual.self_modulate
		hidden_modulate.a = 0.0
		visual.self_modulate = hidden_modulate
