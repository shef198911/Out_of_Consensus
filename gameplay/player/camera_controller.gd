class_name PlayerCameraController
extends Camera2D

@export var target_path: NodePath
@export var world_bounds: Rect2 = Rect2(0.0, 0.0, 1600.0, 720.0)
@export var base_vertical_offset: float = -22.0
@export var horizontal_look_ahead: float = 56.0
@export var look_ahead_speed: float = 420.0
@export var dead_zone: Vector2 = Vector2(32.0, 22.0)
@export var follow_smoothing_speed: float = 14.0

var target: PlayerController
var tracking_center: Vector2
var current_look_ahead: float = 0.0

func _ready() -> void:
    target = get_node_or_null(target_path) as PlayerController
    if target == null:
        push_error("PlayerCameraController target was not found")
        return

    position_smoothing_enabled = true
    position_smoothing_speed = follow_smoothing_speed
    make_current()
    reset_to_target()

func _physics_process(delta: float) -> void:
    if target == null:
        return

    _update_tracking_center(delta)
    _update_look_ahead(delta)

    var desired_position := tracking_center + Vector2(current_look_ahead, base_vertical_offset)
    global_position = _clamp_camera_center(desired_position)

func _update_tracking_center(delta: float) -> void:
    var offset := target.global_position - tracking_center

    if absf(offset.x) > dead_zone.x:
        tracking_center.x = target.global_position.x - signf(offset.x) * dead_zone.x

    if absf(offset.y) > dead_zone.y:
        tracking_center.y = target.global_position.y - signf(offset.y) * dead_zone.y

    if target.velocity.y > 80.0:
        tracking_center.y = move_toward(
            tracking_center.y,
            target.global_position.y,
            look_ahead_speed * delta
        )

func _update_look_ahead(delta: float) -> void:
    var speed_ratio := clampf(absf(target.velocity.x) / target.config.max_run_speed, 0.0, 1.0)
    var movement_direction := target.get_camera_look_direction()
    var desired_look_ahead := movement_direction * horizontal_look_ahead * speed_ratio
    current_look_ahead = move_toward(
        current_look_ahead,
        desired_look_ahead,
        look_ahead_speed * delta
    )

func _clamp_camera_center(value: Vector2) -> Vector2:
    var viewport_size := get_viewport_rect().size
    var half_viewport := viewport_size * 0.5
    var world_center := world_bounds.position + world_bounds.size * 0.5

    var clamped_x := world_center.x
    if viewport_size.x < world_bounds.size.x:
        clamped_x = clampf(
            value.x,
            world_bounds.position.x + half_viewport.x,
            world_bounds.end.x - half_viewport.x
        )

    var clamped_y := world_center.y
    if viewport_size.y < world_bounds.size.y:
        clamped_y = clampf(
            value.y,
            world_bounds.position.y + half_viewport.y,
            world_bounds.end.y - half_viewport.y
        )

    return Vector2(clamped_x, clamped_y)

func reset_to_target() -> void:
    if target == null:
        return
    tracking_center = target.global_position
    current_look_ahead = 0.0
    global_position = _clamp_camera_center(
        tracking_center + Vector2(0.0, base_vertical_offset)
    )
    reset_smoothing()
