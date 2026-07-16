extends Node

const SAVE_KEY := "m5_silent_relay_m507"
const REGRESSION_SAVE_KEY := "m5_silent_relay_regression"
const INTERACTION_DISTANCE := 150.0
const HOLD_SECONDS := 2.0

const COLOR_CYAN := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_GREEN := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_ORANGE := Color(1.0, 0.62, 0.20, 1.0)
const COLOR_DIM := Color(0.34, 0.37, 0.46, 1.0)

var level: Node
var player: Node2D
var blockout: Node2D
var relay_core: Node2D
var prompt: Label

var initialized := false
var core_complete := false
var hold_progress := 0.0
var restore_sector_pending := false
var completion_requested := false


func _ready() -> void:
	process_priority = 1100
	process_physics_priority = -810
	set_process(false)
	set_physics_process(false)
	call_deferred("_initialize")


func _initialize() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	blockout = get_parent() as Node2D
	if blockout == null:
		push_error("M5.0.7.3 Relay Core controller has no blockout parent")
		return
	level = blockout.get_parent()
	if level == null:
		push_error("M5.0.7.3 Relay Core controller has no level parent")
		return
	player = level.get_node_or_null("Player") as Node2D
	relay_core = blockout.get_node_or_null("RelayCore") as Node2D
	if player == null or relay_core == null:
		push_error("M5.0.7.3 Relay Core controller could not find Player or RelayCore")
		return

	_load_progress()
	_install_prompt()
	if not core_complete:
		_invalidate_legacy_auto_completion()
	_publish_state()
	initialized = true
	set_process(true)
	set_physics_process(true)
	if core_complete:
		call_deferred("_finalize_level")


func _physics_process(delta: float) -> void:
	if not initialized or player == null or relay_core == null:
		return

	var distance := player.global_position.distance_to(relay_core.global_position)
	var near_core := distance <= INTERACTION_DISTANCE
	var stabilizer_count := int(level.get_meta(&"m507_stabilizer_count", 0))
	var sync_count := int(level.get_meta(&"m5_sync_count", 0))
	var sector_solved := bool(level.get_meta(&"m5_sector_solved", false))
	var ready := stabilizer_count >= 4 and sync_count >= 4 and sector_solved

	if core_complete:
		hold_progress = 0.0
		_set_prompt("RELAY CORE ONLINE", COLOR_GREEN, true)
		return

	if not ready:
		hold_progress = 0.0
		if stabilizer_count < 4:
			_set_prompt("LOCKED • STABILIZERS %d/4" % stabilizer_count, COLOR_ORANGE, near_core)
		elif sync_count < 4:
			_set_prompt("LOCKED • SYNC %d/4" % sync_count, COLOR_ORANGE, near_core)
		else:
			_set_prompt("LOCKED • COMPLETE SECTOR SYNC", COLOR_ORANGE, near_core)
		return

	if not near_core:
		hold_progress = 0.0
		_set_prompt("RELAY CORE READY", COLOR_CYAN, true)
		return

	if Input.is_action_pressed(&"interact"):
		if Input.is_action_just_pressed(&"interact"):
			_suppress_shared_gamepad_reload()
		hold_progress = minf(hold_progress + delta, HOLD_SECONDS)
		var percent := roundi((hold_progress / HOLD_SECONDS) * 100.0)
		_set_prompt("HOLD F / Y • RESTART CORE • %d%%" % percent, COLOR_CYAN, true)
		if hold_progress >= HOLD_SECONDS:
			_complete_core_restart()
	else:
		hold_progress = 0.0
		_set_prompt("HOLD F / Y • RESTART RELAY CORE", COLOR_CYAN, true)


func _process(_delta: float) -> void:
	if not initialized or core_complete or level == null:
		return

	_reset_loaded_regression_if_needed()

	# M5.0.6 completed automatically after SYNC 4/4 + SECTOR. For M5.0.7.3
	# the regression observer must see SECTOR as incomplete until the player
	# physically restarts Relay Core. Restore the HUD-facing value after the
	# process frame, so the exploration HUD still shows the real puzzle state.
	if bool(level.get_meta(&"m5_sector_solved", false)) and not restore_sector_pending:
		restore_sector_pending = true
		level.set_meta(&"m5_sector_solved", false)
		call_deferred("_restore_sector_meta")


func _restore_sector_meta() -> void:
	restore_sector_pending = false
	if level != null and not core_complete:
		level.set_meta(&"m5_sector_solved", true)


func _install_prompt() -> void:
	prompt = relay_core.get_node_or_null("M507RelayCorePrompt") as Label
	if prompt != null:
		return
	prompt = Label.new()
	prompt.name = "M507RelayCorePrompt"
	prompt.position = Vector2(-230.0, 42.0)
	prompt.size = Vector2(460.0, 48.0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.z_index = 15
	prompt.add_theme_font_size_override("font_size", 11)
	prompt.add_theme_color_override("font_color", COLOR_DIM)
	relay_core.add_child(prompt)


func _set_prompt(text_value: String, color: Color, is_visible: bool) -> void:
	if prompt == null:
		return
	prompt.text = text_value
	prompt.visible = is_visible
	prompt.add_theme_color_override("font_color", color)


func _complete_core_restart() -> void:
	if core_complete:
		return
	core_complete = true
	hold_progress = 0.0
	if not _save_progress():
		core_complete = false
		_set_prompt("RELAY CORE SAVE FAILED", COLOR_ORANGE, true)
		return

	level.set_meta(&"m5_sector_solved", true)
	_publish_state()
	_set_prompt("RELAY CORE ONLINE", COLOR_GREEN, true)
	call_deferred("_finalize_level")


func _load_progress() -> void:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return
	var state_variant = payload.get(SAVE_KEY, {})
	if state_variant is Dictionary:
		core_complete = bool((state_variant as Dictionary).get("core_complete", false))


func _save_progress() -> bool:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false

	var state: Dictionary = {}
	var state_variant = payload.get(SAVE_KEY, {})
	if state_variant is Dictionary:
		state = (state_variant as Dictionary).duplicate(true)
	state["version"] = 1
	state["core_complete"] = core_complete
	state["updated_at_utc"] = Time.get_datetime_string_from_system(true)
	payload[SAVE_KEY] = state
	return SaveManager.save_slot(slot_id, payload)


func _publish_state() -> void:
	if level == null:
		return
	level.set_meta(&"m507_relay_core_complete", core_complete)
	level.set_meta(&"m507_relay_core_ready", not core_complete)


func _invalidate_legacy_auto_completion() -> void:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return
	var regression_variant = payload.get(REGRESSION_SAVE_KEY, {})
	if not (regression_variant is Dictionary):
		return
	var regression_state := (regression_variant as Dictionary).duplicate(true)
	if not bool(regression_state.get("run_completed", false)):
		return
	regression_state["run_completed"] = false
	regression_state["completion_seconds"] = 0.0
	regression_state["offline_completion"] = false
	regression_state["updated_at_utc"] = Time.get_datetime_string_from_system(true)
	payload[REGRESSION_SAVE_KEY] = regression_state
	SaveManager.save_slot(slot_id, payload)


func _reset_loaded_regression_if_needed() -> void:
	var regression := level.get_node_or_null("M506RegressionFlow")
	if regression == null:
		return
	if bool(regression.get("run_completed")):
		regression.set("run_completed", false)
		regression.set("completion_seconds", 0.0)
		regression.set("offline_completion", false)


func _suppress_shared_gamepad_reload() -> void:
	if player == null or not player.has_method(&"get_weapon_controller"):
		return
	var weapon = player.call(&"get_weapon_controller")
	if weapon != null and weapon.has_method(&"suppress_next_reload_input"):
		weapon.call(&"suppress_next_reload_input")

func _finalize_level() -> void:
	if completion_requested or level == null or not is_instance_valid(level):
		return
	completion_requested = true
	_force_regression_completion()
	await get_tree().process_frame
	if level.has_method(&"_show_completion"):
		level.call(&"_show_completion")
	else:
		completion_requested = false
		push_error("M5.0.7.3 could not open the Silent Relay completion screen")


func _force_regression_completion() -> void:
	if level == null:
		return
	var regression := level.get_node_or_null("M506RegressionFlow")
	if regression == null:
		return
	var elapsed := maxf(float(regression.get("elapsed_seconds")), 0.0)
	regression.set("run_completed", true)
	regression.set("completion_seconds", elapsed)
	regression.set(
		"offline_completion",
		not bool(NetworkStatus.is_online)
		and not bool(AppState.WEB3_ENABLED)
		and not bool(RecoveryProfileManager.is_available())
	)
	level.set_meta(&"m5_regression_run_complete", true)
	level.set_meta(&"m5_regression_time", _format_time(elapsed))
	if regression.has_method(&"_save_progress"):
		regression.call(&"_save_progress")


func _format_time(seconds: float) -> String:
	var total := maxi(floori(seconds), 0)
	return "%02d:%02d" % [floori(float(total) / 60.0), total % 60]

