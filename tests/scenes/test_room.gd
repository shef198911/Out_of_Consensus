extends Node2D
# gdlint: disable=max-line-length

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
const SAVE_INDICATOR_DURATION := 1.35
const TEST_LEVEL_ID := &"test_room_m3"
const START_CHECKPOINT_ID := &"test_room_start"
const SECTION_STATE_KEY := "section_state"

var debug_refresh_timer: float = 0.0
var recovery_count: int = 0
var death_count: int = 0
var awaiting_respawn: bool = false
var death_prompt_timer: float = 0.0
var last_damage_text: String = ""
var current_checkpoint_id: StringName = START_CHECKPOINT_ID
var current_checkpoint_position: Vector2 = Vector2.ZERO
var checkpoint_snapshot: Dictionary = {}
var save_indicator_timer: float = 0.0
var section_score: int = 0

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
@onready var title_label: Label = $UI/HeaderPanel/Title
@onready var controls_label: Label = $UI/HeaderPanel/Controls
@onready var health_title_label: Label = $UI/HealthPanel/HealthTitle
@onready var checkpoint_title_label: Label = $UI/CheckpointPanel/CheckpointTitle
@onready var death_title_label: Label = $UI/DeathOverlay/DeathPanel/DeathTitle
@onready var health: HealthComponent = player.get_health_component()
@onready var health_bar: ProgressBar = %HealthBar
@onready var health_value_label: Label = %HealthValueLabel
@onready var health_state_label: Label = %HealthStateLabel
@onready var checkpoint_status_label: Label = %CheckpointStatusLabel
@onready var save_indicator: Label = %SaveIndicator
@onready var death_overlay: ColorRect = %DeathOverlay
@onready var death_count_label: Label = %DeathCountLabel
@onready var respawn_prompt: Label = %RespawnPrompt
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var checkpoint_state_registry: CheckpointStateRegistry = %CheckpointStateRegistry
@onready var section_state_label: Label = %SectionStateLabel
@onready var echo_nodes: Array[EchoNode] = [%FarEchoNode]
@onready var checkpoint_shards: Array[CheckpointShard] = [
	%CheckpointShardA,
	%CheckpointShardB,
]
@onready var checkpoint_toggles: Array[CheckpointToggle] = [%SectionToggle]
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
	LocalizationManager.language_changed.connect(_on_language_changed)
	player.player_damaged.connect(_on_player_damaged)
	player.player_died.connect(_on_player_died)
	health.health_changed.connect(_on_health_changed)
	for echo_node in echo_nodes:
		echo_node.synchronization_requested.connect(_on_echo_node_synchronization_requested)
	checkpoint_state_registry.register_tree(self)
	for shard in checkpoint_shards:
		shard.collected.connect(_on_checkpoint_shard_collected)
	for checkpoint_toggle in checkpoint_toggles:
		checkpoint_toggle.state_changed.connect(_on_checkpoint_toggle_state_changed)
	pause_menu.resume_requested.connect(_on_pause_resume_requested)
	pause_menu.restart_checkpoint_requested.connect(_on_pause_restart_requested)
	pause_menu.exit_to_menu_requested.connect(_on_pause_exit_to_menu_requested)
	_apply_language()
	_on_active_device_changed(InputDeviceManager.active_device)
	_load_or_create_checkpoint()


func _process(delta: float) -> void:
	debug_refresh_timer -= delta
	if debug_refresh_timer <= 0.0:
		debug_refresh_timer = DEBUG_REFRESH_INTERVAL
		_refresh_movement_debug()
		_refresh_weapon_debug()
		_refresh_target_status()
		_refresh_health_debug()
		_refresh_checkpoint_status()
		_refresh_section_state_status()

	if save_indicator_timer > 0.0:
		save_indicator_timer = maxf(save_indicator_timer - delta, 0.0)
		if save_indicator_timer <= 0.0:
			save_indicator.visible = false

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
		var physical_code := key_event.physical_keycode
		if physical_code == 0:
			physical_code = key_event.keycode
		if key_event.pressed and not key_event.echo and physical_code == KEY_F9:
			_reload_checkpoint(false)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_pause_game()
		get_viewport().set_input_as_handled()




func _exit_tree() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false


func _pause_game() -> void:
	if get_tree().paused or pause_menu.is_open():
		return
	AppState.set_state(AppState.GameState.PAUSED)
	pause_menu.open()
	get_tree().paused = true


func _on_pause_resume_requested() -> void:
	pause_menu.close_visual()
	get_tree().paused = false
	AppState.set_state(AppState.GameState.PLAYING)


func _on_pause_restart_requested() -> void:
	pause_menu.close_visual()
	get_tree().paused = false
	AppState.set_state(AppState.GameState.PLAYING)
	_reload_checkpoint(false)


func _on_pause_exit_to_menu_requested() -> void:
	pause_menu.close_visual()
	get_tree().paused = false
	SceneRouter.show_main_menu()


func _refresh_movement_debug() -> void:
	var debug := player.get_debug_snapshot()
	movement_debug_label.text = LocalizationManager.format_text(&"test.move_debug", [
		LocalizationManager.token(String(debug["state"])),
		debug["velocity_x"],
		debug["velocity_y"],
		LocalizationManager.text(&"token.yes") if debug["grounded"] else LocalizationManager.text(&"token.no"),
		LocalizationManager.text(&"token.yes") if debug["crouching"] else LocalizationManager.text(&"token.no"),
		LocalizationManager.text(&"token.yes") if debug["can_stand"] else LocalizationManager.text(&"token.blocked"),
		LocalizationManager.text(&"token.yes") if debug["low_cover"] else LocalizationManager.text(&"token.no"),
		debug["coyote"],
		debug["buffer"],
		recovery_count,
		1 if debug["keyboard_left"] else 0,
		1 if debug["keyboard_right"] else 0,
		1 if debug["keyboard_jump"] else 0,
		debug["keyboard_grace"],
		LocalizationManager.token(String(debug["jump_source"])),
	])


func _refresh_weapon_debug() -> void:
	var debug := weapon.get_debug_snapshot()
	var weapon_status := LocalizationManager.text(&"token.reload") if debug["reloading"] else LocalizationManager.token(String(debug["status"]))
	weapon_debug_label.text = LocalizationManager.format_text(&"test.weapon_debug", [
		debug["weapon"],
		debug["ammo"],
		debug["magazine"],
		weapon_status,
		LocalizationManager.token(String(debug["aim_source"])),
		debug["aim_strength"],
		roundi(float(debug["aim_sensitivity"]) * 100.0),
		debug["aim_x"],
		debug["aim_y"],
	])
	reload_progress.visible = debug["reloading"]
	reload_progress.value = debug["reload_progress"] * 100.0


func _refresh_target_status() -> void:
	var active_count := 0
	for target in targets:
		if not target.is_disabled:
			active_count += 1
	target_status_label.text = LocalizationManager.format_text(&"test.targets_active", [
		active_count,
		targets.size(),
	])


func _refresh_health_debug() -> void:
	health_bar.max_value = health.maximum_health
	health_bar.value = health.current_health
	health_value_label.text = "%03d / %03d HP" % [
		roundi(health.current_health),
		roundi(health.maximum_health),
	]

	var state_text := LocalizationManager.text(&"test.health_ready")
	if player.is_dead:
		state_text = LocalizationManager.text(&"test.health_dead")
	elif health.is_invulnerable():
		state_text = LocalizationManager.format_text(&"test.health_invuln", [health.invulnerability_timer])
	elif player.hitstun_timer > 0.0:
		state_text = LocalizationManager.format_text(&"test.health_hitstun", [player.hitstun_timer])
	health_state_label.text = "%s | %s" % [state_text, last_damage_text]


func _refresh_checkpoint_status() -> void:
	checkpoint_status_label.text = LocalizationManager.format_text(&"test.checkpoint_status", [
		String(current_checkpoint_id).to_upper(),
		String(AppState.active_slot_id),
		int(checkpoint_snapshot.get("magazine_ammo", weapon.magazine_ammo)),
		int(checkpoint_snapshot.get("score_snapshot", section_score)),
	])


func _refresh_section_state_status() -> void:
	var collected_count := 0
	for shard in checkpoint_shards:
		if shard.is_collected:
			collected_count += 1

	var saved_section_state := _get_saved_section_state()
	var saved_collected_count := 0
	for shard in checkpoint_shards:
		var shard_state_variant = saved_section_state.get(
			String(shard.get_checkpoint_state_id()),
			{}
		)
		if shard_state_variant is Dictionary and bool(
			(shard_state_variant as Dictionary).get("collected", false)
		):
			saved_collected_count += 1

	var toggle_text := LocalizationManager.text(&"token.off")
	if not checkpoint_toggles.is_empty() and checkpoint_toggles[0].is_active:
		toggle_text = LocalizationManager.text(&"token.on")
	var saved_toggle_text := LocalizationManager.text(&"token.off")
	if not checkpoint_toggles.is_empty():
		var toggle_state_variant = saved_section_state.get(
			String(checkpoint_toggles[0].get_checkpoint_state_id()),
			{}
		)
		if toggle_state_variant is Dictionary and bool(
			(toggle_state_variant as Dictionary).get("active", false)
		):
			saved_toggle_text = LocalizationManager.text(&"token.on")

	section_state_label.text = LocalizationManager.format_text(&"test.live_state", [
		section_score,
		collected_count,
		checkpoint_shards.size(),
		toggle_text,
		int(checkpoint_snapshot.get("score_snapshot", 0)),
		saved_collected_count,
		checkpoint_shards.size(),
		saved_toggle_text,
	])


func _get_saved_section_state() -> Dictionary:
	var state_variant = checkpoint_snapshot.get(SECTION_STATE_KEY, {})
	if state_variant is Dictionary:
		return state_variant as Dictionary
	return {}


func _recover_player(reason: String) -> void:
	recovery_count += 1
	player.recover_to_last_floor()
	player_camera.reset_to_target()
	push_warning("Test-room recovery: %s" % reason)


func _load_or_create_checkpoint() -> void:
	current_checkpoint_position = spawn_point.global_position
	if not SaveManager.ensure_slot(AppState.active_slot_id):
		checkpoint_snapshot = _build_checkpoint_snapshot(
			START_CHECKPOINT_ID,
			current_checkpoint_position
		)
		_apply_checkpoint_snapshot(false)
		_show_save_indicator(&"test.local_save_failed", false)
		return

	var saved_snapshot := SaveManager.get_checkpoint_snapshot(
		AppState.active_slot_id,
		TEST_LEVEL_ID
	)
	if saved_snapshot.is_empty():
		_commit_start_checkpoint()
		return

	checkpoint_snapshot = saved_snapshot
	current_checkpoint_id = StringName(String(
		checkpoint_snapshot.get("checkpoint_id", String(START_CHECKPOINT_ID))
	))
	current_checkpoint_position = _get_snapshot_position(checkpoint_snapshot)
	_apply_checkpoint_snapshot(false)
	_set_active_echo_node(current_checkpoint_id)
	_show_save_indicator(&"test.local_loaded", true)


func _commit_start_checkpoint() -> void:
	current_checkpoint_id = START_CHECKPOINT_ID
	current_checkpoint_position = spawn_point.global_position
	checkpoint_snapshot = _build_checkpoint_snapshot(
		current_checkpoint_id,
		current_checkpoint_position
	)
	_apply_checkpoint_snapshot(false)
	if SaveManager.commit_checkpoint(
		AppState.active_slot_id,
		TEST_LEVEL_ID,
		checkpoint_snapshot
	):
		_show_save_indicator(&"test.start_saved", true)
	else:
		_show_save_indicator(&"test.local_save_failed", false)


func _on_echo_node_synchronization_requested(echo_node: EchoNode) -> void:
	if awaiting_respawn or player.is_dead:
		return

	weapon.suppress_next_reload_input()
	player.velocity = Vector2.ZERO
	health.restore_full()
	last_damage_text = LocalizationManager.text(&"test.echo_restore")

	var next_snapshot := _build_checkpoint_snapshot(
		echo_node.checkpoint_id,
		echo_node.get_respawn_position()
	)
	if not SaveManager.commit_checkpoint(
		AppState.active_slot_id,
		TEST_LEVEL_ID,
		next_snapshot
	):
		_show_save_indicator(&"test.local_save_failed", false)
		_refresh_health_debug()
		return

	checkpoint_snapshot = next_snapshot
	current_checkpoint_id = echo_node.checkpoint_id
	current_checkpoint_position = echo_node.get_respawn_position()
	_set_active_echo_node(current_checkpoint_id)
	_show_save_indicator(&"test.echo_synchronized", true)
	_refresh_health_debug()
	_refresh_checkpoint_status()
	_refresh_section_state_status()


func _build_checkpoint_snapshot(
	checkpoint_id: StringName,
	respawn_position: Vector2
) -> Dictionary:
	return {
		"checkpoint_id": String(checkpoint_id),
		"position_x": respawn_position.x,
		"position_y": respawn_position.y,
		"current_health": health.current_health,
		"maximum_health": health.maximum_health,
		"weapon_id": String(weapon.definition.weapon_id),
		"magazine_ammo": weapon.magazine_ammo,
		"score_snapshot": section_score,
		"section_state_version": 1,
		SECTION_STATE_KEY: checkpoint_state_registry.capture_snapshot(),
	}


func _get_snapshot_position(snapshot: Dictionary) -> Vector2:
	return Vector2(
		float(snapshot.get("position_x", spawn_point.global_position.x)),
		float(snapshot.get("position_y", spawn_point.global_position.y))
	)


func _apply_checkpoint_snapshot(is_respawn: bool) -> void:
	awaiting_respawn = false
	death_prompt_timer = 0.0
	death_overlay.visible = false
	respawn_prompt.visible = false
	_reset_section_objects()
	section_score = int(checkpoint_snapshot.get("score_snapshot", 0))
	checkpoint_state_registry.restore_snapshot(_get_saved_section_state())

	var respawn_position := _get_snapshot_position(checkpoint_snapshot)
	current_checkpoint_position = respawn_position
	if is_respawn:
		player.respawn_at(respawn_position)
	else:
		player.reset_to(respawn_position)

	var saved_health := float(checkpoint_snapshot.get(
		"current_health",
		health.maximum_health
	))
	health.set_health(saved_health)
	weapon.set_magazine_ammo(int(checkpoint_snapshot.get(
		"magazine_ammo",
		weapon.definition.magazine_size
	)))
	player_camera.reset_to_target()
	_refresh_health_debug()
	_refresh_checkpoint_status()
	_refresh_section_state_status()


func _reload_checkpoint(is_respawn: bool) -> void:
	if checkpoint_snapshot.is_empty():
		checkpoint_snapshot = _build_checkpoint_snapshot(
			START_CHECKPOINT_ID,
			spawn_point.global_position
		)
		current_checkpoint_id = START_CHECKPOINT_ID

	last_damage_text = LocalizationManager.text(&"test.checkpoint_restored")
	_apply_checkpoint_snapshot(is_respawn)
	_set_active_echo_node(current_checkpoint_id)
	_show_save_indicator(&"test.checkpoint_restored", true)


func _reset_section_objects() -> void:
	for projectile in projectiles.get_children():
		projectile.queue_free()
	for target in targets:
		target.restore_now()


func _set_active_echo_node(checkpoint_id: StringName) -> void:
	for echo_node in echo_nodes:
		echo_node.set_synchronized(echo_node.checkpoint_id == checkpoint_id)


func _show_save_indicator(message_key: StringName, success: bool) -> void:
	save_indicator.text = LocalizationManager.text(message_key)
	save_indicator.add_theme_color_override(
		"font_color",
		Color(0.53, 1.0, 0.91, 1.0) if success else Color(1.0, 0.42, 0.38, 1.0)
	)
	save_indicator.visible = true
	save_indicator_timer = SAVE_INDICATOR_DURATION


func _on_checkpoint_shard_collected(shard: CheckpointShard, point_value: int) -> void:
	section_score += point_value
	last_damage_text = "+%d %s" % [point_value, LocalizationManager.token(shard.display_name)]
	_refresh_section_state_status()


func _on_checkpoint_toggle_state_changed(
	_checkpoint_toggle: CheckpointToggle,
	_is_active: bool
) -> void:
	weapon.suppress_next_reload_input()
	_refresh_section_state_status()


func _on_health_changed(_current_health: float, _maximum_health: float) -> void:
	_refresh_health_debug()


func _on_player_damaged(packet: DamagePacket, final_amount: float) -> void:
	last_damage_text = "-%d %s" % [roundi(final_amount), LocalizationManager.token(String(packet.source_id))]
	_refresh_health_debug()


func _on_player_died(_packet: DamagePacket) -> void:
	death_count += 1
	awaiting_respawn = true
	death_prompt_timer = DEATH_PROMPT_DELAY
	death_count_label.text = LocalizationManager.format_text(&"test.deaths", [death_count])
	respawn_prompt.visible = false
	death_overlay.visible = true


func _respawn_player() -> void:
	_reload_checkpoint(true)


func _on_active_device_changed(device_name: StringName) -> void:
	for echo_node in echo_nodes:
		echo_node.refresh_prompt_for_device(device_name)
	for checkpoint_toggle in checkpoint_toggles:
		checkpoint_toggle.refresh_prompt_for_device(device_name)
	device_label.text = LocalizationManager.text(
		&"test.device_gamepad" if device_name == &"gamepad" else &"test.device_keyboard"
	)


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _apply_language() -> void:
	title_label.text = LocalizationManager.text(&"test.title")
	controls_label.text = LocalizationManager.text(&"test.instructions")
	health_title_label.text = LocalizationManager.text(&"test.health_title")
	checkpoint_title_label.text = LocalizationManager.text(&"test.recovery_title")
	back_button.text = LocalizationManager.text(&"test.back")
	death_title_label.text = LocalizationManager.text(&"test.system_failure")
	death_count_label.text = LocalizationManager.format_text(&"test.deaths", [death_count])
	respawn_prompt.text = LocalizationManager.text(&"test.respawn")
	if last_damage_text.is_empty():
		last_damage_text = LocalizationManager.text(&"test.no_damage")
	_on_active_device_changed(InputDeviceManager.active_device)
	_refresh_movement_debug()
	_refresh_weapon_debug()
	_refresh_target_status()
	_refresh_health_debug()
	_refresh_checkpoint_status()
	_refresh_section_state_status()


func _build_test_geometry() -> void:
	if world_geometry.get_child_count() > 0:
		return

	_add_solid("Floor", Vector2(800.0, 670.0), Vector2(1600.0, 100.0))
	_add_solid("LeftWall", Vector2(-16.0, 360.0), Vector2(32.0, 720.0))
	_add_solid("RightWall", Vector2(1616.0, 360.0), Vector2(32.0, 720.0))
	_add_damage_zone("DamagePad", Vector2(315.0, 614.0), Vector2(92.0, 12.0))

	# Solid steps collide from every side. They cannot be crossed or jumped through.
	_add_solid("FirstSolidStep", Vector2(535.0, 600.0), Vector2(120.0, 40.0))
	_add_test_label(LocalizationManager.text(&"test.solid_step"), Vector2(475.0, 548.0), Vector2(120.0, 20.0), PLATFORM_EDGE_COLOR)

	# One-way platforms are deliberately thin. Rin may jump through them from below
	# and land on their top surface, but they must never look like thick solid blocks.
	_add_one_way_platform("GapLeft", Vector2(760.0, 500.0), 150.0)
	_add_test_label(
		LocalizationManager.text(&"test.one_way"),
		Vector2(675.0, 454.0),
		Vector2(170.0, 36.0),
		ONE_WAY_EDGE_COLOR
	)
	_add_solid("MiddleSolidBlock", Vector2(945.0, 575.0), Vector2(100.0, 90.0))
	_add_test_label(LocalizationManager.text(&"test.solid_block"), Vector2(895.0, 510.0), Vector2(100.0, 20.0), PLATFORM_EDGE_COLOR)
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
	label.text = LocalizationManager.text(&"test.damage_pad")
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
	label.text = LocalizationManager.text(&"test.low_cover")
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
