extends Node2D

const WORLD_SIZE := Vector2(1600.0, 720.0)
const PLATFORM_COLOR := Color(0.29, 0.23, 0.53, 1.0)
const PLATFORM_EDGE_COLOR := Color(0.54, 0.43, 1.0, 1.0)

@onready var world_geometry: Node2D = %WorldGeometry
@onready var spawn_point: Marker2D = %SpawnPoint
@onready var player: PlayerController = %Player
@onready var player_camera: PlayerCameraController = %PlayerCamera
@onready var back_button: Button = %BackButton
@onready var debug_label: Label = %MovementDebugLabel
@onready var device_label: Label = %DeviceLabel

func _ready() -> void:
    _build_test_geometry()
    back_button.pressed.connect(SceneRouter.show_main_menu)
    InputDeviceManager.active_device_changed.connect(_on_active_device_changed)
    _on_active_device_changed(InputDeviceManager.active_device)
    _reset_player()

func _process(_delta: float) -> void:
    var debug := player.get_debug_snapshot()
    debug_label.text = (
        "STATE  %s\n"
        + "VX     %7.1f\n"
        + "VY     %7.1f\n"
        + "FLOOR  %s\n"
        + "COYOTE %.3f\n"
        + "BUFFER %.3f"
    ) % [
        debug["state"],
        debug["velocity_x"],
        debug["velocity_y"],
        "YES" if debug["grounded"] else "NO",
        debug["coyote"],
        debug["buffer"],
    ]

    if player.global_position.y > WORLD_SIZE.y + 100.0:
        _reset_player()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey:
        var key_event := event as InputEventKey
        if key_event.pressed and not key_event.echo and key_event.keycode == KEY_R:
            _reset_player()
            get_viewport().set_input_as_handled()
            return

    if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel"):
        SceneRouter.show_main_menu()

func _reset_player() -> void:
    player.reset_to(spawn_point.global_position)
    player_camera.reset_to_target()

func _on_active_device_changed(device_name: StringName) -> void:
    if device_name == &"gamepad":
        device_label.text = "GAMEPAD: LEFT STICK / D-PAD + A"
    else:
        device_label.text = "KEYBOARD: A / D + SPACE"

func _build_test_geometry() -> void:
    if world_geometry.get_child_count() > 0:
        return

    _add_solid("Floor", Vector2(800.0, 670.0), Vector2(1600.0, 100.0))
    _add_solid("LeftWall", Vector2(-16.0, 360.0), Vector2(32.0, 720.0))
    _add_solid("RightWall", Vector2(1616.0, 360.0), Vector2(32.0, 720.0))

    _add_solid("StartStep", Vector2(315.0, 570.0), Vector2(170.0, 24.0))
    _add_solid("GapLeft", Vector2(525.0, 530.0), Vector2(150.0, 24.0))
    _add_solid("GapRight", Vector2(785.0, 530.0), Vector2(160.0, 24.0))
    _add_solid("HighPlatformA", Vector2(1030.0, 465.0), Vector2(190.0, 24.0))
    _add_solid("HighPlatformB", Vector2(1280.0, 390.0), Vector2(170.0, 24.0))
    _add_solid("FinishPlatform", Vector2(1500.0, 520.0), Vector2(170.0, 24.0))

    for x in range(0, 1601, 160):
        _add_grid_line(Vector2(float(x), 0.0), Vector2(float(x), WORLD_SIZE.y))
    for y in range(0, 721, 120):
        _add_grid_line(Vector2(0.0, float(y)), Vector2(WORLD_SIZE.x, float(y)))

func _add_solid(node_name: String, center: Vector2, size: Vector2) -> void:
    var body := StaticBody2D.new()
    body.name = node_name
    body.position = center
    body.collision_layer = 1
    body.collision_mask = 0
    world_geometry.add_child(body)

    var shape := RectangleShape2D.new()
    shape.size = size
    var collision := CollisionShape2D.new()
    collision.shape = shape
    body.add_child(collision)

    var half_size := size * 0.5
    var visual := Polygon2D.new()
    visual.polygon = PackedVector2Array([
        Vector2(-half_size.x, -half_size.y),
        Vector2(half_size.x, -half_size.y),
        Vector2(half_size.x, half_size.y),
        Vector2(-half_size.x, half_size.y),
    ])
    visual.color = PLATFORM_COLOR
    body.add_child(visual)

    var edge := Line2D.new()
    edge.points = PackedVector2Array([
        Vector2(-half_size.x, -half_size.y),
        Vector2(half_size.x, -half_size.y),
    ])
    edge.width = 2.0
    edge.default_color = PLATFORM_EDGE_COLOR
    body.add_child(edge)

func _add_grid_line(from: Vector2, to: Vector2) -> void:
    var line := Line2D.new()
    line.points = PackedVector2Array([from, to])
    line.width = 1.0
    line.default_color = Color(0.10, 0.13, 0.21, 0.55)
    line.z_index = -1
    world_geometry.add_child(line)
