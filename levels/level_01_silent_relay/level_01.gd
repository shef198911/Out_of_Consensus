extends Node2D
# gdlint: disable=max-line-length,max-file-lines

const WORLD_SIZE := Vector2(14080.0, 720.0)
const LEVEL_ID := &"silent_relay"
const START_CHECKPOINT_ID := &"silent_relay_start"
const ECHO_01_CHECKPOINT_ID := &"silent_relay_echo_01"
const SECTION_STATE_KEY := "section_state"
const BRIDGE_TERMINAL_ID := &"silent_relay_bridge_power"
const MAIN_RELAY_ID := &"silent_relay_main_relay"
const FALL_RECOVERY_MARGIN := 420.0
const DEATH_PROMPT_DELAY := 1.10
const SAVE_INDICATOR_DURATION := 1.35
const HUD_REFRESH_INTERVAL := 0.10
const WEAPON_NOTICE_DURATION := 3.25
const VEKTOR_WEAPON_ID := &"vektor_12"
const VEKTOR_DROP_OFFSET := Vector2(0.0, -1.0)
const LOW_COVER_LAYER := 1 << 12

const FLOOR_COLOR := Color(0.12, 0.16, 0.24, 1.0)
const FLOOR_EDGE_COLOR := Color(0.31, 0.91, 0.85, 0.92)
const PLATFORM_COLOR := Color(0.20, 0.25, 0.36, 1.0)
const PLATFORM_EDGE_COLOR := Color(0.47, 0.33, 1.0, 0.92)
const ONE_WAY_COLOR := Color(0.16, 0.31, 0.43, 1.0)
const ONE_WAY_EDGE_COLOR := Color(0.40, 0.78, 1.0, 1.0)
const COVER_COLOR := Color(0.15, 0.42, 0.46, 0.96)
const COVER_EDGE_COLOR := Color(0.53, 1.0, 0.91, 1.0)
const HAZARD_COLOR := Color(0.48, 0.08, 0.20, 0.92)
const HAZARD_EDGE_COLOR := Color(0.90, 0.28, 0.58, 1.0)
const BRIDGE_OFF_COLOR := Color(0.13, 0.14, 0.20, 0.45)
const BRIDGE_ON_COLOR := Color(0.20, 0.48, 0.54, 1.0)

var current_checkpoint_id: StringName = START_CHECKPOINT_ID
var current_checkpoint_position: Vector2 = Vector2.ZERO
var checkpoint_snapshot: Dictionary = {}
var section_score: int = 0
var death_count: int = 0
var awaiting_respawn: bool = false
var death_prompt_timer: float = 0.0
var save_indicator_timer: float = 0.0
var hud_refresh_timer: float = 0.0
var current_section_key: StringName = &"silent.section_a"
var objective_key: StringName = &"silent.objective_a"
var completion_active: bool = false
var completion_exit_requested: bool = false
var pending_encounter_rewards: Dictionary = {}
var last_status_key: StringName = &"silent.status_ready"
var weapon_notice_timer: float = 0.0

var bridge_collision: CollisionShape2D
var bridge_visual: Polygon2D
var bridge_edge: Line2D
var bridge_status_label: Label
var exit_status_label: Label
var section_world_labels: Dictionary = {}

@onready var world_geometry: Node2D = %WorldGeometry
@onready var projectiles: Node2D = %Projectiles
@onready var enemy_projectiles: Node2D = %EnemyProjectiles
@onready var spawn_point: Marker2D = %SpawnPoint
@onready var player: PlayerController = %Player
@onready var weapon: WeaponController = player.get_weapon_controller()
@onready var health: HealthComponent = player.get_health_component()
@onready var player_camera: PlayerCameraController = %PlayerCamera
@onready var checkpoint_state_registry: CheckpointStateRegistry = %CheckpointStateRegistry
@onready var relay_yard_encounter: EncounterController = %RelayYardEncounter
@onready var antenna_bridge_encounter: EncounterController = %AntennaBridgeKiteEncounter
@onready var vektor_pickup: WeaponPickup = %Vektor12Pickup
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var title_label: Label = %TitleLabel
@onready var section_label: Label = %SectionLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var device_label: Label = %DeviceLabel
@onready var health_label: Label = %HealthLabel
@onready var health_bar: ProgressBar = %HealthBar
@onready var ammo_label: Label = %AmmoLabel
@onready var secondary_weapon_label: Label = %SecondaryWeaponLabel
@onready var weapon_hint_label: Label = %WeaponHintLabel
@onready var checkpoint_label: Label = %CheckpointLabel
@onready var score_label: Label = %ScoreLabel
@onready var status_label: Label = %StatusLabel
@onready var save_indicator: Label = %SaveIndicator
@onready var weapon_notice: Label = %WeaponNotice
@onready var death_overlay: ColorRect = %DeathOverlay
@onready var death_title_label: Label = %DeathTitleLabel
@onready var death_count_label: Label = %DeathCountLabel
@onready var respawn_prompt: Label = %RespawnPrompt
@onready var completion_overlay: ColorRect = %CompletionOverlay
@onready var completion_title_label: Label = %CompletionTitleLabel
@onready var completion_body_label: Label = %CompletionBodyLabel
@onready var completion_button: Button = %CompletionButton
@onready var bridge_terminal: CheckpointToggle = %BridgeTerminal
@onready var main_relay_terminal: CheckpointToggle = %MainRelayTerminal
@onready var echo_nodes: Array[EchoNode] = [%EchoNode1, %EchoNode2, %EchoNode3]
@onready var checkpoint_toggles: Array[CheckpointToggle] = [bridge_terminal, main_relay_terminal]
@onready var encounters: Array[EncounterController] = [
	relay_yard_encounter,
	antenna_bridge_encounter,
]
@onready var checkpoint_shards: Array[CheckpointShard] = [
	%Shard01,
	%Shard02,
	%Shard03,
	%Shard04,
	%Shard05,
	%Shard06,
	%Shard07,
	%Shard08,
	%Shard09,
	%Shard10,
	%Shard11,
	%Shard12,
]


func _ready() -> void:
	_build_blockout_geometry()
	ProgressionManager.load_for_slot(AppState.active_slot_id)
	weapon.configure_unlocked_weapons(ProgressionManager.get_unlocked_weapons())
	InputDeviceManager.active_device_changed.connect(_on_active_device_changed)
	LocalizationManager.language_changed.connect(_on_language_changed)
	player.player_damaged.connect(_on_player_damaged)
	player.player_died.connect(_on_player_died)
	health.health_changed.connect(_on_health_changed)
	for echo_node in echo_nodes:
		echo_node.synchronization_requested.connect(_on_echo_node_synchronization_requested)
	for shard in checkpoint_shards:
		shard.collected.connect(_on_checkpoint_shard_collected)
	for checkpoint_toggle in checkpoint_toggles:
		checkpoint_toggle.state_changed.connect(_on_checkpoint_toggle_state_changed)
	pause_menu.resume_requested.connect(_on_pause_resume_requested)
	pause_menu.restart_checkpoint_requested.connect(_on_pause_restart_requested)
	pause_menu.exit_to_menu_requested.connect(_on_pause_exit_to_menu_requested)
	completion_button.pressed.connect(_on_completion_button_pressed)
	vektor_pickup.collected.connect(_on_weapon_pickup_collected)
	weapon.weapon_changed.connect(_on_weapon_state_changed)
	weapon.ammo_changed.connect(_on_weapon_ammo_changed)
	weapon.reserve_ammo_changed.connect(_on_weapon_reserve_changed)
	weapon.reload_state_changed.connect(_on_weapon_reload_changed)
	for encounter: EncounterController in encounters:
		encounter.configure(player, enemy_projectiles)
		encounter.encounter_started.connect(_on_encounter_started)
		encounter.encounter_completed.connect(_on_encounter_completed)
		encounter.encounter_reset.connect(_on_encounter_reset)
	checkpoint_state_registry.register_tree(self)
	_apply_language()
	_on_active_device_changed(InputDeviceManager.active_device)
	_load_or_create_checkpoint()
	_refresh_vektor_pickup_state()


func _process(delta: float) -> void:
	# PlayerController captures gamepad A as jump in its early _input handler.
	# Poll the shared action here as a result-screen fallback, because action state
	# remains available even when another node marks the raw event as handled.
	if (
		completion_active
		and not completion_exit_requested
		and Input.is_action_just_pressed(&"jump")
	):
		_request_completion_exit()
		return

	if weapon_notice_timer > 0.0:
		weapon_notice_timer = maxf(weapon_notice_timer - delta, 0.0)
		if weapon_notice_timer <= 0.0:
			weapon_notice.visible = false

	hud_refresh_timer -= delta
	if hud_refresh_timer <= 0.0:
		hud_refresh_timer = HUD_REFRESH_INTERVAL
		_refresh_hud()

	if save_indicator_timer > 0.0:
		save_indicator_timer = maxf(save_indicator_timer - delta, 0.0)
		if save_indicator_timer <= 0.0:
			save_indicator.visible = false

	if awaiting_respawn:
		death_prompt_timer = maxf(death_prompt_timer - delta, 0.0)
		respawn_prompt.visible = death_prompt_timer <= 0.0
		if (
			death_prompt_timer <= 0.0
			and (
				Input.is_action_just_pressed(&"jump")
				or Input.is_action_just_pressed(&"ui_accept")
				or Input.is_action_just_pressed(&"fire")
			)
		):
			_reload_checkpoint(true)

	if not player.is_dead and player.global_position.y > WORLD_SIZE.y + FALL_RECOVERY_MARGIN:
		_apply_fall_penalty()


func _input(event: InputEvent) -> void:
	if not completion_active or completion_exit_requested:
		return

	if (
		event.is_action_pressed(&"ui_accept")
		or event.is_action_pressed(&"ui_cancel")
		or event.is_action_pressed(&"pause")
		or event.is_action_pressed(&"jump")
		or _is_gamepad_face_button(event)
	):
		_request_completion_exit()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if completion_active:
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		var physical_code := key_event.physical_keycode
		if physical_code == 0:
			physical_code = key_event.keycode
		if key_event.pressed and not key_event.echo and physical_code == KEY_F9:
			_reload_checkpoint(false)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		_pause_game()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false


func _pause_game() -> void:
	if completion_active or get_tree().paused or pause_menu.is_open():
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


func _refresh_hud() -> void:
	section_label.text = LocalizationManager.text(current_section_key)
	objective_label.text = LocalizationManager.text(objective_key)
	health_bar.max_value = health.maximum_health
	health_bar.value = health.current_health
	health_label.text = (
		LocalizationManager
		. format_text(
			&"silent.health",
			[
				roundi(health.current_health),
				roundi(health.maximum_health),
			]
		)
	)
	var active_snapshot := weapon.get_slot_snapshot(weapon.get_active_slot())
	var inactive_slot := 1 if weapon.get_active_slot() == 0 else 0
	var inactive_snapshot := weapon.get_slot_snapshot(inactive_slot)
	ammo_label.text = LocalizationManager.format_text(
		&"silent.weapon_active", [_format_weapon_slot(active_snapshot)]
	)
	if bool(inactive_snapshot.get("unlocked", false)):
		secondary_weapon_label.text = LocalizationManager.format_text(
			&"silent.weapon_secondary", [_format_weapon_slot(inactive_snapshot)]
		)
	else:
		secondary_weapon_label.text = LocalizationManager.text(&"silent.weapon_secondary_locked")
	weapon_hint_label.text = LocalizationManager.text(
		&"silent.weapon_hint_gamepad"
		if InputDeviceManager.active_device == &"gamepad"
		else &"silent.weapon_hint_keyboard"
	)
	checkpoint_label.text = (
		LocalizationManager
		. format_text(
			&"silent.checkpoint",
			[
				String(current_checkpoint_id).to_upper(),
				String(AppState.active_slot_id),
			]
		)
	)
	score_label.text = LocalizationManager.format_text(&"silent.score", [section_score])
	status_label.text = LocalizationManager.text(last_status_key)


func _format_weapon_slot(snapshot: Dictionary) -> String:
	var display_name := String(snapshot.get("display_name", "UNKNOWN")).to_upper()
	var magazine := int(snapshot.get("magazine_ammo", 0))
	if bool(snapshot.get("infinite_reserve", false)):
		return "%s  %02d / ∞" % [display_name, magazine]
	return "%s  %02d / %03d" % [
		display_name,
		magazine,
		int(snapshot.get("reserve_ammo", 0)),
	]



func _load_or_create_checkpoint() -> void:
	current_checkpoint_position = spawn_point.global_position
	if not SaveManager.ensure_slot(AppState.active_slot_id):
		checkpoint_snapshot = _build_checkpoint_snapshot(
			START_CHECKPOINT_ID, current_checkpoint_position
		)
		_apply_checkpoint_snapshot(false)
		_show_save_indicator(&"test.local_save_failed", false)
		return

	var saved_snapshot := SaveManager.get_checkpoint_snapshot(AppState.active_slot_id, LEVEL_ID)
	if saved_snapshot.is_empty():
		_commit_start_checkpoint()
		return

	checkpoint_snapshot = saved_snapshot
	current_checkpoint_id = StringName(
		String(checkpoint_snapshot.get("checkpoint_id", String(START_CHECKPOINT_ID)))
	)
	current_checkpoint_position = _get_snapshot_position(checkpoint_snapshot)
	_apply_checkpoint_snapshot(false)
	_set_active_echo_node(current_checkpoint_id)
	_show_save_indicator(&"test.local_loaded", true)


func _commit_start_checkpoint() -> void:
	current_checkpoint_id = START_CHECKPOINT_ID
	current_checkpoint_position = spawn_point.global_position
	checkpoint_snapshot = _build_checkpoint_snapshot(
		current_checkpoint_id, current_checkpoint_position
	)
	_apply_checkpoint_snapshot(false)
	if SaveManager.commit_checkpoint(AppState.active_slot_id, LEVEL_ID, checkpoint_snapshot):
		for encounter: EncounterController in encounters:
			encounter.mark_checkpoint_state_committed()
		_show_save_indicator(&"test.start_saved", true)
	else:
		_show_save_indicator(&"test.local_save_failed", false)


func _on_echo_node_synchronization_requested(echo_node: EchoNode) -> void:
	if awaiting_respawn or player.is_dead or completion_active:
		return
	if (
		echo_node.checkpoint_id == ECHO_01_CHECKPOINT_ID
		and not ProgressionManager.is_weapon_unlocked(VEKTOR_WEAPON_ID)
	):
		objective_key = &"silent.objective_b_weapon"
		last_status_key = &"silent.status_vektor_required"
		_refresh_vektor_pickup_state()
		_refresh_hud()
		return
	weapon.suppress_next_reload_input()
	player.velocity = Vector2.ZERO
	health.restore_full()
	last_status_key = &"silent.status_echo"

	var next_snapshot := _build_checkpoint_snapshot(
		echo_node.checkpoint_id, echo_node.get_respawn_position()
	)
	if not SaveManager.commit_checkpoint(AppState.active_slot_id, LEVEL_ID, next_snapshot):
		_show_save_indicator(&"test.local_save_failed", false)
		return

	checkpoint_snapshot = next_snapshot
	pending_encounter_rewards.clear()
	for encounter: EncounterController in encounters:
		encounter.mark_checkpoint_state_committed()
	current_checkpoint_id = echo_node.checkpoint_id
	current_checkpoint_position = echo_node.get_respawn_position()
	_set_active_echo_node(current_checkpoint_id)
	_show_save_indicator(&"test.echo_synchronized", true)
	_refresh_hud()


func _build_checkpoint_snapshot(checkpoint_id: StringName, respawn_position: Vector2) -> Dictionary:
	return {
		"checkpoint_id": String(checkpoint_id),
		"position_x": respawn_position.x,
		"position_y": respawn_position.y,
		"current_health": health.current_health,
		"maximum_health": health.maximum_health,
		"weapon_id": String(weapon.get_active_weapon_id()),
		"magazine_ammo": weapon.magazine_ammo,
		"weapon_state": weapon.capture_weapon_state(),
		"score_snapshot": section_score,
		"section_state_version": 1,
		SECTION_STATE_KEY: checkpoint_state_registry.capture_snapshot(),
	}


func _get_snapshot_position(snapshot: Dictionary) -> Vector2:
	return Vector2(
		float(snapshot.get("position_x", spawn_point.global_position.x)),
		float(snapshot.get("position_y", spawn_point.global_position.y))
	)


func _get_saved_section_state() -> Dictionary:
	var state_variant = checkpoint_snapshot.get(SECTION_STATE_KEY, {})
	if state_variant is Dictionary:
		return state_variant as Dictionary
	return {}


func _apply_checkpoint_snapshot(is_respawn: bool) -> void:
	awaiting_respawn = false
	death_prompt_timer = 0.0
	death_overlay.visible = false
	respawn_prompt.visible = false
	completion_active = false
	completion_overlay.visible = false
	player.set_process_input(true)
	player.set_physics_process(true)
	_reset_transient_objects()
	pending_encounter_rewards.clear()
	section_score = int(checkpoint_snapshot.get("score_snapshot", 0))
	checkpoint_state_registry.restore_snapshot(_get_saved_section_state())
	_migrate_legacy_vektor_unlock_if_needed()
	_refresh_terminal_state()

	var respawn_position := _get_snapshot_position(checkpoint_snapshot)
	current_checkpoint_position = respawn_position
	if is_respawn:
		player.respawn_at(respawn_position)
	else:
		player.reset_to(respawn_position)

	var saved_health := float(checkpoint_snapshot.get("current_health", health.maximum_health))
	health.set_health(saved_health)
	weapon.configure_unlocked_weapons(ProgressionManager.get_unlocked_weapons())
	var weapon_state_variant = checkpoint_snapshot.get("weapon_state", checkpoint_snapshot)
	if weapon_state_variant is Dictionary:
		weapon.restore_weapon_state(weapon_state_variant as Dictionary)
	else:
		weapon.restore_weapon_state(checkpoint_snapshot)
	_refresh_vektor_pickup_state()
	player_camera.reset_to_target()
	last_status_key = &"silent.status_checkpoint"
	_refresh_hud()


func _migrate_legacy_vektor_unlock_if_needed() -> void:
	if not relay_yard_encounter.is_completed:
		return
	if ProgressionManager.is_weapon_unlocked(VEKTOR_WEAPON_ID):
		return
	ProgressionManager.unlock_weapon(VEKTOR_WEAPON_ID)


func _reload_checkpoint(is_respawn: bool) -> void:
	if checkpoint_snapshot.is_empty():
		checkpoint_snapshot = _build_checkpoint_snapshot(
			START_CHECKPOINT_ID, spawn_point.global_position
		)
		current_checkpoint_id = START_CHECKPOINT_ID
	_apply_checkpoint_snapshot(is_respawn)
	_set_active_echo_node(current_checkpoint_id)
	_show_save_indicator(&"test.checkpoint_restored", true)


func _reset_transient_objects() -> void:
	for projectile in projectiles.get_children():
		projectile.queue_free()
	for projectile in enemy_projectiles.get_children():
		projectile.queue_free()


func _set_active_echo_node(checkpoint_id: StringName) -> void:
	for echo_node in echo_nodes:
		echo_node.set_synchronized(echo_node.checkpoint_id == checkpoint_id)


func _show_save_indicator(message_key: StringName, success: bool) -> void:
	save_indicator.text = LocalizationManager.text(message_key)
	save_indicator.add_theme_color_override(
		"font_color", Color(0.53, 1.0, 0.91, 1.0) if success else Color(1.0, 0.42, 0.38, 1.0)
	)
	save_indicator.visible = true
	save_indicator_timer = SAVE_INDICATOR_DURATION


func _on_checkpoint_shard_collected(_shard: CheckpointShard, point_value: int) -> void:
	section_score += point_value
	last_status_key = &"silent.status_shard"
	_refresh_hud()


func _on_checkpoint_toggle_state_changed(
	checkpoint_toggle: CheckpointToggle, _is_active: bool
) -> void:
	weapon.suppress_next_reload_input()
	if checkpoint_toggle.get_checkpoint_state_id() == BRIDGE_TERMINAL_ID:
		objective_key = &"silent.objective_b_cross"
		last_status_key = &"silent.status_bridge"
	elif checkpoint_toggle.get_checkpoint_state_id() == MAIN_RELAY_ID:
		objective_key = &"silent.objective_exit"
		last_status_key = &"silent.status_relay"
	_refresh_terminal_state()
	_refresh_hud()


func _on_encounter_started(encounter: EncounterController) -> void:
	if encounter == relay_yard_encounter:
		objective_key = &"silent.objective_b_fight"
		last_status_key = &"silent.status_encounter_started"
	elif encounter == antenna_bridge_encounter:
		if current_section_key == &"silent.section_c":
			objective_key = &"silent.objective_c_fight"
		last_status_key = &"silent.status_kite_started"
	_refresh_hud()


func _on_encounter_completed(encounter: EncounterController) -> void:
	var encounter_id: String = String(encounter.get_checkpoint_state_id())
	if not pending_encounter_rewards.has(encounter_id):
		var reward: int = encounter.get_score_reward()
		pending_encounter_rewards[encounter_id] = reward
		section_score += reward

	if encounter == relay_yard_encounter:
		objective_key = (
			&"silent.objective_b_echo"
			if ProgressionManager.is_weapon_unlocked(VEKTOR_WEAPON_ID)
			else &"silent.objective_b_weapon"
		)
		last_status_key = &"silent.status_encounter_complete"
		_place_vektor_pickup_at_encounter_reward(encounter)
		_refresh_vektor_pickup_state()
	elif encounter == antenna_bridge_encounter:
		if current_section_key == &"silent.section_c":
			objective_key = &"silent.objective_c_clear"
		last_status_key = &"silent.status_kite_complete"
	_refresh_hud()


func _on_encounter_reset(encounter: EncounterController) -> void:
	var encounter_id: String = String(encounter.get_checkpoint_state_id())
	if pending_encounter_rewards.has(encounter_id):
		var reward: int = int(pending_encounter_rewards.get(encounter_id, 0))
		section_score = maxi(section_score - reward, 0)
		pending_encounter_rewards.erase(encounter_id)

	if encounter == relay_yard_encounter:
		objective_key = (
			&"silent.objective_b_cross" if bridge_terminal.is_active else &"silent.objective_b"
		)
		last_status_key = &"silent.status_encounter_reset"
		_refresh_vektor_pickup_state()
	elif encounter == antenna_bridge_encounter:
		if current_section_key == &"silent.section_c":
			objective_key = &"silent.objective_c"
		last_status_key = &"silent.status_kite_reset"
	_refresh_hud()


func _refresh_vektor_pickup_state() -> void:
	if vektor_pickup == null or relay_yard_encounter == null:
		return
	var should_offer: bool = (
		relay_yard_encounter.is_completed
		and not ProgressionManager.is_weapon_unlocked(VEKTOR_WEAPON_ID)
	)
	if ProgressionManager.is_weapon_unlocked(VEKTOR_WEAPON_ID):
		vektor_pickup.mark_collected()
	else:
		if should_offer:
			_place_vektor_pickup_at_encounter_reward(relay_yard_encounter)
		vektor_pickup.set_available(should_offer)


func _place_vektor_pickup_at_encounter_reward(encounter: EncounterController) -> void:
	if vektor_pickup == null or encounter == null:
		return
	vektor_pickup.global_position = encounter.get_reward_drop_position() + VEKTOR_DROP_OFFSET


func _on_weapon_pickup_collected(_pickup: WeaponPickup, weapon_id: StringName) -> void:
	if weapon_id != VEKTOR_WEAPON_ID:
		return
	var saved := ProgressionManager.unlock_weapon(weapon_id)
	weapon.configure_unlocked_weapons(ProgressionManager.get_unlocked_weapons())
	weapon.unlock_weapon(weapon_id, true)
	objective_key = &"silent.objective_b_echo"
	last_status_key = &"silent.status_vektor_unlocked"
	_show_weapon_notice()
	if not saved:
		_show_save_indicator(&"test.local_save_failed", false)
	_refresh_hud()


func _show_weapon_notice() -> void:
	_update_weapon_notice_text()
	weapon_notice.visible = true
	weapon_notice_timer = WEAPON_NOTICE_DURATION


func _update_weapon_notice_text() -> void:
	weapon_notice.text = LocalizationManager.text(
		&"silent.vektor_notice_gamepad"
		if InputDeviceManager.active_device == &"gamepad"
		else &"silent.vektor_notice_keyboard"
	)


func _on_weapon_state_changed(_active_slot: int, _weapon_id: StringName) -> void:
	last_status_key = &"silent.status_weapon_switched"
	_refresh_hud()


func _on_weapon_ammo_changed(_current: int, _maximum: int) -> void:
	_refresh_hud()


func _on_weapon_reserve_changed(_current: int, _maximum: int) -> void:
	_refresh_hud()


func _on_weapon_reload_changed(_is_reloading: bool) -> void:
	_refresh_hud()



func _on_health_changed(_current_health: float, _maximum_health: float) -> void:
	_refresh_hud()


func _on_player_damaged(_packet: DamagePacket, _final_amount: float) -> void:
	last_status_key = &"silent.status_damaged"
	_refresh_hud()


func _on_player_died(_packet: DamagePacket) -> void:
	death_count += 1
	awaiting_respawn = true
	death_prompt_timer = DEATH_PROMPT_DELAY
	death_count_label.text = LocalizationManager.format_text(&"test.deaths", [death_count])
	respawn_prompt.visible = false
	death_overlay.visible = true


func _apply_fall_penalty() -> void:
	var packet := DamagePacket.create(
		25.0,
		DamagePacket.DamageType.HAZARD,
		0.0,
		self,
		Vector2.UP,
		&"silent_relay_fall",
		DamagePacket.Faction.NEUTRAL
	)
	packet.knockback = Vector2.ZERO
	player.receive_damage(packet)
	if not player.is_dead:
		var remaining_health := health.current_health
		var transient_weapon_state := weapon.capture_weapon_state()
		for projectile in enemy_projectiles.get_children():
			projectile.queue_free()
		relay_yard_encounter.abort_active_encounter()
		player.reset_to(current_checkpoint_position)
		weapon.configure_unlocked_weapons(ProgressionManager.get_unlocked_weapons())
		weapon.restore_weapon_state(transient_weapon_state)
		health.set_health(remaining_health)
		player_camera.reset_to_target()
		last_status_key = &"silent.status_fall"


func _on_active_device_changed(device_name: StringName) -> void:
	for echo_node in echo_nodes:
		echo_node.refresh_prompt_for_device(device_name)
	for checkpoint_toggle in checkpoint_toggles:
		checkpoint_toggle.refresh_prompt_for_device(device_name)
	device_label.text = LocalizationManager.text(
		&"test.device_gamepad" if device_name == &"gamepad" else &"test.device_keyboard"
	)
	if weapon_notice.visible:
		_update_weapon_notice_text()
	_refresh_hud()


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _apply_language() -> void:
	title_label.text = LocalizationManager.text(&"silent.title")
	death_title_label.text = LocalizationManager.text(&"test.system_failure")
	death_count_label.text = LocalizationManager.format_text(&"test.deaths", [death_count])
	respawn_prompt.text = LocalizationManager.text(&"test.respawn")
	completion_title_label.text = LocalizationManager.text(&"silent.complete_title")
	completion_body_label.text = LocalizationManager.text(&"silent.complete_body")
	completion_button.text = LocalizationManager.text(&"silent.complete_back")
	_on_active_device_changed(InputDeviceManager.active_device)
	if weapon_notice.visible:
		_update_weapon_notice_text()
	_refresh_hud()
	_refresh_terminal_state()
	_refresh_world_section_labels()


func _refresh_world_section_labels() -> void:
	for key_variant in section_world_labels:
		var label_variant = section_world_labels[key_variant]
		if label_variant is Label:
			var label := label_variant as Label
			label.text = LocalizationManager.text(StringName(String(key_variant)))


func _on_section_entered(
	body: Node2D, section_key: StringName, new_objective_key: StringName
) -> void:
	if not (body is PlayerController):
		return
	current_section_key = section_key
	objective_key = new_objective_key
	if section_key == &"silent.section_c":
		if antenna_bridge_encounter.is_completed:
			objective_key = &"silent.objective_c_clear"
		elif antenna_bridge_encounter.is_active:
			objective_key = &"silent.objective_c_fight"
	last_status_key = &"silent.status_section"
	_refresh_hud()


func _on_exit_entered(body: Node2D) -> void:
	if not (body is PlayerController) or completion_active:
		return
	if not main_relay_terminal.is_active:
		last_status_key = &"silent.exit_locked"
		objective_key = &"silent.objective_f"
		_refresh_hud()
		return
	_show_completion()


func _show_completion() -> void:
	completion_active = true
	completion_exit_requested = false
	completion_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	completion_overlay.visible = true
	completion_button.disabled = false
	completion_button.process_mode = Node.PROCESS_MODE_ALWAYS
	completion_button.call_deferred("grab_focus")
	player.velocity = Vector2.ZERO
	# Stop PlayerController from consuming physical gamepad A as a jump before
	# this level controller can use the same press as result-screen confirmation.
	player.set_process_input(false)
	player.set_physics_process(false)
	AppState.set_state(AppState.GameState.RESULT)


func _on_completion_button_pressed() -> void:
	_request_completion_exit()


func _request_completion_exit() -> void:
	if not completion_active or completion_exit_requested:
		return
	completion_exit_requested = true
	completion_active = false
	completion_button.disabled = true
	get_tree().paused = false
	SceneRouter.call_deferred("show_main_menu")


func _refresh_terminal_state() -> void:
	if bridge_collision != null:
		bridge_collision.set_deferred("disabled", not bridge_terminal.is_active)
	if bridge_visual != null:
		bridge_visual.color = BRIDGE_ON_COLOR if bridge_terminal.is_active else BRIDGE_OFF_COLOR
	if bridge_edge != null:
		bridge_edge.default_color = (
			FLOOR_EDGE_COLOR if bridge_terminal.is_active else Color(0.40, 0.42, 0.52, 0.55)
		)
	if bridge_status_label != null:
		bridge_status_label.text = LocalizationManager.text(
			&"silent.bridge_on" if bridge_terminal.is_active else &"silent.bridge_off"
		)
	if exit_status_label != null:
		exit_status_label.text = LocalizationManager.text(
			&"silent.exit_ready" if main_relay_terminal.is_active else &"silent.exit_locked"
		)


func _build_blockout_geometry() -> void:
	if world_geometry.get_child_count() > 0:
		return

	_add_background_bands()
	_add_solid(
		"LeftBoundary", Vector2(-16.0, 360.0), Vector2(32.0, 720.0), FLOOR_COLOR, FLOOR_EDGE_COLOR
	)
	_add_solid(
		"RightBoundary",
		Vector2(WORLD_SIZE.x + 16.0, 360.0),
		Vector2(32.0, 720.0),
		FLOOR_COLOR,
		FLOOR_EDGE_COLOR
	)

	# L1-A Landing Pad: three safe obstacles teach the strengthened single jump.
	_add_floor_segment("A_Floor", 0.0, 2050.0, 670.0)
	_add_solid(
		"A_Step01", Vector2(560.0, 615.0), Vector2(150.0, 70.0), PLATFORM_COLOR, PLATFORM_EDGE_COLOR
	)
	_add_solid(
		"A_Step02",
		Vector2(980.0, 585.0),
		Vector2(170.0, 130.0),
		PLATFORM_COLOR,
		PLATFORM_EDGE_COLOR
	)
	_add_one_way_platform("A_Platform03", Vector2(1450.0, 500.0), 210.0)
	_add_one_way_platform("A_Platform04", Vector2(1790.0, 430.0), 180.0)

	# L1-B Relay Yard: terminal, disabled bridge and broad combat placeholder floor.
	_add_floor_segment("B_FloorLeft", 2050.0, 2920.0, 670.0)
	_add_floor_segment("B_FloorRight", 3500.0, 4500.0, 670.0)
	_add_solid(
		"B_TerminalDeck",
		Vector2(2460.0, 595.0),
		Vector2(260.0, 50.0),
		PLATFORM_COLOR,
		PLATFORM_EDGE_COLOR
	)
	_add_bridge(Vector2(3210.0, 610.0), Vector2(560.0, 20.0))
	_add_low_cover("B_LowCover01", Vector2(3740.0, 605.0), Vector2(110.0, 70.0))
	_add_low_cover("B_LowCover02", Vector2(4090.0, 605.0), Vector2(110.0, 70.0))

	# L1-C Antenna Bridge: safe shard arcs and a high optional maintenance ledge.
	_add_floor_segment("C_FloorStart", 4500.0, 4900.0, 670.0)
	_add_floor_segment("C_FloorEnd", 6320.0, 6750.0, 670.0)
	_add_one_way_platform("C_Bridge01", Vector2(5050.0, 570.0), 240.0)
	_add_one_way_platform("C_Bridge02", Vector2(5400.0, 500.0), 230.0)
	_add_one_way_platform("C_Bridge03", Vector2(5750.0, 440.0), 220.0)
	_add_one_way_platform("C_Bridge04", Vector2(6100.0, 520.0), 230.0)
	_add_one_way_platform("C_SecretLedge", Vector2(5660.0, 285.0), 260.0)

	# L1-D Service Trench: low cover and visible static hazard placeholders.
	_add_floor_segment("D_Floor", 6750.0, 9050.0, 670.0)
	_add_low_cover("D_Cover01", Vector2(7200.0, 605.0), Vector2(120.0, 70.0))
	_add_low_cover("D_Cover02", Vector2(7600.0, 605.0), Vector2(120.0, 70.0))
	_add_damage_zone("D_Hazard01", Vector2(7940.0, 632.0), Vector2(150.0, 12.0))
	_add_one_way_platform("D_Bypass01", Vector2(7935.0, 505.0), 230.0)
	_add_damage_zone("D_Hazard02", Vector2(8420.0, 632.0), Vector2(150.0, 12.0))
	_add_one_way_platform("D_Bypass02", Vector2(8415.0, 470.0), 230.0)
	_add_solid(
		"D_EndStep",
		Vector2(8840.0, 585.0),
		Vector2(180.0, 130.0),
		PLATFORM_COLOR,
		PLATFORM_EDGE_COLOR
	)

	# L1-E Signal Spine: a longer traversal chain with one double-jump route.
	_add_floor_segment("E_FloorStart", 9050.0, 9500.0, 670.0)
	_add_floor_segment("E_FloorEnd", 11220.0, 11700.0, 670.0)
	_add_one_way_platform("E_Platform01", Vector2(9660.0, 555.0), 220.0)
	_add_one_way_platform("E_Platform02", Vector2(10020.0, 465.0), 220.0)
	_add_one_way_platform("E_Platform03", Vector2(10440.0, 365.0), 240.0)
	_add_one_way_platform("E_Platform04", Vector2(10870.0, 480.0), 230.0)
	_add_one_way_platform("E_Platform05", Vector2(11170.0, 575.0), 200.0)
	_add_solid(
		"E_SpineTower",
		Vector2(10390.0, 595.0),
		Vector2(140.0, 150.0),
		PLATFORM_COLOR,
		PLATFORM_EDGE_COLOR
	)

	# L1-F Relay Chamber: final terminal and greybox exit.
	_add_floor_segment("F_Floor", 11700.0, WORLD_SIZE.x, 670.0)
	_add_solid(
		"F_EntryStep",
		Vector2(12040.0, 600.0),
		Vector2(200.0, 100.0),
		PLATFORM_COLOR,
		PLATFORM_EDGE_COLOR
	)
	_add_one_way_platform("F_UpperDeck", Vector2(12600.0, 470.0), 360.0)
	_add_solid(
		"F_RelayBase",
		Vector2(13130.0, 560.0),
		Vector2(360.0, 220.0),
		PLATFORM_COLOR,
		PLATFORM_EDGE_COLOR
	)
	_add_exit_area(Vector2(13830.0, 580.0), Vector2(170.0, 160.0))

	_add_section_trigger(1950.0, &"silent.section_b", &"silent.objective_b")
	_add_section_trigger(4450.0, &"silent.section_c", &"silent.objective_c")
	_add_section_trigger(6700.0, &"silent.section_d", &"silent.objective_d")
	_add_section_trigger(9000.0, &"silent.section_e", &"silent.objective_e")
	_add_section_trigger(11650.0, &"silent.section_f", &"silent.objective_f")

	for x in range(0, int(WORLD_SIZE.x) + 1, 640):
		_add_grid_line(Vector2(float(x), 0.0), Vector2(float(x), WORLD_SIZE.y))
	for y in range(0, 721, 120):
		_add_grid_line(Vector2(0.0, float(y)), Vector2(WORLD_SIZE.x, float(y)))


func _add_background_bands() -> void:
	var bands := [
		[0.0, 2050.0, Color(0.025, 0.050, 0.085, 1.0), &"silent.section_a"],
		[2050.0, 4500.0, Color(0.035, 0.060, 0.090, 1.0), &"silent.section_b"],
		[4500.0, 6750.0, Color(0.030, 0.055, 0.095, 1.0), &"silent.section_c"],
		[6750.0, 9050.0, Color(0.040, 0.050, 0.075, 1.0), &"silent.section_d"],
		[9050.0, 11700.0, Color(0.030, 0.045, 0.085, 1.0), &"silent.section_e"],
		[11700.0, WORLD_SIZE.x, Color(0.045, 0.040, 0.085, 1.0), &"silent.section_f"],
	]
	for index in range(bands.size()):
		var band: Array = bands[index]
		var start_x := float(band[0])
		var end_x := float(band[1])
		var color: Color = band[2]
		var key: StringName = band[3]
		var visual := Polygon2D.new()
		visual.name = "BackgroundBand%02d" % (index + 1)
		visual.polygon = PackedVector2Array(
			[
				Vector2(start_x, 0.0),
				Vector2(end_x, 0.0),
				Vector2(end_x, WORLD_SIZE.y),
				Vector2(start_x, WORLD_SIZE.y),
			]
		)
		visual.color = color
		visual.z_index = -20
		world_geometry.add_child(visual)
		var section_world_label := _add_world_label(
			LocalizationManager.text(key),
			Vector2(start_x + 80.0, 175.0),
			Vector2(end_x - start_x - 160.0, 55.0),
			Color(0.53, 1.0, 0.91, 0.24),
			24
		)
		section_world_labels[key] = section_world_label


func _add_floor_segment(node_name: String, from_x: float, to_x: float, center_y: float) -> void:
	var width := to_x - from_x
	_add_solid(
		node_name,
		Vector2(from_x + width * 0.5, center_y),
		Vector2(width, 100.0),
		FLOOR_COLOR,
		FLOOR_EDGE_COLOR
	)


func _add_solid(
	node_name: String, center: Vector2, size: Vector2, fill_color: Color, edge_color: Color
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	world_geometry.add_child(body)
	_add_rectangle_collision(body, size)
	_add_rectangle_visual(body, size, fill_color, edge_color, 0)
	return body


func _add_one_way_platform(node_name: String, center: Vector2, width: float) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	world_geometry.add_child(body)
	var size := Vector2(width, 8.0)
	_add_rectangle_collision(body, size, true)
	_add_rectangle_visual(body, size, ONE_WAY_COLOR, ONE_WAY_EDGE_COLOR, 1)


func _add_low_cover(node_name: String, center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = LOW_COVER_LAYER
	body.collision_mask = 0
	body.add_to_group("low_cover")
	world_geometry.add_child(body)
	_add_rectangle_collision(body, size)
	_add_rectangle_visual(body, size, COVER_COLOR, COVER_EDGE_COLOR, 2)


func _add_damage_zone(node_name: String, center: Vector2, size: Vector2) -> void:
	var zone := DamageZone.new()
	zone.name = node_name
	zone.position = center
	zone.damage_amount = 12.0
	zone.damage_interval = 0.80
	zone.source_id = StringName("silent_%s" % node_name.to_lower())
	zone.collision_layer = 1 << 8
	zone.collision_mask = 1 << 3
	zone.monitoring = true
	zone.monitorable = false
	world_geometry.add_child(zone)
	_add_rectangle_collision(zone, size)
	_add_rectangle_visual(zone, size, HAZARD_COLOR, HAZARD_EDGE_COLOR, 3)


func _add_bridge(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "PoweredBridge"
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	world_geometry.add_child(body)

	var shape := RectangleShape2D.new()
	shape.size = size
	bridge_collision = CollisionShape2D.new()
	bridge_collision.shape = shape
	body.add_child(bridge_collision)

	var half_size := size * 0.5
	bridge_visual = Polygon2D.new()
	bridge_visual.polygon = PackedVector2Array(
		[
			Vector2(-half_size.x, -half_size.y),
			Vector2(half_size.x, -half_size.y),
			Vector2(half_size.x, half_size.y),
			Vector2(-half_size.x, half_size.y),
		]
	)
	body.add_child(bridge_visual)
	bridge_edge = Line2D.new()
	bridge_edge.points = PackedVector2Array(
		[
			Vector2(-half_size.x, -half_size.y),
			Vector2(half_size.x, -half_size.y),
		]
	)
	bridge_edge.width = 3.0
	body.add_child(bridge_edge)
	bridge_status_label = _add_world_label(
		"", center + Vector2(-180.0, -78.0), Vector2(360.0, 42.0), Color(0.72, 0.76, 0.90, 1.0), 12
	)


func _add_section_trigger(
	x_position: float, section_key: StringName, new_objective_key: StringName
) -> void:
	var trigger := Area2D.new()
	trigger.name = "SectionTrigger_%s" % String(section_key).get_slice(".", 1)
	trigger.position = Vector2(x_position, 360.0)
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	trigger.monitoring = true
	trigger.monitorable = false
	world_geometry.add_child(trigger)
	_add_rectangle_collision(trigger, Vector2(80.0, 720.0))
	trigger.body_entered.connect(_on_section_entered.bind(section_key, new_objective_key))


func _add_exit_area(center: Vector2, size: Vector2) -> void:
	var exit_area := Area2D.new()
	exit_area.name = "BlockoutExit"
	exit_area.position = center
	exit_area.collision_layer = 0
	exit_area.collision_mask = 2
	exit_area.monitoring = true
	exit_area.monitorable = false
	world_geometry.add_child(exit_area)
	_add_rectangle_collision(exit_area, size)
	_add_rectangle_visual(
		exit_area, size, Color(0.20, 0.48, 0.54, 0.35), Color(0.53, 1.0, 0.91, 0.95), 4
	)
	exit_area.body_entered.connect(_on_exit_entered)
	exit_status_label = _add_world_label(
		"", center + Vector2(-150.0, -135.0), Vector2(300.0, 60.0), Color(0.53, 1.0, 0.91, 1.0), 13
	)


func _add_rectangle_collision(
	parent: Node2D, size: Vector2, one_way: bool = false
) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = one_way
	if one_way:
		collision.one_way_collision_margin = 8.0
	parent.add_child(collision)
	return collision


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


func _add_world_label(
	text_value: String, position_value: Vector2, size: Vector2, color: Color, font_size: int
) -> Label:
	var label := Label.new()
	label.position = position_value
	label.size = size
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.z_index = 8
	world_geometry.add_child(label)
	return label


func _add_grid_line(from: Vector2, to: Vector2) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 1.0
	line.default_color = Color(0.10, 0.13, 0.21, 0.32)
	line.z_index = -5
	world_geometry.add_child(line)


func _is_gamepad_face_button(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return (
			joy_event.pressed
			and joy_event.button_index >= 0
			and joy_event.button_index <= 3
		)
	return false
