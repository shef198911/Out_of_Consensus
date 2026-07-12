class_name PlayerConfig
extends Resource

@export_category("Horizontal movement")
@export var max_run_speed: float = 210.0
@export var ground_acceleration: float = 1800.0
@export var ground_braking: float = 2400.0
@export var turn_acceleration: float = 2600.0
@export var air_acceleration: float = 950.0
@export var air_braking: float = 120.0
@export var analog_deadzone: float = 0.20
@export var run_animation_threshold: float = 35.0
@export var keyboard_direction_grace_time: float = 0.14
@export var keyboard_jump_min_horizontal_speed: float = 150.0

@export_category("Crouch")
@export var crouch_move_speed: float = 90.0
@export var crouch_animation_threshold: float = 18.0
@export var crouch_collision_offset_y: float = 9.0
@export var crouch_visual_offset_y: float = 8.5
@export var crouch_visual_scale_y: float = 0.62
@export var crouch_weapon_offset_y: float = 10.0

@export_category("Jump and fall")
@export var jump_velocity: float = -520.0
@export var gravity_up: float = 1650.0
@export var gravity_down: float = 2050.0
@export var max_fall_speed: float = 680.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var short_jump_velocity: float = -310.0
@export var double_jump_target_height: float = 100.0
@export var double_jump_max_speed: float = 620.0
@export var jump_input_lock_time: float = 0.08
@export var land_state_time: float = 0.08
