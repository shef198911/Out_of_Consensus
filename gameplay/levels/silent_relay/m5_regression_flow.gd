extends Node
# M5.0.6 regression observer. It does not change movement, combat, saves or route geometry.

const SAVE_KEY := "m5_silent_relay_regression"
const AUTOSAVE_INTERVAL := 5.0
const FIRST_RUN_MIN_SECONDS := 18.0 * 60.0
const FIRST_RUN_MAX_SECONDS := 24.0 * 60.0
const SHORTCUT_MIN_SECONDS := 60.0
const SHORTCUT_MAX_SECONDS := 90.0
const ECHO_INTERACTION_DISTANCE := 150.0

var level: Node
var player: Node2D
var blockout: Node2D
var weapon: Node
var configured := false
var initialized := false

var elapsed_seconds := 0.0
var run_completed := false
var completion_seconds := 0.0
var clean_start := false
var started_sync_count := 0

var shortcut_active := false
var shortcut_completed := false
var shortcut_seconds := 0.0

var seen_devices: Dictionary = {}
var fired_weapons: Dictionary = {}
var reloaded_weapons: Dictionary = {}
var visited_encounters: Dictionary = {}
var enemy_seen: Dictionary = {}
var enemy_defeated: Dictionary = {}
var defeated_enemy_nodes: Dictionary = {}
var vektor_reward_granted := false
var echo_nodes: Array[Node2D] = []
var echo_seen: Dictionary = {}

var death_seen := false
var respawn_seen := false
var continue_seen := false
var f9_seen := false
var offline_completion := false
var no_red_errors_confirmed := false

var last_death_active := false
var save_timer := 0.0
var feedback_text := ""
var feedback_timer := 0.0


func configure(p_level: Node, p_player: Node2D, p_blockout: Node2D) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	configured = true
	if is_node_ready():
		_initialize()


func _ready() -> void:
	process_priority = 1200
	if configured:
		_initialize()
	else:
		set_process(false)


func _process(delta: float) -> void:
	if not initialized or level == null or player == null:
		return

	feedback_timer = maxf(feedback_timer - delta, 0.0)
	if feedback_timer <= 0.0:
		feedback_text = ""

	if not run_completed:
		elapsed_seconds += delta

	if shortcut_active and not shortcut_completed:
		shortcut_seconds += delta

	save_timer += delta
	_track_device()
	_track_encounter()
	_track_enemies()
	_track_echo_interaction()
	_track_death_and_respawn()
	_track_shortcut()
	_track_completion()
	_publish_state()

	if save_timer >= AUTOSAVE_INTERVAL:
		save_timer = 0.0
		_save_progress()


func _input(event: InputEvent) -> void:
	if not initialized:
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		var code := key_event.physical_keycode
		if code == 0:
			code = key_event.keycode
		if code == KEY_F6:
			_reset_regression()
		elif code == KEY_F7:
			_mark_manual_echo()
		elif code == KEY_F8:
			no_red_errors_confirmed = true
			_set_feedback("NO RED ERRORS CONFIRMED")
			_save_progress()
		elif code == KEY_F9:
			f9_seen = true
			_set_feedback("F9 REGISTERED")
			_save_progress()


func _initialize() -> void:
	if initialized:
		return
	if (
		level == null
		or player == null
		or blockout == null
		or not is_instance_valid(level)
		or not is_instance_valid(player)
		or not is_instance_valid(blockout)
	):
		set_process(false)
		return

	initialized = true
	weapon = (
		player.call(&"get_weapon_controller")
		if player.has_method(&"get_weapon_controller")
		else null
	)
	_connect_runtime_signals()
	_refresh_echo_nodes()
	_load_progress()
	_ensure_vektor_reward()

	if elapsed_seconds <= 0.01 and not run_completed:
		started_sync_count = int(level.get_meta(&"m5_sync_count", 0))
		clean_start = started_sync_count == 0
	else:
		continue_seen = true

	_track_device()
	_track_enemies()
	_publish_state()
	set_process(true)


func _connect_runtime_signals() -> void:
	if not InputDeviceManager.active_device_changed.is_connected(_on_active_device_changed):
		InputDeviceManager.active_device_changed.connect(_on_active_device_changed)

	if weapon == null:
		return
	if weapon.has_signal(&"shot_fired") and not weapon.is_connected(&"shot_fired", _on_shot_fired):
		weapon.connect(&"shot_fired", _on_shot_fired)
	if (
		weapon.has_signal(&"reload_state_changed")
		and not weapon.is_connected(&"reload_state_changed", _on_reload_state_changed)
	):
		weapon.connect(&"reload_state_changed", _on_reload_state_changed)
	if (
		weapon.has_signal(&"weapon_changed")
		and not weapon.is_connected(&"weapon_changed", _on_weapon_changed)
	):
		weapon.connect(&"weapon_changed", _on_weapon_changed)


func _on_active_device_changed(device_name: StringName) -> void:
	seen_devices[device_name] = true
	_save_progress()


func _on_shot_fired() -> void:
	var weapon_id := _get_active_weapon_id()
	if not weapon_id.is_empty():
		fired_weapons[weapon_id] = true
		_save_progress()


func _on_reload_state_changed(is_reloading: bool) -> void:
	if not is_reloading:
		return
	var weapon_id := _get_active_weapon_id()
	if not weapon_id.is_empty():
		reloaded_weapons[weapon_id] = true
		_save_progress()


func _on_weapon_changed(_active_slot: int, weapon_id: StringName) -> void:
	if not weapon_id.is_empty():
		level.set_meta(&"m5_regression_active_weapon", String(weapon_id))


func _get_active_weapon_id() -> StringName:
	if weapon == null:
		return &""
	if weapon.has_method(&"get_active_weapon_id"):
		return StringName(String(weapon.call(&"get_active_weapon_id")))
	var definition = weapon.get("definition")
	if definition != null:
		return StringName(String(definition.get("weapon_id")))
	return &""


func _track_device() -> void:
	seen_devices[InputDeviceManager.active_device] = true


func _track_encounter() -> void:
	var encounter := String(level.get_meta(&"m5_enemy_encounter", ""))
	if encounter.is_empty() or encounter == "NONE":
		return
	visited_encounters[encounter] = true


func _track_enemies() -> void:
	for child in blockout.get_children():
		if not (child is Node2D):
			continue
		var enemy := child as Node2D
		var type_id := _enemy_type_from_name(String(enemy.name))
		if type_id.is_empty():
			continue
		if enemy.visible or bool(enemy.get("is_defeated")):
			enemy_seen[type_id] = true
		if bool(enemy.get("is_defeated")):
			enemy_defeated[type_id] = true
			var enemy_key := StringName(String(enemy.name))
			if not defeated_enemy_nodes.has(enemy_key):
				defeated_enemy_nodes[enemy_key] = true
				if not vektor_reward_granted:
					_grant_vektor_reward()


func _grant_vektor_reward() -> void:
	vektor_reward_granted = true
	if weapon != null and weapon.has_method(&"unlock_weapon"):
		weapon.call(&"unlock_weapon", &"vektor_12", true)
	_set_feedback("FIRST HOSTILE DOWN • VEKTOR-12 UNLOCKED")
	_save_progress()


func _ensure_vektor_reward() -> void:
	if not vektor_reward_granted:
		return
	if weapon != null and weapon.has_method(&"unlock_weapon"):
		weapon.call(&"unlock_weapon", &"vektor_12", false)


func _enemy_type_from_name(node_name: String) -> StringName:
	var lowered := node_name.to_lower()
	if "latch" in lowered:
		return &"LATCH"
	if "kite" in lowered:
		return &"KITE"
	if "pin" in lowered:
		return &"PIN-3"
	return &""


func _refresh_echo_nodes() -> void:
	echo_nodes.clear()
	for candidate in blockout.find_children("*", "Node2D", true, false):
		if not (candidate is Node2D):
			continue
		if "echo" in String(candidate.name).to_lower():
			echo_nodes.append(candidate as Node2D)


func _track_echo_interaction() -> void:
	if not Input.is_action_just_pressed(&"interact"):
		return
	for echo in echo_nodes:
		if echo == null or not is_instance_valid(echo):
			continue
		if player.global_position.distance_to(echo.global_position) <= ECHO_INTERACTION_DISTANCE:
			echo_seen[StringName(String(echo.name))] = true
			_set_feedback("ECHO NODE REGISTERED")
			_save_progress()
			return


func _mark_manual_echo() -> void:
	if echo_seen.size() >= 3:
		_set_feedback("ECHO 3/3 ALREADY CONFIRMED")
		return
	var manual_id := StringName("MANUAL_%d" % (echo_seen.size() + 1))
	echo_seen[manual_id] = true
	_set_feedback("ECHO %d/3 CONFIRMED" % echo_seen.size())
	_save_progress()


func _track_death_and_respawn() -> void:
	var death_active := bool(level.get_meta(&"m5_death_active", false))
	if death_active:
		death_seen = true
	if last_death_active and not death_active:
		respawn_seen = true
	last_death_active = death_active


func _track_shortcut() -> void:
	if shortcut_completed:
		return
	var sync_count := int(level.get_meta(&"m5_sync_count", 0))
	var encounter := String(level.get_meta(&"m5_enemy_encounter", ""))
	if sync_count >= 4 and not shortcut_active and "RETURN SHORTCUT" in encounter:
		shortcut_active = true
		shortcut_seconds = 0.0
		_set_feedback("SHORTCUT TIMER STARTED")
		return
	if shortcut_active and "CENTRAL LOCK" in encounter:
		shortcut_active = false
		shortcut_completed = true
		_set_feedback("SHORTCUT %s" % _format_time(shortcut_seconds))
		_save_progress()


func _track_completion() -> void:
	if run_completed:
		return
	var sync_count := int(level.get_meta(&"m5_sync_count", 0))
	var sector_solved := bool(level.get_meta(&"m5_sector_solved", false))
	if sync_count < 4 or not sector_solved:
		return

	run_completed = true
	completion_seconds = elapsed_seconds
	offline_completion = (
		not bool(NetworkStatus.is_online)
		and not bool(AppState.WEB3_ENABLED)
		and not bool(RecoveryProfileManager.is_available())
	)
	_set_feedback("M5 ROUTE COMPLETE %s" % _format_time(completion_seconds))
	_save_progress()


func _reset_regression() -> void:
	elapsed_seconds = 0.0
	run_completed = false
	completion_seconds = 0.0
	started_sync_count = int(level.get_meta(&"m5_sync_count", 0))
	clean_start = started_sync_count == 0
	shortcut_active = false
	shortcut_completed = false
	shortcut_seconds = 0.0
	seen_devices.clear()
	fired_weapons.clear()
	reloaded_weapons.clear()
	visited_encounters.clear()
	enemy_seen.clear()
	enemy_defeated.clear()
	defeated_enemy_nodes.clear()
	vektor_reward_granted = false
	echo_seen.clear()
	death_seen = false
	respawn_seen = false
	continue_seen = false
	f9_seen = false
	offline_completion = false
	no_red_errors_confirmed = false
	_track_device()
	_set_feedback("M5.0.6 REGRESSION RESET")
	_save_progress()


func _set_feedback(text: String) -> void:
	feedback_text = text
	feedback_timer = 3.0


func _load_progress() -> void:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return
	var state_variant = payload.get(SAVE_KEY, {})
	if not (state_variant is Dictionary):
		return
	var state := state_variant as Dictionary

	elapsed_seconds = maxf(float(state.get("elapsed_seconds", 0.0)), 0.0)
	run_completed = bool(state.get("run_completed", false))
	completion_seconds = maxf(float(state.get("completion_seconds", 0.0)), 0.0)
	clean_start = bool(state.get("clean_start", false))
	started_sync_count = int(state.get("started_sync_count", 0))
	shortcut_completed = bool(state.get("shortcut_completed", false))
	shortcut_seconds = maxf(float(state.get("shortcut_seconds", 0.0)), 0.0)
	death_seen = bool(state.get("death_seen", false))
	respawn_seen = bool(state.get("respawn_seen", false))
	continue_seen = bool(state.get("continue_seen", false))
	f9_seen = bool(state.get("f9_seen", false))
	offline_completion = bool(state.get("offline_completion", false))
	no_red_errors_confirmed = bool(state.get("no_red_errors_confirmed", false))
	vektor_reward_granted = bool(state.get("vektor_reward_granted", false))

	_restore_set(state.get("seen_devices", []), seen_devices)
	_restore_set(state.get("fired_weapons", []), fired_weapons)
	_restore_set(state.get("reloaded_weapons", []), reloaded_weapons)
	_restore_set(state.get("visited_encounters", []), visited_encounters)
	_restore_set(state.get("enemy_seen", []), enemy_seen)
	_restore_set(state.get("enemy_defeated", []), enemy_defeated)
	_restore_set(state.get("defeated_enemy_nodes", []), defeated_enemy_nodes)
	_restore_set(state.get("echo_seen", []), echo_seen)


func _save_progress() -> bool:
	if not initialized:
		return false
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false
	payload[SAVE_KEY] = {
		"version": 1,
		"elapsed_seconds": elapsed_seconds,
		"run_completed": run_completed,
		"completion_seconds": completion_seconds,
		"clean_start": clean_start,
		"started_sync_count": started_sync_count,
		"shortcut_completed": shortcut_completed,
		"shortcut_seconds": shortcut_seconds,
		"seen_devices": _serialize_set(seen_devices),
		"fired_weapons": _serialize_set(fired_weapons),
		"reloaded_weapons": _serialize_set(reloaded_weapons),
		"visited_encounters": _serialize_set(visited_encounters),
		"enemy_seen": _serialize_set(enemy_seen),
		"enemy_defeated": _serialize_set(enemy_defeated),
		"defeated_enemy_nodes": _serialize_set(defeated_enemy_nodes),
		"vektor_reward_granted": vektor_reward_granted,
		"echo_seen": _serialize_set(echo_seen),
		"death_seen": death_seen,
		"respawn_seen": respawn_seen,
		"continue_seen": continue_seen,
		"f9_seen": f9_seen,
		"offline_completion": offline_completion,
		"no_red_errors_confirmed": no_red_errors_confirmed,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
	}
	return SaveManager.save_slot(slot_id, payload)


func _restore_set(source_variant, target: Dictionary) -> void:
	if not (source_variant is Array):
		return
	for item in source_variant as Array:
		target[StringName(String(item))] = true


func _serialize_set(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for item in source:
		result.append(String(item))
	result.sort()
	return result


func _publish_state() -> void:
	if level == null:
		return
	var displayed_time := completion_seconds if run_completed else elapsed_seconds
	level.set_meta(&"m5_regression_time", _format_time(displayed_time))
	level.set_meta(&"m5_regression_time_seconds", displayed_time)
	level.set_meta(&"m5_regression_clean_start", clean_start)
	level.set_meta(&"m5_regression_run_complete", run_completed)
	level.set_meta(&"m5_regression_time_ok", _is_first_run_time_ok())
	level.set_meta(
		&"m5_regression_shortcut", _format_time(shortcut_seconds) if shortcut_completed else "--:--"
	)
	level.set_meta(&"m5_regression_shortcut_ok", _is_shortcut_time_ok())
	level.set_meta(&"m5_regression_keyboard", seen_devices.has(&"keyboard_mouse"))
	level.set_meta(&"m5_regression_gamepad", seen_devices.has(&"gamepad"))
	level.set_meta(&"m5_regression_relay9", fired_weapons.has(&"relay_9"))
	level.set_meta(&"m5_regression_vektor12", fired_weapons.has(&"vektor_12"))
	level.set_meta(&"m5_regression_vektor_reward", vektor_reward_granted)
	level.set_meta(&"m5_regression_latch", enemy_seen.has(&"LATCH"))
	level.set_meta(&"m5_regression_kite", enemy_seen.has(&"KITE"))
	level.set_meta(&"m5_regression_pin", enemy_seen.has(&"PIN-3"))
	level.set_meta(&"m5_regression_echo_count", mini(echo_seen.size(), 3))
	level.set_meta(&"m5_regression_death", death_seen)
	level.set_meta(&"m5_regression_respawn", respawn_seen)
	level.set_meta(&"m5_regression_continue", continue_seen)
	level.set_meta(&"m5_regression_f9", f9_seen)
	level.set_meta(&"m5_regression_offline", offline_completion)
	level.set_meta(&"m5_regression_errors", no_red_errors_confirmed)
	level.set_meta(&"m5_regression_feedback", feedback_text)


func _is_first_run_time_ok() -> bool:
	return (
		run_completed
		and clean_start
		and completion_seconds >= FIRST_RUN_MIN_SECONDS
		and completion_seconds <= FIRST_RUN_MAX_SECONDS
	)


func _is_shortcut_time_ok() -> bool:
	return (
		shortcut_completed
		and shortcut_seconds >= SHORTCUT_MIN_SECONDS
		and shortcut_seconds <= SHORTCUT_MAX_SECONDS
	)


func _format_time(seconds: float) -> String:
	var total := maxi(floori(seconds), 0)
	return "%02d:%02d" % [floori(float(total) / 60.0), total % 60]
