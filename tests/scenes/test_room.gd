extends Node2D

const WORLD_SIZE := Vector2(1600.0, 720.0)
const PLATFORM_COLOR := Color(0.29, 0.23, 0.53, 1.0)
const PLATFORM_EDGE_COLOR := Color(0.54, 0.43, 1.0, 1.0)
const ONE_WAY_COLOR := Color(0.24, 0.38, 0.62, 1.0)
const ONE_WAY_EDGE_COLOR := Color(0.40, 0.78, 1.0, 1.0)
const ONE_WAY_THICKNESS := 8.0
const COVER_COLOR := Color(0.16, 0.46, 0.50, 0.96)
const COVER_EDGE_COLOR := Color(0.31, 0.91, 0.85, 1.0)
const HAZARD_COLOR := Color(0.66, 0.12, 0.20, 0.92)
const HAZARD_EDGE_COLOR := Color(1.0, 0.38, 0.32, 1.0)
const LOW_COVER_LAYER := 1 << 12
const DEBUG_REFRESH_INTERVAL := 0.10
const FALL_RECOVERY_MARGIN := 520.0
const DEATH_PROMPT_DELAY := 1.10

var debug_refresh_timer: float = 0.0
var recovery_count: int = 0
var death_count: int = 0
var awaiting_respawn: bool = false
var death_prompt_timer: float = 0.0
var last_damage_text: String = "NO DAMAGE"

@onready var world_geometry: Node2D = %WorldGeometry
@onready var projectiles: Node2D = %Projectiles
@onready var spawn_point: Marker2D = %SpawnPoint
@onready var player: PlayerController = %Player
@onready var weapon: WeaponController = player.get_weapon_controller()
@onready var player_camera: PlayerCameraController = %PlayerCamera
@onready var back_button: Button = %BackButton
@onready var movement_debug_label: Label = %MovementDebugLabel
@onready var weapon_debug_label: Label = %WeaponDebugLabel
@onready var reload_progress: ProgressBar = %ReloadProgress
@onready var target_status_label: Label = %TargetStatusLabel
@onready var device_label: Label = %DeviceLabel
@onready var health: HealthComponent = player.get_health_component()
@onready var health_bar: ProgressBar = %HealthBar
@onready var health_value_label: Label = %HealthValueLabel
@onready var health_state_label: Label = %HealthStateLabel
@onready var death_overlay: ColorRect = %DeathOverlay
@onready var death_count_label: Label = %DeathCountLabel
@onready var respawn_prompt: Label = %RespawnPrompt
@onready var targets: Array[TargetDummy] = [
	%TargetA,
	%TargetB,
	%TargetC,
	%TargetD,
]


func _ready() -> void:
	_build_test_geometry()
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.release_focus()
	back_button.pressed.connect(SceneRouter.show_main_menu)
	InputDeviceManager.active_device_changed.connect(_on_active_device_changed)
	player.player_damaged.connect(_on_player_damaged)
	player.player_died.connect(_on_player_died)
	health.health_changed.connect(_on_health_changed)
	_on_active_device_changed(InputDeviceManager.active_device)
	_reset_test_room()


func _process(delta: float) -> void:
	debug_refresh_timer -= delta
	if debug_refresh_timer <= 0.0:
		debug_refresh_timer = DEBUG_REFRESH_INTERVAL
		_refresh_movement_debug()
		_refresh_weapon_debug()
		_refresh_target_status()
		_refresh_health_debug()

	if awaiting_respawn:
		death_prompt_timer = maxf(death_prompt_timer - delta, 0.0)
		respawn_prompt.visible = death_prompt_timer <= 0.0
		if death_prompt_timer <= 0.0 and (
			Input.is_action_just_pressed("jump")
			or Input.is_action_just_pressed("ui_accept")
			or Input.is_action_just_pressed("fire")
		):
			_respawn_player()

	if not player.is_dead and player.global_position.y > WORLD_SIZE.y + FALL_RECOVERY_MARGIN:
		_recover_player("OUT_OF_BOUNDS")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F9:
			_reset_test_room()
			get_viewport().set_input_as_handled()
			return

	if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel"):
		SceneRouter.show_main_menu()


func _refresh_movement_debug() -> void:
	var debug := player.get_debug_snapshot()
	movement_debug_label.text = (
		(
			"MOVE   %s\n"
			+ "VX     %7.1f\n"
			+ "VY     %7.1f\n"
			+ "FLOOR  %s\n"
			+ "CROUCH %s\n"
			+ "STAND  %s\n"
			+ "COVER  %s\n"
			+ "COYOTE %.3f\n"
			+ "BUFFER %.3f | REC %d\n"
			+ "KEY    L%d R%d J%d | G %.2f\n"
			+ "JUMP   %s"
		)
		% [
			debug["state"],
			debug["velocity_x"],
			debug["velocity_y"],
			"YES" if debug["grounded"] else "NO",
			"YES" if debug["crouching"] else "NO",
			"YES" if debug["can_stand"] else "BLOCKED",
			"YES" if debug["low_cover"] else "NO",
			debug["coyote"],
			debug["buffer"],
			recovery_count,
			1 if debug["keyboard_left"] else 0,
			1 if debug["keyboard_right"] else 0,
			1 if debug["keyboard_jump"] else 0,
			debug["keyboard_grace"],
			debug["jump_source"],
		]
	)


func _refresh_weapon_debug() -> void:
	var debug := weapon.get_debug_snapshot()
	weapon_debug_label.text = (
		(
			"%s\n"
			+ "AMMO   %02d / %02d\n"
			+ "STATE  %s\n"
			+ "INPUT  %s %.2f\n"
			+ "SENS   %d%%\n"
			+ "AIM    %+.2f %+.2f"
		)
		% [
			debug["weapon"],
			debug["ammo"],
			debug["magazine"],
			"RELOAD" if debug["reloading"] else debug["status"],
			String(debug["aim_source"]).to_upper(),
			debug["aim_strength"],
			roundi(float(debug["aim_sensitivity"]) * 100.0),
			debug["aim_x"],
			debug["aim_y"],
		]
	)
	reload_progress.visible = debug["reloading"]
	reload_progress.value = debug["reload_progress"] * 100.0


func _refresh_target_status() -> void:
	var active_count := 0
	for target in targets:
		if not target.is_disabled:
			active_count += 1
	target_status_label.text = (
		"TARGETS ACTIVE: %d / %d"
		% [
			active_count,
			targets.size(),
		]
	)


func _refresh_health_debug() -> void:
	health_bar.max_value = health.maximum_health
	health_bar.value = health.current_health
	health_value_label.text = "%03d / %03d HP" % [
		roundi(health.current_health),
		roundi(health.maximum_health),
	]

	var state_text := "READY"
	if player.is_dead:
		state_text = "DEAD"
	elif health.is_invulnerable():
		state_text = "INVULN %.2f" % health.invulnerability_timer
	elif player.hitstun_timer > 0.0:
		state_text = "HIT-STUN %.2f" % player.hitstun_timer
	health_state_label.text = "%s | %s" % [state_text, last_damage_text]


func _recover_player(reason: String) -> void:
	recovery_count += 1
	player.recover_to_last_floor()
	player_camera.reset_to_target()
	push_warning("Test-room recovery: %s" % reason)


func _reset_test_room() -> void:
	awaiting_respawn = false
	death_prompt_timer = 0.0
	death_overlay.visible = false
	respawn_prompt.visible = false
	last_damage_text = "NO DAMAGE"
	for projectile in projectiles.get_children():
		projectile.queue_free()
	for target in targets:
		target.restore_now()
	player.reset_to(spawn_point.global_position)
	player_camera.reset_to_target()
	_refresh_health_debug()


func _on_health_changed(_current_health: float, _maximum_health: float) -> void:
	_refresh_health_debug()


func _on_player_damaged(packet: DamagePacket, final_amount: float) -> void:
	last_damage_text = "-%d %s" % [roundi(final_amount), String(packet.source_id).to_upper()]
	_refresh_health_debug()


func _on_player_died(_packet: DamagePacket) -> void:
	death_count += 1
	awaiting_respawn = true
	death_prompt_timer = DEATH_PROMPT_DELAY
	death_count_label.text = "DEATHS: %d" % death_count
	respawn_prompt.visible = false
	death_overlay.visible = true


func _respawn_player() -> void:
	awaiting_respawn = false
	death_prompt_timer = 0.0
	death_overlay.visible = false
	respawn_prompt.visible = false
	last_damage_text = "RESPAWNED"
	for projectile in projectiles.get_children():
		projectile.queue_free()
	for target in targets:
		target.restore_now()
	player.respawn_at(spawn_point.global_position)
	player_camera.reset_to_target()
	_refresh_health_debug()


func _on_active_device_changed(device_name: StringName) -> void:
	if device_name == &"gamepad":
		device_label.text = (
			"GAMEPAD: LEFT STICK MOVE/DOWN CROUCH | A JUMP | "
			+ "RIGHT STICK 8-WAY AIM, RELEASE STRAIGHT | RT/X FIRE | Y RELOAD"
		)
	else:
		device_label.text = (
			"KEYBOARD/MOUSE: A/D MOVE | S/DOWN CROUCH | SPACE/W/UP JUMP | "
			+ "MOUSE AIM | LMB/J FIRE | R RELOAD"
		)


func _build_test_geometry() -> void:
	if world_geometry.get_child_count() > 0:
		return

	_add_solid("Floor", Vector2(800.0, 670.0), Vector2(1600.0, 100.0))
	_add_solid("LeftWall", Vector2(-16.0, 360.0), Vector2(32.0, 720.0))
	_add_solid("RightWall", Vector2(1616.0, 360.0), Vector2(32.0, 720.0))
	_add_damage_zone("DamagePad", Vector2(315.0, 614.0), Vector2(92.0, 12.0))

	# Solid steps collide from every side. They cannot be crossed or jumped through.
	_add_solid("FirstSolidStep", Vector2(535.0, 600.0), Vector2(120.0, 40.0))
	_add_test_label("SOLID STEP", Vector2(475.0, 548.0), Vector2(120.0, 20.0), PLATFORM_EDGE_COLOR)

	# One-way platforms are deliberately thin. Rin may jump through them from below
	# and land on their top surface, but they must never look like thick solid blocks.
	_add_one_way_platform("GapLeft", Vector2(760.0, 500.0), 150.0)
	_add_test_label(
		"ONE-WAY PLATFORM\nJUMP THROUGH FROM BELOW",
		Vector2(675.0, 454.0),
		Vector2(170.0, 36.0),
		ONE_WAY_EDGE_COLOR
	)
	_add_solid("MiddleSolidBlock", Vector2(945.0, 575.0), Vector2(100.0, 90.0))
	_add_test_label("SOLID BLOCK", Vector2(895.0, 510.0), Vector2(100.0, 20.0), PLATFORM_EDGE_COLOR)
	_add_one_way_platform("HighPlatformA", Vector2(1080.0, 465.0), 190.0)
	_add_one_way_platform("HighPlatformB", Vector2(1300.0, 390.0), 170.0)
	_add_one_way_platform("FinishPlatform", Vector2(1500.0, 520.0), 170.0)

	_add_low_cover("LowCoverCabinet", Vector2(650.0, 590.0), Vector2(92.0, 60.0))
	_add_solid("LowTunnelCeiling", Vector2(1180.0, 570.0), Vector2(150.0, 20.0))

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

	_add_rectangle_collision(body, size)
	_add_rectangle_visual(body, size, PLATFORM_COLOR, PLATFORM_EDGE_COLOR, 0)


func _add_one_way_platform(node_name: String, center: Vector2, width: float) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	world_geometry.add_child(body)

	var platform_size := Vector2(width, ONE_WAY_THICKNESS)
	_add_rectangle_collision(body, platform_size, true)
	_add_rectangle_visual(body, platform_size, ONE_WAY_COLOR, ONE_WAY_EDGE_COLOR, 0)

	# Decorative supports make it clear that this is a thin catwalk surface,
	# not a thick collision block. Supports have no collision.
	for support_x in [-width * 0.32, width * 0.32]:
		var support := Line2D.new()
		support.points = PackedVector2Array(
			[Vector2(support_x, 4.0), Vector2(support_x, 22.0)]
		)
		support.width = 2.0
		support.default_color = Color(ONE_WAY_COLOR.r, ONE_WAY_COLOR.g, ONE_WAY_COLOR.b, 0.65)
		support.z_index = -1
		body.add_child(support)


func _add_damage_zone(node_name: String, center: Vector2, size: Vector2) -> void:
	var zone := DamageZone.new()
	zone.name = node_name
	zone.position = center
	zone.collision_layer = 1 << 8
	zone.collision_mask = 1 << 3
	zone.monitoring = true
	zone.monitorable = false
	world_geometry.add_child(zone)

	_add_rectangle_collision(zone, size)
	_add_rectangle_visual(zone, size, HAZARD_COLOR, HAZARD_EDGE_COLOR, 1)

	var label := Label.new()
	label.position = Vector2(-70.0, -38.0)
	label.size = Vector2(140.0, 30.0)
	label.text = "DAMAGE PAD: 12 HP\n0.75 s INVULNERABILITY"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", HAZARD_EDGE_COLOR)
	zone.add_child(label)


func _add_low_cover(node_name: String, center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = LOW_COVER_LAYER
	body.collision_mask = 0
	body.add_to_group("low_cover")
	world_geometry.add_child(body)

	_add_rectangle_collision(body, size)
	_add_rectangle_visual(body, size, COVER_COLOR, COVER_EDGE_COLOR, 4)

	var label := Label.new()
	label.position = Vector2(-size.x * 0.5, -size.y * 0.5 - 30.0)
	label.size = Vector2(size.x, 28.0)
	label.text = "LOW COVER\nPASS BEHIND"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", COVER_EDGE_COLOR)
	label.z_index = 5
	body.add_child(label)


func _add_test_label(
	text_value: String, position_value: Vector2, size: Vector2, color: Color
) -> void:
	var label := Label.new()
	label.position = position_value
	label.size = size
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", color)
	label.z_index = 6
	world_geometry.add_child(label)


func _add_rectangle_collision(parent: Node2D, size: Vector2, one_way: bool = false) -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = one_way
	if one_way:
		collision.one_way_collision_margin = 8.0
	parent.add_child(collision)


func _add_rectangle_visual(
	parent: Node2D, size: Vector2, fill_color: Color, edge_color: Color, visual_z_index: int
) -> void:
	var half_size := size * 0.5
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array(
		[
			Vector2(-half_size.x, -half_size.y),
			Vector2(half_size.x, -half_size.y),
			Vector2(half_size.x, half_size.y),
			Vector2(-half_size.x, half_size.y),
		]
	)
	visual.color = fill_color
	visual.z_index = visual_z_index
	parent.add_child(visual)

	var edge := Line2D.new()
	edge.points = PackedVector2Array(
		[
			Vector2(-half_size.x, -half_size.y),
			Vector2(half_size.x, -half_size.y),
		]
	)
	edge.width = 2.0
	edge.default_color = edge_color
	edge.z_index = visual_z_index + 1
	parent.add_child(edge)


func _add_grid_line(from: Vector2, to: Vector2) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 1.0
	line.default_color = Color(0.10, 0.13, 0.21, 0.55)
	line.z_index = -1
	world_geometry.add_child(line)
