extends CanvasLayer

const M5_OBJECTIVE_FLOW_PATH := (
	"res://gameplay/levels/silent_relay/m5_objective_flow.gd"
)

var panel: PanelContainer
var label: Label
var level: Node


func _ready() -> void:
	layer = 42
	level = get_parent()

	panel = PanelContainer.new()
	panel.name = "M5021HudPanel"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(20.0, 72.0)
	panel.size = Vector2(640.0, 96.0)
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
	label.name = "M503StatusLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override(
		"font_color",
		Color(0.75, 0.94, 1.0, 1.0)
	)
	panel.add_child(label)

	_refresh_text()
	call_deferred("_install_objective_flow")
	if not LocalizationManager.language_changed.is_connected(
		_on_language_changed
	):
		LocalizationManager.language_changed.connect(_on_language_changed)


func _process(_delta: float) -> void:
	_refresh_text()


func _install_objective_flow() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	if level == null or not is_instance_valid(level):
		return
	if level.get_node_or_null("M503ObjectiveFlow") != null:
		return

	var player := level.get_node_or_null("Player") as Node2D
	var blockout := level.get_node_or_null("M502FullBlockout") as Node2D
	if player == null or blockout == null:
		push_error("M5.0.3 could not find Player or M502FullBlockout")
		return

	var flow_script = load(M5_OBJECTIVE_FLOW_PATH)
	if flow_script == null:
		push_error("M5.0.3 could not load objective flow script")
		return

	var flow = flow_script.new()
	if not (flow is Node):
		push_error("M5.0.3 objective flow is not a Node")
		return

	flow.name = "M503ObjectiveFlow"
	level.add_child(flow)
	if flow.has_method("configure"):
		flow.call("configure", level, player, blockout)
	else:
		push_error("M5.0.3 objective flow has no configure method")


func _on_language_changed(_language: StringName) -> void:
	_refresh_text()


func _refresh_text() -> void:
	if label == null:
		return

	var count := 0
	var stage_two_open := false
	var relay_open := false
	var feedback := ""
	if level != null:
		count = int(level.get_meta(&"m5_sync_count", 0))
		stage_two_open = bool(level.get_meta(&"m5_stage_two_open", false))
		relay_open = bool(level.get_meta(&"m5_relay_open", false))
		feedback = String(level.get_meta(&"m5_save_feedback", ""))

	var objective := ""
	if count < 2:
		objective = "ACTIVATE SYNC A AND B • C/D LOCKED"
	elif count < 4:
		objective = "STAGE 2 OPEN • ACTIVATE SYNC C AND D"
	else:
		objective = "4/4 COMPLETE • RELAY CHAMBER OPEN"

	var access_line := "STAGE 2: %s • RELAY: %s" % [
		"OPEN" if stage_two_open else "LOCKED 2/4",
		"OPEN" if relay_open else "LOCKED 4/4",
	]

	if LocalizationManager.get_language() == &"ru":
		if count < 2:
			objective = "АКТИВИРУЙТЕ SYNC A И B • C/D ЗАКРЫТЫ"
		elif count < 4:
			objective = "ЭТАП 2 ОТКРЫТ • АКТИВИРУЙТЕ SYNC C И D"
		else:
			objective = "4/4 ГОТОВО • RELAY CHAMBER ОТКРЫТ"
		access_line = "ЭТАП 2: %s • RELAY: %s" % [
			"ОТКРЫТ" if stage_two_open else "ЗАКРЫТ 2/4",
			"ОТКРЫТ" if relay_open else "ЗАКРЫТ 4/4",
		]

	label.text = "M5.0.3 • SYNC %d/4\n%s\n%s • F/Y: действие • M/View: схема" % [
		count,
		objective,
		access_line,
	]
	if not feedback.is_empty():
		label.text += " • %s" % feedback
