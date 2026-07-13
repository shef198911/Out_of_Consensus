extends "res://gameplay/encounters/encounter_controller.gd"

const ALERT_STATUS_DURATION := 2.20

var alert_status_timer: float = 0.0

@onready var latch_support: Latch01 = $Enemies/LatchSupport
@onready var kite_scout: KiteScout = $Enemies/KiteScout


func _ready() -> void:
	super._ready()

	if not kite_scout.group_alarm_started.is_connected(_on_kite_group_alarm_started):
		kite_scout.group_alarm_started.connect(_on_kite_group_alarm_started)
	if not kite_scout.alarm_requested.is_connected(_on_kite_alarm_requested):
		kite_scout.alarm_requested.connect(_on_kite_alarm_requested)
	if not kite_scout.group_alert_received.is_connected(_on_kite_group_alert_received):
		kite_scout.group_alert_received.connect(_on_kite_group_alert_received)
	if not latch_support.group_alert_received.is_connected(_on_latch_group_alert_received):
		latch_support.group_alert_received.connect(_on_latch_group_alert_received)


func _process(delta: float) -> void:
	if alert_status_timer <= 0.0:
		return

	alert_status_timer = maxf(alert_status_timer - delta, 0.0)
	if alert_status_timer <= 0.0 and is_active and not is_completed:
		_set_status(status_active_key)


func _on_kite_group_alarm_started(_enemy: KiteScout) -> void:
	_show_group_status(
		"KITE: СИГНАЛ ТРЕВОГИ 0,80 СЕК"
		if LocalizationManager.get_language() == &"ru"
		else "KITE: 0.80 S ALERT SIGNAL"
	)


func _on_kite_alarm_requested(enemy: KiteScout) -> void:
	if not is_active or is_completed:
		return

	var threat_direction := enemy.last_seen_position - enemy.global_position
	if threat_direction.is_zero_approx() and player != null:
		threat_direction = player.global_position - enemy.global_position

	latch_support.receive_group_alert(enemy, threat_direction)


func _on_latch_group_alert_received(_source_enemy: Node2D) -> void:
	_show_group_status(
		"ГРУППОВАЯ ТРЕВОГА: KITE → LATCH"
		if LocalizationManager.get_language() == &"ru"
		else "GROUP ALERT: KITE → LATCH"
	)


func _on_kite_group_alert_received(_source_enemy: Node2D) -> void:
	_show_group_status(
		"ГРУППОВАЯ ТРЕВОГА: LATCH → KITE"
		if LocalizationManager.get_language() == &"ru"
		else "GROUP ALERT: LATCH → KITE"
	)


func _show_group_status(text_value: String) -> void:
	if status_label == null:
		return
	status_label.text = text_value
	alert_status_timer = ALERT_STATUS_DURATION
