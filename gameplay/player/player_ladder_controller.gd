class_name PlayerLadderController
extends Node

signal ladder_state_changed(is_climbing: bool)

const CLIMB_DEADZONE := 0.34
const SIDE_EXIT_THRESHOLD := 0.62
const SIDE_EXIT_WINDOW := 20.0
const EXIT_REENTRY_LOCK := 0.18
const LADDER_WORLD_LAYER := 1

@export var climb_speed: float = 138.0
@export var horizontal_snap_speed: float = 430.0
@export var side_jump_speed: float = 175.0
@export var side_jump_vertical_factor: float = 0.82
@export var drop_speed: float = 105.0

var player: PlayerController
var ladder_detector: Area2D
var active_ladder: LadderArea
var is_climbing: bool = false
var exit_lock_timer: float = 0.0
var original_world_collision_enabled: bool = true
var original_player_z_index: int = 0


func configure(p_player: PlayerController, p_detector: Area2D) -> void:
	player = p_player
	ladder_detector = p_detector


func _ready() -> void:
	process_physics_priority = -100

	if player == null:
		player = get_parent() as PlayerController

	if player == null or ladder_detector == null:
		set_physics_process(false)
		return

	player.player_damaged.connect(_on_player_damaged)
	player.player_died.connect(_on_player_died)
	player.player_respawned.connect(_on_player_respawned)


func _physics_process(delta: float) -> void:
	exit_lock_timer = maxf(exit_lock_timer - delta, 0.0)

	if player == null or not is_instance_valid(player):
		return

	if is_climbing:
		if (
			player.is_dead
			or player.hitstun_timer > 0.0
			or active_ladder == null
			or not is_instance_valid(active_ladder)
			or not active_ladder.contains_player_position(player.global_position, 96.0)
		):
			_leave_ladder(true)
			return

		_update_climbing(delta)
		return

	if not player.is_physics_processing():
		return
	if player.is_dead or player.hitstun_timer > 0.0:
		return
	if exit_lock_timer > 0.0:
		return

	var vertical_axis := _get_vertical_axis()
	if absf(vertical_axis) < CLIMB_DEADZONE:
		return

	var candidate := _get_best_ladder_candidate()
	if candidate == null:
		return
	if not candidate.can_enter_from(player.global_position, vertical_axis):
		return

	_enter_ladder(candidate)


func _enter_ladder(ladder: LadderArea) -> void:
	active_ladder = ladder
	is_climbing = true
	exit_lock_timer = 0.0

	if player.is_crouching:
		player._set_crouching(false, true)

	original_world_collision_enabled = player.get_collision_mask_value(LADDER_WORLD_LAYER)
	original_player_z_index = player.z_index
	player.z_index = 6
	player.set_collision_mask_value(LADDER_WORLD_LAYER, false)
	player.set_physics_process(false)

	player.velocity = Vector2.ZERO
	player.movement_input = 0.0
	player.global_position.x = move_toward(
		player.global_position.x,
		active_ladder.get_center_x(),
		18.0
	)
	player.global_position.y = clampf(
		player.global_position.y,
		active_ladder.get_climb_min_y(),
		active_ladder.get_climb_max_y()
	)

	player.double_jump_available = false
	player.short_jump_cut_pending = false
	player.coyote_timer = 0.0
	_clear_queued_jump_input()
	ladder_state_changed.emit(true)


func _update_climbing(delta: float) -> void:
	var vertical_axis := _get_vertical_axis()
	var horizontal_axis := Input.get_axis(&"move_left", &"move_right")

	if Input.is_action_just_pressed(&"jump"):
		if vertical_axis > 0.45 and absf(horizontal_axis) < 0.25:
			_drop_from_ladder()
		else:
			_jump_from_ladder(horizontal_axis)
		return

	var top_exit_y := active_ladder.get_top_exit_y()
	var bottom_exit_y := active_ladder.get_bottom_exit_y()
	var near_top := player.global_position.y <= top_exit_y + SIDE_EXIT_WINDOW
	var near_bottom := player.global_position.y >= bottom_exit_y - SIDE_EXIT_WINDOW

	if vertical_axis < -CLIMB_DEADZONE and player.global_position.y <= top_exit_y + 0.8:
		_exit_to_platform(top_exit_y)
		return

	if vertical_axis > CLIMB_DEADZONE and player.global_position.y >= bottom_exit_y - 0.8:
		_exit_to_platform(bottom_exit_y)
		return

	if absf(horizontal_axis) >= SIDE_EXIT_THRESHOLD and (near_top or near_bottom):
		player.global_position.y = top_exit_y if near_top else bottom_exit_y
		_leave_ladder(false)
		player.velocity.x = signf(horizontal_axis) * player.config.max_run_speed * 0.72
		player.camera_look_direction = signf(horizontal_axis)
		player.facing_direction = signf(horizontal_axis)
		player.last_floor_position = player.global_position
		return

	player.global_position.x = move_toward(
		player.global_position.x,
		active_ladder.get_center_x(),
		horizontal_snap_speed * delta
	)

	player.velocity = Vector2.ZERO
	player.movement_input = 0.0

	if not is_zero_approx(horizontal_axis):
		player.facing_direction = signf(horizontal_axis)
		player.camera_look_direction = signf(horizontal_axis)
		player.visual_root.scale.x = (
			player.facing_direction * absf(player.visual_root.scale.x)
		)

	var climb_delta := 0.0
	if absf(vertical_axis) >= CLIMB_DEADZONE:
		climb_delta = vertical_axis * climb_speed * delta

	player.global_position = Vector2(
		move_toward(
			player.global_position.x,
			active_ladder.get_center_x(),
			horizontal_snap_speed * delta
		),
		clampf(
			player.global_position.y + climb_delta,
			active_ladder.get_climb_min_y(),
			active_ladder.get_climb_max_y()
		)
	)

	_clear_queued_jump_input()


func _exit_to_platform(exit_y: float) -> void:
	player.global_position.x = active_ladder.get_center_x()
	player.global_position.y = exit_y
	_leave_ladder(false)
	player.velocity = Vector2.ZERO
	player.last_floor_position = player.global_position


func _jump_from_ladder(horizontal_axis: float) -> void:
	var jump_direction := signf(horizontal_axis)
	if is_zero_approx(jump_direction):
		jump_direction = player.facing_direction
	if is_zero_approx(jump_direction):
		jump_direction = 1.0

	_leave_ladder(false)
	player.velocity = Vector2(
		jump_direction * side_jump_speed,
		player.config.jump_velocity * side_jump_vertical_factor
	)
	player.facing_direction = jump_direction
	player.camera_look_direction = jump_direction
	player.visual_root.scale.x = jump_direction * absf(player.visual_root.scale.x)
	player.double_jump_available = true
	player.short_jump_cut_pending = true
	player.jump_input_lock_timer = player.config.jump_input_lock_time
	player.coyote_timer = 0.0


func _drop_from_ladder() -> void:
	_leave_ladder(false)
	player.velocity = Vector2(0.0, drop_speed)
	player.double_jump_available = true
	player.short_jump_cut_pending = false
	player.coyote_timer = 0.0


func _leave_ladder(preserve_velocity: bool) -> void:
	if not is_climbing:
		return

	var saved_velocity := player.velocity
	player.set_collision_mask_value(
		LADDER_WORLD_LAYER,
		original_world_collision_enabled
	)
	player.z_index = original_player_z_index
	player.set_physics_process(true)

	is_climbing = false
	active_ladder = null
	exit_lock_timer = EXIT_REENTRY_LOCK
	_clear_queued_jump_input()

	if preserve_velocity:
		player.velocity = saved_velocity
	else:
		player.velocity = Vector2.ZERO

	ladder_state_changed.emit(false)


func _get_best_ladder_candidate() -> LadderArea:
	var best_ladder: LadderArea = null
	var best_distance := INF

	if ladder_detector != null:
		for area in ladder_detector.get_overlapping_areas():
			if not (area is LadderArea):
				continue

			var ladder := area as LadderArea
			var distance := absf(player.global_position.x - ladder.get_center_x())
			if distance < best_distance:
				best_distance = distance
				best_ladder = ladder

	if best_ladder != null:
		return best_ladder

	# Fallback: use ladder geometry directly. This avoids depending on the
	# Area2D overlap cache during the first physics frames after scene creation.
	for node in get_tree().get_nodes_in_group(&"ladder_area"):
		if not (node is LadderArea):
			continue
		var ladder := node as LadderArea
		if not ladder.contains_player_position(player.global_position, 18.0):
			continue
		var distance := absf(player.global_position.x - ladder.get_center_x())
		if distance < best_distance:
			best_distance = distance
			best_ladder = ladder

	return best_ladder


func _get_vertical_axis() -> float:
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

	return strongest_axis if absf(strongest_axis) >= CLIMB_DEADZONE else 0.0


func _clear_queued_jump_input() -> void:
	player.keyboard_jump_queued = false
	player.keyboard_jump_direction_queued = 0.0
	player.gamepad_jump_queued = false
	player.jump_buffer_timer = 0.0
	player.buffered_jump_source = PlayerController.JumpInputSource.NONE
	player.buffered_jump_direction = 0.0


func _on_player_damaged(_packet: DamagePacket, _final_amount: float) -> void:
	if is_climbing:
		_leave_ladder(true)


func _on_player_died(_packet: DamagePacket) -> void:
	if is_climbing:
		_leave_ladder(false)


func _on_player_respawned() -> void:
	if is_climbing:
		_leave_ladder(false)
	exit_lock_timer = EXIT_REENTRY_LOCK
