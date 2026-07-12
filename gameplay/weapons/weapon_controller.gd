class_name WeaponController
extends Node2D

signal ammo_changed(current: int, maximum: int)
signal reload_state_changed(is_reloading: bool)
signal shot_fired

@export var definition: WeaponDefinition = preload("res://data/weapons/relay_9.tres")
@export var projectile_scene: PackedScene = preload(
    "res://gameplay/weapons/relay_projectile.tscn"
)

var magazine_ammo: int = 0
var fire_cooldown: float = 0.0
var reload_timer: float = 0.0
var muzzle_flash_timer: float = 0.0
var is_reloading: bool = false
var aim_direction: Vector2 = Vector2.RIGHT
var last_gamepad_aim: Vector2 = Vector2.RIGHT
var gamepad_rest_direction: Vector2 = Vector2.RIGHT
var gamepad_aim_mode: StringName = &"rest"
var crosshair_distance: float = 160.0
var aim_input_strength: float = 0.0
var mouse_aim_distance: float = 0.0
var aim_source: StringName = &"mouse"
var last_status: String = "READY"
var combat_enabled: bool = true
var suppress_reload_input_once: bool = false

@onready var player: PlayerController = get_parent() as PlayerController
@onready var aim_pivot: Node2D = %AimPivot
@onready var muzzle: Marker2D = %Muzzle
@onready var crosshair: Node2D = %Crosshair
@onready var muzzle_flash: Polygon2D = %MuzzleFlash

func _ready() -> void:
    magazine_ammo = definition.magazine_size
    crosshair_distance = definition.gamepad_crosshair_distance
    muzzle_flash.visible = false
    ammo_changed.emit(magazine_ammo, definition.magazine_size)

func _process(delta: float) -> void:
    _update_aim(delta)

func _physics_process(delta: float) -> void:
    fire_cooldown = maxf(fire_cooldown - delta, 0.0)
    muzzle_flash_timer = maxf(muzzle_flash_timer - delta, 0.0)
    muzzle_flash.visible = combat_enabled and muzzle_flash_timer > 0.0

    if not combat_enabled:
        return

    _update_reload(delta)
    _read_weapon_input()
    suppress_reload_input_once = false

func _update_aim(delta: float) -> void:
    if InputDeviceManager.active_device == &"gamepad":
        _update_gamepad_aim(delta)
    else:
        _update_mouse_aim()

    aim_pivot.rotation = aim_direction.angle()
    crosshair.position = aim_direction * crosshair_distance

func _update_mouse_aim() -> void:
    aim_source = &"mouse"

    var mouse_viewport_position := get_viewport().get_mouse_position()
    var weapon_viewport_position := get_global_transform_with_canvas().origin
    var mouse_offset := mouse_viewport_position - weapon_viewport_position
    mouse_aim_distance = mouse_offset.length()

    if mouse_aim_distance >= definition.minimum_aim_distance:
        aim_direction = mouse_offset.normalized()
        aim_input_strength = 1.0
    else:
        aim_input_strength = 0.0

    crosshair_distance = clampf(
        maxf(mouse_aim_distance, definition.mouse_crosshair_min_distance),
        definition.mouse_crosshair_min_distance,
        definition.projectile_range
    )

func _update_gamepad_aim(_delta: float) -> void:
    aim_source = &"gamepad"
    mouse_aim_distance = 0.0

    var raw_stick := Vector2(
        Input.get_action_raw_strength("aim_right", true)
            - Input.get_action_raw_strength("aim_left", true),
        Input.get_action_raw_strength("aim_down", true)
            - Input.get_action_raw_strength("aim_up", true)
    )
    var raw_length := minf(raw_stick.length(), 1.0)

    if raw_length > definition.gamepad_aim_deadzone:
        var remapped_strength := (
            (raw_length - definition.gamepad_aim_deadzone)
            / maxf(1.0 - definition.gamepad_aim_deadzone, 0.001)
        )
        aim_input_strength = pow(
            clampf(remapped_strength, 0.0, 1.0),
            definition.gamepad_response_curve
        )

        var horizontal_amount := absf(raw_stick.x)
        var vertical_amount := absf(raw_stick.y)
        var sensitivity := SettingsManager.get_controller_aim_sensitivity()

        # Assisted eight-direction aiming. A broad diagonal sector makes
        # up-left, up-right, down-left and down-right easy to select, while a
        # mostly horizontal input still flips sides instantly. Sensitivity
        # changes how much vertical tilt is needed to leave the horizontal lane.
        var sensitivity_alpha := clampf((sensitivity - 0.2) / 1.3, 0.0, 1.0)
        var diagonal_entry_ratio := lerpf(0.62, 0.28, sensitivity_alpha)
        var vertical_entry_ratio := 0.32

        if horizontal_amount > 0.0 and vertical_amount <= horizontal_amount * diagonal_entry_ratio:
            var horizontal_sign := signf(raw_stick.x)
            gamepad_rest_direction = Vector2(horizontal_sign, 0.0)
            aim_direction = gamepad_rest_direction
            gamepad_aim_mode = &"horizontal_snap"
        elif vertical_amount > 0.0 and horizontal_amount <= vertical_amount * vertical_entry_ratio:
            aim_direction = Vector2(0.0, signf(raw_stick.y))
            gamepad_aim_mode = &"vertical_snap"
        else:
            var horizontal_sign := signf(raw_stick.x)
            if horizontal_sign == 0.0:
                horizontal_sign = signf(gamepad_rest_direction.x)
            gamepad_rest_direction = Vector2(horizontal_sign, 0.0)
            aim_direction = Vector2(horizontal_sign, signf(raw_stick.y)).normalized()
            gamepad_aim_mode = &"diagonal_snap"

        last_gamepad_aim = aim_direction
    else:
        aim_input_strength = 0.0
        aim_direction = gamepad_rest_direction
        last_gamepad_aim = aim_direction
        gamepad_aim_mode = &"rest"

    crosshair_distance = definition.gamepad_crosshair_distance

func align_rest_aim_to_direction(horizontal_direction: float) -> void:
    if InputDeviceManager.active_device != &"gamepad":
        return
    if aim_input_strength > 0.0:
        return
    if is_zero_approx(horizontal_direction):
        return

    var horizontal_sign := signf(horizontal_direction)
    gamepad_rest_direction = Vector2(horizontal_sign, 0.0)
    aim_direction = gamepad_rest_direction
    last_gamepad_aim = aim_direction
    gamepad_aim_mode = &"movement_rest"

func _update_reload(delta: float) -> void:
    if not is_reloading:
        return

    reload_timer = maxf(reload_timer - delta, 0.0)
    if reload_timer > 0.0:
        return

    is_reloading = false
    magazine_ammo = definition.magazine_size
    last_status = "READY"
    ammo_changed.emit(magazine_ammo, definition.magazine_size)
    reload_state_changed.emit(false)

func _read_weapon_input() -> void:
    if Input.is_action_just_pressed("reload"):
        if suppress_reload_input_once:
            last_status = "CHECKPOINT"
        else:
            start_reload()

    if Input.is_action_just_pressed("fire"):
        try_fire()

func try_fire() -> void:
    if not combat_enabled:
        last_status = "DISABLED"
        return
    if is_reloading:
        last_status = "RELOADING"
        return
    if fire_cooldown > 0.0:
        return
    if magazine_ammo <= 0:
        last_status = "EMPTY"
        start_reload()
        return

    var shot_direction := aim_direction
    var spread_degrees := definition.ground_spread_degrees
    if player != null and not player.is_on_floor():
        spread_degrees = definition.air_spread_degrees
    if spread_degrees > 0.0:
        shot_direction = shot_direction.rotated(
            deg_to_rad(randf_range(-spread_degrees, spread_degrees))
        )

    var projectile := projectile_scene.instantiate() as RelayProjectile
    var projectile_parent := get_tree().get_first_node_in_group(
        "player_projectile_container"
    )
    if projectile_parent == null:
        projectile_parent = player.get_parent() if player != null else get_tree().current_scene
    projectile_parent.add_child(projectile)
    projectile.global_position = muzzle.global_position
    projectile.setup(shot_direction, definition, player)

    magazine_ammo -= 1
    fire_cooldown = 1.0 / definition.fire_rate
    muzzle_flash_timer = 0.05
    last_status = "SHOT"
    ammo_changed.emit(magazine_ammo, definition.magazine_size)
    shot_fired.emit()

func start_reload() -> void:
    if not combat_enabled:
        last_status = "DISABLED"
        return
    if is_reloading:
        return
    if magazine_ammo >= definition.magazine_size:
        last_status = "FULL"
        return

    is_reloading = true
    reload_timer = definition.reload_time
    last_status = "RELOADING"
    reload_state_changed.emit(true)

func cancel_reload() -> void:
    if not is_reloading:
        return
    is_reloading = false
    reload_timer = 0.0
    last_status = "READY"
    reload_state_changed.emit(false)

func set_combat_enabled(enabled: bool) -> void:
    combat_enabled = enabled
    if combat_enabled:
        last_status = "READY"
        return

    cancel_reload()
    fire_cooldown = 0.0
    muzzle_flash_timer = 0.0
    muzzle_flash.visible = false
    last_status = "DISABLED"


func suppress_next_reload_input() -> void:
    suppress_reload_input_once = true


func set_magazine_ammo(value: int) -> void:
    cancel_reload()
    magazine_ammo = clampi(value, 0, definition.magazine_size)
    fire_cooldown = 0.0
    last_status = "READY" if magazine_ammo > 0 else "EMPTY"
    ammo_changed.emit(magazine_ammo, definition.magazine_size)


func reset_weapon_state() -> void:
    magazine_ammo = definition.magazine_size
    fire_cooldown = 0.0
    reload_timer = 0.0
    muzzle_flash_timer = 0.0
    is_reloading = false
    aim_direction = Vector2.RIGHT
    last_gamepad_aim = Vector2.RIGHT
    gamepad_rest_direction = Vector2.RIGHT
    gamepad_aim_mode = &"rest"
    crosshair_distance = definition.gamepad_crosshair_distance
    aim_input_strength = 0.0
    mouse_aim_distance = 0.0
    aim_source = &"mouse"
    combat_enabled = true
    suppress_reload_input_once = false
    last_status = "READY"
    muzzle_flash.visible = false
    ammo_changed.emit(magazine_ammo, definition.magazine_size)
    reload_state_changed.emit(false)

func get_debug_snapshot() -> Dictionary:
    var reload_progress := 0.0
    if is_reloading and definition.reload_time > 0.0:
        reload_progress = 1.0 - (reload_timer / definition.reload_time)

    return {
        "weapon": definition.display_name,
        "ammo": magazine_ammo,
        "magazine": definition.magazine_size,
        "reloading": is_reloading,
        "reload_progress": clampf(reload_progress, 0.0, 1.0),
        "cooldown": fire_cooldown,
        "aim_x": aim_direction.x,
        "aim_y": aim_direction.y,
        "aim_source": String(aim_source),
        "aim_strength": aim_input_strength,
        "aim_sensitivity": SettingsManager.get_controller_aim_sensitivity(),
        "aim_mode": String(gamepad_aim_mode),
        "mouse_distance": mouse_aim_distance,
        "status": last_status,
        "combat_enabled": combat_enabled,
    }
