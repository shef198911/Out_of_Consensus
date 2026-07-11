class_name PlayerController
extends CharacterBody2D

signal movement_state_changed(previous_state: int, new_state: int)

enum MovementState {
    IDLE,
    RUN,
    JUMP_RISE,
    FALL,
    LAND,
}

const STATE_LABELS: PackedStringArray = [
    "IDLE",
    "RUN",
    "JUMP_RISE",
    "FALL",
    "LAND",
]

@export var config: PlayerConfig = preload("res://gameplay/player/player_config.tres")

var movement_state: MovementState = MovementState.IDLE
var facing_direction: float = 1.0
var movement_input: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var jump_input_lock_timer: float = 0.0
var land_timer: float = 0.0
var last_floor_position: Vector2

@onready var visual_root: Node2D = %VisualRoot

func _ready() -> void:
    last_floor_position = global_position

func _physics_process(delta: float) -> void:
    var started_on_floor := is_on_floor()

    _update_timers(delta, started_on_floor)
    _read_input()
    _apply_horizontal_movement(delta, started_on_floor)
    _apply_gravity(delta, started_on_floor)
    _try_buffered_jump()
    _apply_variable_jump()

    move_and_slide()

    var ended_on_floor := is_on_floor()
    if ended_on_floor:
        last_floor_position = global_position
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

func _read_input() -> void:
    movement_input = Input.get_axis("move_left", "move_right")
    if absf(movement_input) < config.analog_deadzone:
        movement_input = 0.0

    if Input.is_action_just_pressed("jump"):
        jump_buffer_timer = config.jump_buffer_time

func _apply_horizontal_movement(delta: float, on_floor: bool) -> void:
    var target_speed := movement_input * config.max_run_speed

    if on_floor:
        if is_zero_approx(movement_input):
            velocity.x = move_toward(velocity.x, 0.0, config.ground_braking * delta)
        else:
            var changing_direction := (
                not is_zero_approx(velocity.x)
                and signf(velocity.x) != signf(movement_input)
            )
            var acceleration := (
                config.turn_acceleration
                if changing_direction
                else config.ground_acceleration
            )
            velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
    else:
        velocity.x = move_toward(velocity.x, target_speed, config.air_acceleration * delta)

    velocity.x = clampf(velocity.x, -config.max_run_speed, config.max_run_speed)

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
    if not is_on_floor() and coyote_timer <= 0.0:
        return

    velocity.y = config.jump_velocity
    jump_buffer_timer = 0.0
    coyote_timer = 0.0
    jump_input_lock_timer = config.jump_input_lock_time
    land_timer = 0.0

func _apply_variable_jump() -> void:
    if jump_input_lock_timer > 0.0:
        return
    if Input.is_action_pressed("jump"):
        return
    if velocity.y < config.short_jump_velocity:
        velocity.y = config.short_jump_velocity

func _update_facing() -> void:
    if not is_zero_approx(movement_input):
        facing_direction = signf(movement_input)
    visual_root.scale.x = facing_direction

func _update_movement_state(on_floor: bool) -> void:
    var next_state := movement_state

    if on_floor:
        if land_timer > 0.0:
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

func get_debug_snapshot() -> Dictionary:
    return {
        "velocity_x": velocity.x,
        "velocity_y": velocity.y,
        "grounded": is_on_floor(),
        "coyote": coyote_timer,
        "buffer": jump_buffer_timer,
        "state": get_state_label(),
        "facing": facing_direction,
    }

func reset_to(world_position: Vector2) -> void:
    global_position = world_position
    velocity = Vector2.ZERO
    movement_input = 0.0
    coyote_timer = 0.0
    jump_buffer_timer = 0.0
    jump_input_lock_timer = 0.0
    land_timer = 0.0
    movement_state = MovementState.IDLE
    facing_direction = 1.0
    visual_root.scale.x = 1.0
    last_floor_position = world_position
