extends Node

const SAVE_KEY := "m5_silent_relay_relay_core"
const FALLBACK_CORE_POSITION := Vector2(0.0, 1274.0)
const CORE_DISTANCE := 220.0
const COLOR_CYAN := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_GREEN := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_DIM := Color(0.34, 0.37, 0.46, 1.0)

var level: Node
var player: Node2D
var blockout: Node2D
var configured := false
var initialized := false
var core_activated := false
var core_target: Node2D
var prompt_layer: CanvasLayer
var prompt_panel: PanelContainer
var prompt_label: Label
var overlay: CanvasLayer
var overlay_title: Label
var overlay_subtitle: Label
var overlay_hint: Label
var close_lock := 0.0


func configure(p_level: Node, p_player: Node2D, p_blockout: Node2D) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	configured = true
	if is_node_ready():
		_initialize()


func _ready() -> void:
	process_priority = 1300
	if configured:
		_initialize()
	else:
		set_process(false)
		set_process_input(false)


func _process(delta: float) -> void:
	if not initialized:
		return
	close_lock = maxf(close_lock - delta, 0.0)
	_refresh_prompt()


func _input(event: InputEvent) -> void:
	if not initialized:
		return
	if not event.is_action_pressed(&"interact"):
		return

	if core_activated:
		if overlay != null and overlay.visible and close_lock <= 0.0:
			overlay.visible = false
			get_viewport().set_input_as_handled()
		return

	if not _requirements_met() or not _player_can_use_core():
		return

	_suppress_shared_gamepad_reload()
	_activate_core()
	get_viewport().set_input_as_handled()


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
		return

	initialized = true
	core_target = _find_real_core()
	_place_core_behind_player()
	_build_screen_prompt()
	_build_overlay()
	_load_progress()
	_apply_state()
	set_process(true)
	set_process_input(true)


func _find_real_core() -> Node2D:
	var best: Node2D
	for candidate in blockout.find_children("*", "Node2D", true, false):
		if not (candidate is Node2D):
			continue
		var lowered := String(candidate.name).to_lower()
		if "relay" in lowered and "core" in lowered:
			best = candidate as Node2D
			break

	if best != null:
		return best

	var fallback := Node2D.new()
	fallback.name = "M506RelayCoreFallback"
	fallback.position = FALLBACK_CORE_POSITION
	blockout.add_child(fallback)
	return fallback


func _place_core_behind_player() -> void:
	for candidate in blockout.find_children("*", "CanvasItem", true, false):
		if not (candidate is CanvasItem):
			continue
		var lowered := String(candidate.name).to_lower()
		if "relay" in lowered and "core" in lowered:
			(candidate as CanvasItem).z_index = 4


func _build_screen_prompt() -> void:
	prompt_layer = CanvasLayer.new()
	prompt_layer.name = "M506RelayCorePromptLayer"
	prompt_layer.layer = 70
	level.add_child(prompt_layer)

	prompt_panel = PanelContainer.new()
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.position = Vector2(-260.0, -96.0)
	prompt_panel.size = Vector2(520.0, 52.0)
	prompt_panel.visible = false
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.025, 0.045, 0.94)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = COLOR_CYAN
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	prompt_panel.add_theme_stylebox_override("panel", style)
	prompt_layer.add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 15)
	prompt_label.add_theme_color_override("font_color", COLOR_CYAN)
	prompt_panel.add_child(prompt_label)


func _build_overlay() -> void:
	overlay = CanvasLayer.new()
	overlay.name = "M506RelayCoreCompleteOverlay"
	overlay.layer = 90
	overlay.visible = false
	level.add_child(overlay)

	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.01, 0.02, 0.04, 0.92)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(background)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-360.0, -130.0)
	box.size = Vector2(720.0, 260.0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(box)

	overlay_title = Label.new()
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_size_override("font_size", 34)
	overlay_title.add_theme_color_override("font_color", COLOR_GREEN)
	box.add_child(overlay_title)

	overlay_subtitle = Label.new()
	overlay_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_subtitle.add_theme_font_size_override("font_size", 17)
	overlay_subtitle.add_theme_color_override("font_color", COLOR_CYAN)
	box.add_child(overlay_subtitle)

	overlay_hint = Label.new()
	overlay_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_hint.add_theme_font_size_override("font_size", 12)
	overlay_hint.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86, 1.0))
	box.add_child(overlay_hint)

	_refresh_texts()
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)


func _refresh_prompt() -> void:
	if prompt_panel == null:
		return

	if core_activated or not _player_can_use_core():
		prompt_panel.visible = false
		return

	prompt_panel.visible = true
	if _requirements_met():
		prompt_label.text = _t("F / Y - ACTIVATE RELAY CORE", "F / Y - АКТИВИРОВАТЬ RELAY CORE")
		prompt_label.add_theme_color_override("font_color", COLOR_CYAN)
	else:
		prompt_label.text = _t("RELAY CORE - ROUTE INCOMPLETE", "RELAY CORE - МАРШРУТ НЕ ЗАВЕРШЁН")
		prompt_label.add_theme_color_override("font_color", COLOR_DIM)


func _player_can_use_core() -> bool:
	if player == null or not is_instance_valid(player):
		return false

	if core_target != null and is_instance_valid(core_target):
		if player.global_position.distance_to(core_target.global_position) <= CORE_DISTANCE:
			return true

	var encounter := String(level.get_meta(&"m5_enemy_encounter", ""))
	return "RELAY CHAMBER" in encounter.to_upper()


func _requirements_met() -> bool:
	return (
		int(level.get_meta(&"m5_sync_count", 0)) >= 4
		and bool(level.get_meta(&"m5_power_solved", false))
		and bool(level.get_meta(&"m5_sector_solved", false))
		and int(level.get_meta(&"m5_small_shards", 0)) >= 50
		and int(level.get_meta(&"m5_large_shards", 0)) >= 4
		and int(level.get_meta(&"m5_cache_count", 0)) >= 3
		and int(level.get_meta(&"m5_log_count", 0)) >= 2
		and int(level.get_meta(&"m5_trace_count", 0)) >= 2
		and int(level.get_meta(&"m507_stabilizers", 0)) >= 4
	)


func _activate_core() -> void:
	if core_activated:
		return
	core_activated = true
	close_lock = 0.75
	_save_progress()
	_apply_state()
	_complete_regression()
	prompt_panel.visible = false
	overlay.visible = true


func _apply_state() -> void:
	level.set_meta(&"m5_relay_core_activated", core_activated)
	level.set_meta(
		&"m5_relay_core_feedback",
		_t("SILENT RELAY COMPLETE", "SILENT RELAY ЗАВЕРШЁН") if core_activated else ""
	)
	if core_activated:
		_complete_regression()
	else:
		_reset_legacy_auto_completion()


func _reset_legacy_auto_completion() -> void:
	var regression := level.get_node_or_null("M506RegressionFlow")
	if regression == null:
		return
	regression.set("run_completed", false)
	regression.set("completion_seconds", 0.0)
	regression.set("offline_completion", false)
	if regression.has_method(&"_publish_state"):
		regression.call(&"_publish_state")


func _complete_regression() -> void:
	var regression := level.get_node_or_null("M506RegressionFlow")
	if regression == null:
		return

	var elapsed := float(regression.get("elapsed_seconds"))
	regression.set("run_completed", true)
	regression.set("completion_seconds", elapsed)
	regression.set(
		"offline_completion",
		not bool(NetworkStatus.is_online)
		and not bool(AppState.WEB3_ENABLED)
		and not bool(RecoveryProfileManager.is_available())
	)
	if regression.has_method(&"_set_feedback"):
		regression.call(&"_set_feedback", "M5 ROUTE COMPLETE %s" % _format_time(elapsed))
	if regression.has_method(&"_save_progress"):
		regression.call(&"_save_progress")
	if regression.has_method(&"_publish_state"):
		regression.call(&"_publish_state")


func _load_progress() -> void:
	core_activated = false
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return
	var state_variant = payload.get(SAVE_KEY, {})
	if state_variant is Dictionary:
		core_activated = bool((state_variant as Dictionary).get("activated", false))


func _save_progress() -> bool:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false
	payload[SAVE_KEY] = {
		"version": 2,
		"activated": core_activated,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
	}
	return SaveManager.save_slot(slot_id, payload)


func _suppress_shared_gamepad_reload() -> void:
	if player == null or not player.has_method(&"get_weapon_controller"):
		return
	var weapon = player.call(&"get_weapon_controller")
	if weapon != null and weapon.has_method(&"suppress_next_reload_input"):
		weapon.call(&"suppress_next_reload_input")


func _refresh_texts() -> void:
	if prompt_label != null:
		prompt_label.text = _t("F / Y - ACTIVATE RELAY CORE", "F / Y - АКТИВИРОВАТЬ RELAY CORE")
	if overlay_title == null:
		return
	overlay_title.text = _t("SILENT RELAY COMPLETE", "SILENT RELAY ЗАВЕРШЁН")
	overlay_subtitle.text = _t(
		"Relay Core synchronized. M5.0.6 route complete.",
		"Relay Core синхронизирован. Маршрут M5.0.6 завершён."
	)
	overlay_hint.text = _t("F/Y - close", "F/Y - закрыть")


func _on_language_changed(_language: StringName) -> void:
	_refresh_texts()


func _format_time(seconds_value: float) -> String:
	var total_seconds := maxi(0, floori(seconds_value))
	return "%02d:%02d" % [total_seconds / 60, total_seconds % 60]


func _t(english: String, russian: String) -> String:
	return russian if LocalizationManager.get_language() == &"ru" else english
