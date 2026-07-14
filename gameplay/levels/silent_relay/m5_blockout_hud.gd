extends CanvasLayer

const M5_OBJECTIVE_FLOW_PATH := "res://gameplay/levels/silent_relay/m5_objective_flow.gd"
const M5_ENEMY_FLOW_PATH := "res://gameplay/levels/silent_relay/m5_enemy_flow.gd"
const M5_RELOAD_INDICATOR_PATH := "res://gameplay/levels/silent_relay/m5_reload_indicator.gd"
const M5_EXPLORATION_FLOW_PATH := "res://gameplay/levels/silent_relay/m5_exploration_flow.gd"
const M5_LADDER_FACING_FIX_PATH := "res://gameplay/levels/silent_relay/m5_ladder_facing_fix.gd"

var panel: PanelContainer
var label: Label
var level: Node


func _ready() -> void:
	layer = 42
	level = get_parent()

	panel = PanelContainer.new()
	panel.name = "M505HudPanel"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(20.0, 72.0)
	panel.size = Vector2(790.0, 176.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.025, 0.045, 0.92)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.31, 0.93, 0.87, 0.88)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	label = Label.new()
	label.name = "M505StatusLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.75, 0.94, 1.0, 1.0))
	panel.add_child(label)

	_refresh_text()
	call_deferred("_install_runtime_flows")
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)


func _process(_delta: float) -> void:
	_refresh_text()


func _install_runtime_flows() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	if level == null or not is_instance_valid(level):
		return

	var player := level.get_node_or_null("Player") as Node2D
	var blockout := level.get_node_or_null("M502FullBlockout") as Node2D
	if player == null or blockout == null:
		push_error("M5.0.5 could not find Player or M502FullBlockout")
		return

	_install_flow("M503ObjectiveFlow", M5_OBJECTIVE_FLOW_PATH, player, blockout)
	_install_flow("M504EnemyFlow", M5_ENEMY_FLOW_PATH, player, blockout)
	_install_flow("M505ExplorationFlow", M5_EXPLORATION_FLOW_PATH, player, blockout)
	_install_flow("M505LadderFacingFix", M5_LADDER_FACING_FIX_PATH, player, blockout)
	_install_reload_indicator(player)


func _install_flow(
	node_name: String, script_path: String, player: Node2D, blockout: Node2D
) -> void:
	if level.get_node_or_null(node_name) != null:
		return

	var flow_script = load(script_path)
	if flow_script == null:
		push_error("M5 runtime could not load: %s" % script_path)
		return

	var flow = flow_script.new()
	if not (flow is Node):
		push_error("M5 runtime flow is not a Node: %s" % script_path)
		return

	flow.name = node_name
	level.add_child(flow)
	if flow.has_method("configure"):
		flow.call("configure", level, player, blockout)
	else:
		push_error("M5 runtime flow has no configure method: %s" % script_path)


func _install_reload_indicator(player: Node2D) -> void:
	if player.get_node_or_null("M5042ReloadIndicator") != null:
		return

	var indicator_script = load(M5_RELOAD_INDICATOR_PATH)
	if indicator_script == null:
		push_error("M5 runtime could not load reload indicator")
		return

	var indicator = indicator_script.new()
	if not (indicator is Node2D):
		push_error("M5 reload indicator is not a Node2D")
		return

	player.add_child(indicator)
	if player.has_method(&"get_weapon_controller"):
		var weapon = player.call(&"get_weapon_controller")
		if weapon != null and indicator.has_method(&"configure"):
			indicator.call(&"configure", weapon)


func _on_language_changed(_language: StringName) -> void:
	_refresh_text()


func _refresh_text() -> void:
	if label == null:
		return

	var count := 0
	var stage_two_open := false
	var relay_open := false
	var save_feedback := ""
	var checkpoint_id := "START"
	var active_enemies := 0
	var encounter_name := "NONE"
	var enemy_feedback := ""
	var weapon_line := "WEAPON: --"
	var aim_line := "AIM: --"

	var small_shards := 0
	var large_shards := 0
	var caches := 0
	var logs := 0
	var traces := 0
	var power_solved := false
	var sector_solved := false
	var explore_feedback := ""

	if level != null:
		count = int(level.get_meta(&"m5_sync_count", 0))
		stage_two_open = bool(level.get_meta(&"m5_stage_two_open", false))
		relay_open = bool(level.get_meta(&"m5_relay_open", false))
		save_feedback = String(level.get_meta(&"m5_save_feedback", ""))
		checkpoint_id = String(level.get_meta(&"m5_checkpoint_id", "START"))
		if checkpoint_id.is_empty():
			checkpoint_id = "START"
		active_enemies = int(level.get_meta(&"m5_enemy_active_count", 0))
		encounter_name = String(level.get_meta(&"m5_enemy_encounter", "NONE"))
		enemy_feedback = String(level.get_meta(&"m5_enemy_feedback", ""))

		small_shards = int(level.get_meta(&"m5_small_shards", 0))
		large_shards = int(level.get_meta(&"m5_large_shards", 0))
		caches = int(level.get_meta(&"m5_cache_count", 0))
		logs = int(level.get_meta(&"m5_log_count", 0))
		traces = int(level.get_meta(&"m5_trace_count", 0))
		power_solved = bool(level.get_meta(&"m5_power_solved", false))
		sector_solved = bool(level.get_meta(&"m5_sector_solved", false))
		explore_feedback = String(level.get_meta(&"m5_explore_feedback", ""))

		var player := level.get_node_or_null("Player")
		if player != null and player.has_method(&"get_weapon_controller"):
			var weapon = player.call(&"get_weapon_controller")
			if weapon != null and weapon.has_method(&"get_debug_snapshot"):
				var snapshot = weapon.call(&"get_debug_snapshot") as Dictionary
				var status := String(snapshot.get("status", "READY"))
				if bool(snapshot.get("reloading", false)):
					status = (
						"RELOAD %d%%" % roundi(float(snapshot.get("reload_progress", 0.0)) * 100.0)
					)
				weapon_line = (
					"WEAPON: %s %02d/%02d • %s"
					% [
						String(snapshot.get("weapon", "--")),
						int(snapshot.get("ammo", 0)),
						int(snapshot.get("magazine", 0)),
						status,
					]
				)
				var aim_mode := String(snapshot.get("aim_mode", "rest"))
				aim_line = "AIM: %s" % aim_mode.to_upper()

	var objective := ""
	if count < 2:
		objective = "ACTIVATE SYNC A AND B • C/D LOCKED"
	elif count < 4:
		objective = "STAGE 2 OPEN • ACTIVATE SYNC C AND D"
	else:
		objective = "4/4 COMPLETE • RELAY CHAMBER OPEN"

	var access_line := (
		"STAGE 2: %s • RELAY: %s • CHECKPOINT: %s"
		% [
			"OPEN" if stage_two_open else "LOCKED 2/4",
			"OPEN" if relay_open else "LOCKED 4/4",
			checkpoint_id,
		]
	)
	var exploration_line := (
		"SHARDS %02d/50 + %d/4 • CACHES %d/3 • LOGS %d/2 • TRACES %d/2 • POWER %s • SECTOR %s"
		% [
			small_shards,
			large_shards,
			caches,
			logs,
			traces,
			"OK" if power_solved else "--",
			"OK" if sector_solved else "--",
		]
	)
	var control_line := "F/Y: ACTION • M/VIEW: MAP • LEFT/RIGHT: TURN ON LADDER"

	if LocalizationManager.get_language() == &"ru":
		if count < 2:
			objective = "АКТИВИРУЙТЕ SYNC A И B • C/D ЗАКРЫТЫ"
		elif count < 4:
			objective = "ЭТАП 2 ОТКРЫТ • АКТИВИРУЙТЕ SYNC C И D"
		else:
			objective = "4/4 ГОТОВО • RELAY CHAMBER ОТКРЫТ"
		access_line = (
			"ЭТАП 2: %s • RELAY: %s • СОХРАНЕНИЕ: %s"
			% [
				"ОТКРЫТ" if stage_two_open else "ЗАКРЫТ 2/4",
				"ОТКРЫТ" if relay_open else "ЗАКРЫТ 4/4",
				checkpoint_id,
			]
		)
		exploration_line = (
			"SHARDS %02d/50 + %d/4 • ТАЙНИКИ %d/3 • ЖУРНАЛЫ %d/2 • СЛЕДЫ %d/2 • POWER %s • SECTOR %s"
			% [
				small_shards,
				large_shards,
				caches,
				logs,
				traces,
				"OK" if power_solved else "--",
				"OK" if sector_solved else "--",
			]
		)
		control_line = "F/Y: ДЕЙСТВИЕ • M/VIEW: КАРТА • ВЛЕВО/ВПРАВО: ПОВОРОТ НА ЛЕСТНИЦЕ"
		weapon_line = weapon_line.replace("WEAPON:", "ОРУЖИЕ:")
		weapon_line = weapon_line.replace("RELOAD", "ПЕРЕЗАРЯДКА")
		aim_line = aim_line.replace("AIM:", "ПРИЦЕЛ:")

	label.text = (
		"M5.0.5.6 • SYNC %d/4 • ACTIVE HOSTILES %d/4\n%s\n%s • CONTACT: %s\n%s • %s\n%s\n%s"
		% [
			count,
			active_enemies,
			objective,
			access_line,
			encounter_name,
			weapon_line,
			aim_line,
			exploration_line,
			control_line,
		]
	)

	var feedback_parts: Array[String] = []
	if not save_feedback.is_empty():
		feedback_parts.append(save_feedback)
	if not enemy_feedback.is_empty():
		feedback_parts.append(enemy_feedback)
	if not explore_feedback.is_empty():
		feedback_parts.append(explore_feedback)
	if not feedback_parts.is_empty():
		label.text += "\n%s" % " • ".join(feedback_parts)
