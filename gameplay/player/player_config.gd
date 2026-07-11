class_name PlayerConfig
extends Resource

@export_category("Horizontal movement")
@export var max_run_speed: float = 210.0
@export var ground_acceleration: float = 1800.0
@export var ground_braking: float = 2400.0
@export var turn_acceleration: float = 2600.0
@export var air_acceleration: float = 950.0
@export var analog_deadzone: float = 0.20
@export var run_animation_threshold: float = 35.0

@export_category("Jump and fall")
@export var jump_velocity: float = -520.0
@export var gravity_up: float = 1650.0
@export var gravity_down: float = 2050.0
@export var max_fall_speed: float = 680.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var short_jump_velocity: float = -230.0
@export var jump_input_lock_time: float = 0.08
@export var land_state_time: float = 0.08
