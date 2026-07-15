class_name PlayerController
extends CharacterBody2D

signal movement_state_changed(previous_state: int, new_state: int)
signal crouch_state_changed(is_crouching: bool)
signal player_damaged(packet: DamagePacket, final_amount: float)
signal player_died(packet: DamagePacket)
signal player_respawned

enum MovementState {
	IDLE,
	RUN,
	CROUCH_IDLE,
	CROUCH_MOVE,
	JUMP_RISE,
	FALL,
	LAND,
	HURT,
	DEAD,
}

enum JumpInputSource {
	NONE,
	KEYBOARD,
	GAMEPAD,
}

const STATE_LABELS: PackedStringArray = [
	"IDLE",
	"RUN",
	"CROUCH_IDLE",
	"CROUCH_MOVE",
	"JUMP_RISE",
	"FALL",
	"LAND",
	"HURT",
	"DEAD",
]

@export var config: PlayerConfig = preload("res://gameplay/player/player_config.tres")
@export var crouch_shape: Shape2D

var movement_state: MovementState = MovementState.IDLE
var facing_direction: float = 1.0
var camera_look_direction: float = 1.0
var movement_input: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var jump_input_lock_timer: float = 0.0
var land_timer: float = 0.0
var last_floor_position: Vector2
var is_crouching: bool = false
var standing_shape: Shape2D
var standing_collision_position: Vector2
var standing_visual_position: Vector2
var standing_visual_scale: Vector2
var standing_weapon_position: Vector2
var standing_hurtbox_shape: Shape2D
var standing_hurtbox_position: Vector2
var hitstun_timer: float = 0.0
var damage_flash_timer: float = 0.0
var is_dead: bool = false

# Keyboard state is latched from key events instead of relying only on action polling.
# This prevents a held A/D direction from disappearing for one or more physics ticks
# when Space is pressed on keyboards with limited rollover.
var keyboard_left_held: bool = false
var keyboard_right_held: bool = false
var keyboard_crouch_held: bool = false
var keyboard_space_held: bool = false
var keyboard_w_held: bool = false
var keyboard_up_held: bool = false
var keyboard_jump_held: bool = false
var keyboard_jump_queued: bool = false
var keyboard_jump_direction_queued: float = 0.0
var gamepad_jump_held: bool = false
var gamepad_jump_queued: bool = false
var buffered_jump_source: JumpInputSource = JumpInputSource.NONE
var buffered_jump_direction: float = 0.0
var active_jump_source: JumpInputSource = JumpInputSource.NONE
var pending_double_jump_source: JumpInputSource = JumpInputSource.NONE
var double_jump_available: bool = false
var short_jump_cut_pending: bool = false
var last_keyboard_direction: float = 0.0
var keyboard_direction_grace_timer: float = 0.0

@onready var visual_root: Node2D = %VisualRoot
@onready var weapon_controller: WeaponController = %WeaponController
@onready var collision_shape: CollisionShape2D = %Collision
@onready var stand_clearance: ShapeCast2D = %StandClearance
@onready var cover_detector: Area2D = %CoverDetector
@onready var health_component: HealthComponent = %HealthComponent
@onready var hurtbox: HurtboxComponent = %Hurtbox
@onready var hurtbox_collision: CollisionShape2D = %HurtboxCollision


func _ready() -> void:
	last_floor_position = global_position
	standing_shape = collision_shape.shape
	standing_collision_position = collision_shape.position
	standing_visual_position = visual_root.position
	standing_visual_scale = visual_root.scale
	standing_weapon_position = weapon_controller.position
	standing_hurtbox_shape = hurtbox_collision.shape
	standing_hurtbox_position = hurtbox_collision.position
	health_component.damage_received.connect(_on_health_damage_received)
	health_component.died.connect(_on_health_died)


func _process(delta: float) -> void:
	damage_flash_timer = maxf(damage_flash_timer - delta, 0.0)

	if is_dead:
		visual_root.modulate = Color(0.36, 0.38, 0.48, 0.75)
	elif damage_flash_timer > 0.0:
		visual_root.modulate = Color(1.55, 1.55, 1.55, 1.0)
	elif health_component.is_invulnerable():
		var blink_phase := int(health_component.invulnerability_timer * 14.0) % 2
		visual_root.modulate = Color(1.0, 1.0, 1.0, 0.52 if blink_phase == 0 else 1.0)
	else:
		visual_root.modulate = Color.WHITE


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.echo:
			return

		var physical_code := key_event.physical_keycode
		if physical_code == 0:
			physical_code = key_event.keycode

		match physical_code:
			KEY_A, KEY_LEFT:
				keyboard_left_held = key_event.pressed
			KEY_D, KEY_RIGHT:
				keyboard_right_held = key_event.pressed
			KEY_S, KEY_DOWN:
				keyboard_crouch_held = key_event.pressed
			KEY_SPACE:
				_set_keyboard_jump_key(&"space", key_event.pressed)
				get_viewport().set_input_as_handled()
			KEY_W:
				_set_keyboard_jump_key(&"w", key_event.pressed)
				get_viewport().set_input_as_handled()
			KEY_UP:
				_set_keyboard_jump_key(&"up", key_event.pressed)
				get_viewport().set_input_as_handled()
		return

	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		if button_event.button_index != JOY_BUTTON_A:
			return
		if button_event.pressed and not gamepad_jump_held:
			gamepad_jump_queued = true
		gamepad_jump_held = button_event.pressed
		get_viewport().set_input_as_handled()


func _set_keyboard_jump_key(key_name: StringName, pressed: bool) -> void:
	var was_held := keyboard_jump_held

	match key_name:
		&"space":
			keyboard_space_held = pressed
		&"w":
			keyboard_w_held = pressed
		&"up":
			keyboard_up_held = pressed

	keyboard_jump_held = keyboard_space_held or keyboard_w_held or keyboard_up_held
	if keyboard_jump_held and not was_held:
		keyboard_jump_queued = true
		keyboard_jump_direction_queued = float(
			int(keyboard_right_held) - int(keyboard_left_held)
		)
		if is_zero_approx(keyboard_jump_direction_queued):
			keyboard_jump_direction_queued = last_keyboard_direction


func _physics_process(delta: float) -> void:
	var started_on_floor := is_on_floor()
	hitstun_timer = maxf(hitstun_timer - delta, 0.0)

	if is_dead:
		velocity = Vector2.ZERO
		_update_movement_state(started_on_floor)
		return

	_update_timers(delta, started_on_floor)

	if hitstun_timer > 0.0:
		_apply_gravity(delta, started_on_floor)
		move_and_slide()
		_update_movement_state(is_on_floor())
		return

	_read_movement_input()
	_read_jump_input()
	_update_crouch_state(started_on_floor)
	_apply_horizontal_movement(delta, started_on_floor)
	_apply_gravity(delta, started_on_floor)
	_try_pending_double_jump()
	_try_buffered_jump()
	_apply_short_jump_cut()

	move_and_slide()

	var ended_on_floor := is_on_floor()
	if ended_on_floor:
		last_floor_position = global_position
		active_jump_source = JumpInputSource.NONE
		pending_double_jump_source = JumpInputSource.NONE
		double_jump_available = false
		short_jump_cut_pending = false
		if not started_on_floor:
			land_timer = config.land_state_time

	_update_facing()
	_update_movement_state(ended_on_floor)


func _update_timers(delta: float, on_floor: bool) -> void:
	if on_floor:
		coyote_timer = config.coyote_time
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	jump_input_lock_timer = maxf(jump_input_lock_timer - delta, 0.0)
	land_timer = maxf(land_timer - delta, 0.0)
	keyboard_direction_grace_timer = maxf(keyboard_direction_grace_timer - delta, 0.0)


func _read_movement_input() -> void:
	var keyboard_axis := float(int(keyboard_right_held) - int(keyboard_left_held))

	if not is_zero_approx(keyboard_axis):
		movement_input = keyboard_axis
		last_keyboard_direction = keyboard_axis
		keyboard_direction_grace_timer = config.keyboard_direction_grace_time
		return

	var action_axis := Input.get_axis("move_left", "move_right")
	if absf(action_axis) >= config.analog_deadzone:
		movement_input = action_axis
		return

	# Keep the last digital direction for a very short interval while a jump is
	# starting. This masks one-frame keyboard rollover dropouts without changing
	# normal release responsiveness.
	if keyboard_direction_grace_timer > 0.0 and (keyboard_jump_held or jump_input_lock_timer > 0.0):
		movement_input = last_keyboard_direction
	else:
		movement_input = 0.0


func _read_jump_input() -> void:
	var requested_source := JumpInputSource.NONE

	if keyboard_jump_queued:
		requested_source = JumpInputSource.KEYBOARD
		buffered_jump_direction = keyboard_jump_direction_queued
	elif gamepad_jump_queued:
		requested_source = JumpInputSource.GAMEPAD

	keyboard_jump_queued = false
	keyboard_jump_direction_queued = 0.0
	gamepad_jump_queued = false

	if requested_source == JumpInputSource.NONE:
		return

	if _is_crouch_requested():
		jump_buffer_timer = 0.0
		buffered_jump_source = JumpInputSource.NONE
		buffered_jump_direction = 0.0
		return

	if is_crouching:
		if not _can_stand():
			jump_buffer_timer = 0.0
			buffered_jump_source = JumpInputSource.NONE
			buffered_jump_direction = 0.0
			return
		_set_crouching(false, true)

	var airborne_jump_sequence := not is_on_floor() or velocity.y < 0.0
	if airborne_jump_sequence and double_jump_available:
		pending_double_jump_source = requested_source
		return
	if airborne_jump_sequence and active_jump_source != JumpInputSource.NONE:
		# The airborne jump has already consumed its one double jump. A third
		# press is ignored instead of becoming an automatic landing jump.
		jump_buffer_timer = 0.0
		buffered_jump_source = JumpInputSource.NONE
		buffered_jump_direction = 0.0
		return

	jump_buffer_timer = config.jump_buffer_time
	buffered_jump_source = requested_source


func _update_crouch_state(on_floor: bool) -> void:
	var wants_crouch := _is_crouch_requested()

	if wants_crouch and on_floor:
		_set_crouching(true)
		jump_buffer_timer = 0.0
		return

	if not is_crouching:
		return

	if wants_crouch:
		return

	if _can_stand():
		_set_crouching(false)


func _set_crouching(enabled: bool, force_stand: bool = false) -> void:
	if enabled == is_crouching:
		return

	if not enabled and not force_stand and not _can_stand():
		return

	is_crouching = enabled

	if is_crouching:
		collision_shape.shape = crouch_shape
		collision_shape.position = (
			standing_collision_position + Vector2(0.0, config.crouch_collision_offset_y)
		)
		if visual_root.get_node_or_null("RinCharacterVisual") == null:
			hurtbox_collision.shape = crouch_shape
			hurtbox_collision.position = (
				standing_hurtbox_position + Vector2(0.0, config.crouch_collision_offset_y)
			)
		else:
			# Rin's authored crouch sprite still occupies the upper torso/head area;
			# keep the damage hurtbox aligned to the visible body while only the
			# movement collision crouches.
			hurtbox_collision.shape = standing_hurtbox_shape
			hurtbox_collision.position = standing_hurtbox_position
		if visual_root.get_node_or_null("RinCharacterVisual") == null:
			visual_root.position = (
				standing_visual_position + Vector2(0.0, config.crouch_visual_offset_y)
			)
			visual_root.scale = Vector2(
				facing_direction * absf(standing_visual_scale.x), config.crouch_visual_scale_y
			)
		else:
			visual_root.position = standing_visual_position
			visual_root.scale = Vector2(
				facing_direction * absf(standing_visual_scale.x), standing_visual_scale.y
			)
		weapon_controller.position = (
			standing_weapon_position + Vector2(0.0, config.crouch_weapon_offset_y)
		)
	else:
		collision_shape.shape = standing_shape
		collision_shape.position = standing_collision_position
		hurtbox_collision.shape = standing_hurtbox_shape
		hurtbox_collision.position = standing_hurtbox_position
		visual_root.position = standing_visual_position
		visual_root.scale = Vector2(
			facing_direction * absf(standing_visual_scale.x), standing_visual_scale.y
		)
		weapon_controller.position = standing_weapon_position

	crouch_state_changed.emit(is_crouching)


func _can_stand() -> bool:
	if stand_clearance == null:
		return true
	stand_clearance.force_shapecast_update()
	return not stand_clearance.is_colliding()


func _apply_horizontal_movement(delta: float, on_floor: bool) -> void:
	var maximum_speed := config.crouch_move_speed if is_crouching else config.max_run_speed
	if weapon_controller != null:
		maximum_speed *= weapon_controller.get_movement_speed_multiplier()
	var target_speed := movement_input * maximum_speed

	if on_floor:
		if is_zero_approx(movement_input):
			velocity.x = move_toward(velocity.x, 0.0, config.ground_braking * delta)
		else:
			var changing_direction := (
				not is_zero_approx(velocity.x) and signf(velocity.x) != signf(movement_input)
			)
			var acceleration := (
				config.turn_acceleration if changing_direction else config.ground_acceleration
			)
			velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	else:
		if is_zero_approx(movement_input):
			# Preserve jump momentum when a keyboard briefly loses a held direction.
			# A small air drag still lets the player ease off without an abrupt stop.
			velocity.x = move_toward(velocity.x, 0.0, config.air_braking * delta)
		else:
			velocity.x = move_toward(velocity.x, target_speed, config.air_acceleration * delta)

	velocity.x = clampf(velocity.x, -maximum_speed, maximum_speed)


func _apply_gravity(delta: float, on_floor: bool) -> void:
	if on_floor and velocity.y >= 0.0:
		velocity.y = 0.0
		return

	var gravity := config.gravity_up if velocity.y < 0.0 else config.gravity_down
	velocity.y = minf(velocity.y + gravity * delta, config.max_fall_speed)


func _try_buffered_jump() -> void:
	if jump_buffer_timer <= 0.0:
		return
	if jump_input_lock_timer > 0.0:
		return
	if is_crouching:
		jump_buffer_timer = 0.0
		buffered_jump_source = JumpInputSource.NONE
		buffered_jump_direction = 0.0
		return
	if not is_on_floor() and coyote_timer <= 0.0:
		return

	velocity.y = config.jump_velocity
	double_jump_available = true
	short_jump_cut_pending = true
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jump_input_lock_timer = config.jump_input_lock_time
	land_timer = 0.0
	active_jump_source = buffered_jump_source
	if active_jump_source == JumpInputSource.KEYBOARD:
		var launch_direction := buffered_jump_direction
		if is_zero_approx(launch_direction):
			launch_direction = movement_input
		if (
			not is_zero_approx(launch_direction)
			and absf(velocity.x) < config.keyboard_jump_min_horizontal_speed
		):
			velocity.x = signf(launch_direction) * config.keyboard_jump_min_horizontal_speed
	buffered_jump_source = JumpInputSource.NONE
	buffered_jump_direction = 0.0


func _try_pending_double_jump() -> void:
	if pending_double_jump_source == JumpInputSource.NONE:
		return
	var source := pending_double_jump_source
	pending_double_jump_source = JumpInputSource.NONE
	if not double_jump_available:
		return
	_perform_double_jump(source)


func _perform_double_jump(source: JumpInputSource) -> void:
	# The second press starts the same fixed jump arc as the first press.
	# It adds traversal height from the current airborne position instead of
	# targeting one combined apex measured from the original takeoff point.
	velocity.y = config.jump_velocity
	double_jump_available = false
	short_jump_cut_pending = true
	jump_buffer_timer = 0.0
	buffered_jump_source = JumpInputSource.NONE
	buffered_jump_direction = 0.0
	jump_input_lock_timer = config.jump_input_lock_time
	land_timer = 0.0
	active_jump_source = source


func _apply_short_jump_cut() -> void:
	# Holding the jump button does not extend either jump. Both the first and
	# second press use the same fixed arc after the brief input-lock window.
	if not short_jump_cut_pending:
		return
	if jump_input_lock_timer > 0.0:
		return
	if velocity.y < config.short_jump_velocity:
		velocity.y = config.short_jump_velocity
	short_jump_cut_pending = false


func _is_crouch_requested() -> bool:
	return keyboard_crouch_held or Input.is_action_pressed("crouch")


func _update_facing() -> void:
	# Locomotion owns the body facing direction. Pressing the opposite movement
	# direction turns Rin immediately instead of making her backpedal while the
	# weapon or cursor is still aimed behind her. Aim only controls body facing
	# while Rin is standing still.
	var locomotion_direction := 0.0
	if not is_zero_approx(movement_input):
		locomotion_direction = signf(movement_input)
	elif absf(velocity.x) >= config.run_animation_threshold:
		locomotion_direction = signf(velocity.x)

	if not is_zero_approx(locomotion_direction):
		camera_look_direction = locomotion_direction
		facing_direction = locomotion_direction
		if weapon_controller != null:
			weapon_controller.align_rest_aim_to_direction(locomotion_direction)

	visual_root.scale.x = facing_direction * absf(visual_root.scale.x)


func _update_movement_state(on_floor: bool) -> void:
	var next_state := movement_state

	if is_dead:
		next_state = MovementState.DEAD
	elif hitstun_timer > 0.0:
		next_state = MovementState.HURT
	elif on_floor:
		if is_crouching:
			next_state = (
				MovementState.CROUCH_MOVE
				if absf(velocity.x) >= config.crouch_animation_threshold
				else MovementState.CROUCH_IDLE
			)
		elif land_timer > 0.0:
			next_state = MovementState.LAND
		elif absf(velocity.x) >= config.run_animation_threshold:
			next_state = MovementState.RUN
		else:
			next_state = MovementState.IDLE
	elif velocity.y < 0.0:
		next_state = MovementState.JUMP_RISE
	else:
		next_state = MovementState.FALL

	if next_state == movement_state:
		return
	var previous_state := movement_state
	movement_state = next_state
	movement_state_changed.emit(previous_state, movement_state)


func get_state_label() -> String:
	return STATE_LABELS[movement_state]


func get_camera_look_direction() -> float:
	return camera_look_direction


func is_in_low_cover() -> bool:
	if not is_crouching or cover_detector == null:
		return false
	return cover_detector.has_overlapping_bodies()


func get_debug_snapshot() -> Dictionary:
	return {
		"velocity_x": velocity.x,
		"velocity_y": velocity.y,
		"grounded": is_on_floor(),
		"coyote": coyote_timer,
		"buffer": jump_buffer_timer,
		"state": get_state_label(),
		"facing": facing_direction,
		"camera_direction": camera_look_direction,
		"crouching": is_crouching,
		"can_stand": not is_crouching or _can_stand(),
		"low_cover": is_in_low_cover(),
		"keyboard_left": keyboard_left_held,
		"keyboard_right": keyboard_right_held,
		"keyboard_jump": keyboard_jump_held,
		"keyboard_grace": keyboard_direction_grace_timer,
		"jump_source": JumpInputSource.keys()[active_jump_source],
		"double_jump_available": double_jump_available,
		"short_jump_cut_pending": short_jump_cut_pending,
		"health": health_component.current_health,
		"maximum_health": health_component.maximum_health,
		"invulnerable": health_component.is_invulnerable(),
		"invulnerability": health_component.invulnerability_timer,
		"hitstun": hitstun_timer,
		"dead": is_dead,
	}


func get_weapon_controller() -> WeaponController:
	return weapon_controller


func recover_to_last_floor() -> void:
	var recovery_position := last_floor_position
	global_position = recovery_position
	velocity = Vector2.ZERO
	movement_input = 0.0
	keyboard_jump_queued = false
	keyboard_jump_direction_queued = 0.0
	gamepad_jump_queued = false
	buffered_jump_source = JumpInputSource.NONE
	buffered_jump_direction = 0.0
	active_jump_source = JumpInputSource.NONE
	pending_double_jump_source = JumpInputSource.NONE
	double_jump_available = false
	short_jump_cut_pending = false
	coyote_timer = config.coyote_time
	jump_buffer_timer = 0.0
	jump_input_lock_timer = 0.0
	land_timer = 0.0
	if is_crouching:
		_set_crouching(false, true)


func reset_to(world_position: Vector2) -> void:
	is_dead = false
	hitstun_timer = 0.0
	damage_flash_timer = 0.0
	hurtbox.set_hurtbox_enabled(true)
	health_component.restore_full()
	global_position = world_position
	velocity = Vector2.ZERO
	movement_input = 0.0
	keyboard_jump_queued = false
	keyboard_jump_direction_queued = 0.0
	gamepad_jump_queued = false
	buffered_jump_source = JumpInputSource.NONE
	buffered_jump_direction = 0.0
	active_jump_source = JumpInputSource.NONE
	pending_double_jump_source = JumpInputSource.NONE
	double_jump_available = false
	short_jump_cut_pending = false
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	jump_input_lock_timer = 0.0
	land_timer = 0.0
	movement_state = MovementState.IDLE
	facing_direction = 1.0
	camera_look_direction = 1.0
	if is_crouching:
		_set_crouching(false, true)
	visual_root.scale.x = 1.0
	last_floor_position = world_position
	if weapon_controller != null:
		weapon_controller.set_combat_enabled(true)
		weapon_controller.reset_weapon_state()


func receive_damage(packet: DamagePacket) -> bool:
	return health_component.apply_damage(packet)


func heal(amount: float) -> float:
	return health_component.heal(amount)


func get_health_component() -> HealthComponent:
	return health_component


func respawn_at(world_position: Vector2) -> void:
	reset_to(world_position)
	player_respawned.emit()


func _on_health_damage_received(packet: DamagePacket, final_amount: float) -> void:
	damage_flash_timer = 0.12
	hitstun_timer = _get_hitstun_duration(packet, final_amount)
	if not packet.knockback.is_zero_approx():
		velocity = packet.knockback
	player_damaged.emit(packet, final_amount)


func _on_health_died(packet: DamagePacket) -> void:
	is_dead = true
	hitstun_timer = 0.0
	velocity = Vector2.ZERO
	movement_input = 0.0
	keyboard_jump_queued = false
	gamepad_jump_queued = false
	buffered_jump_source = JumpInputSource.NONE
	active_jump_source = JumpInputSource.NONE
	pending_double_jump_source = JumpInputSource.NONE
	double_jump_available = false
	short_jump_cut_pending = false
	hurtbox.set_hurtbox_enabled(false)
	if weapon_controller != null:
		weapon_controller.set_combat_enabled(false)
	_update_movement_state(is_on_floor())
	player_died.emit(packet)


func _get_hitstun_duration(packet: DamagePacket, final_amount: float) -> float:
	if packet.is_heavy or final_amount >= 28.0:
		return 0.28
	if final_amount >= 16.0:
		return 0.22
	return 0.16
