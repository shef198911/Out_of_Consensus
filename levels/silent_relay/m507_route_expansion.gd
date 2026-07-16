extends Node

const SAVE_KEY := "m507_route_expansion"
const INTERACTION_DISTANCE := 120.0
const HOLD_SECONDS := 1.35
const COLOR_CYAN := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_PURPLE := Color(0.60, 0.42, 1.0, 1.0)
const COLOR_ORANGE := Color(1.0, 0.62, 0.20, 1.0)
const COLOR_GREEN := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_PLATFORM := Color(0.23, 0.20, 0.36, 1.0)

const BRANCHES := [
	{
		"id": &"A",
		"title": "ANTENNA SERVICE RUN",
		"direction": -1.0,
		"start": Vector2(-5050.0, 650.0),
		"terminal": Vector2(-10950.0, 650.0),
	},
	{
		"id": &"B",
		"title": "DRAIN PRESSURE LOOP",
		"direction": -1.0,
		"start": Vector2(-3450.0, 1115.0),
		"terminal": Vector2(-9350.0, 1115.0),
	},
	{
		"id": &"C",
		"title": "POWER BYPASS GALLERY",
		"direction": 1.0,
		"start": Vector2(3450.0, 240.0),
		"terminal": Vector2(9350.0, 240.0),
	},
	{
		"id": &"D",
		"title": "SIGNAL RETURN LOOP",
		"direction": 1.0,
		"start": Vector2(3450.0, 1120.0),
		"terminal": Vector2(9350.0, 1120.0),
	},
]

var level: Node
var player: Node2D
var blockout: Node2D
var initialized := false
var completed: Dictionary = {}
var terminals: Dictionary = {}
var prompts: Dictionary = {}
var active_terminal: StringName = &""
var hold_progress := 0.0
var feedback_text := ""
var feedback_timer := 0.0


func configure(p_level: Node, p_player: Node2D, p_blockout: Node2D) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	if is_node_ready():
		_initialize()


func _ready() -> void:
	process_priority = 1250


func _process(delta: float) -> void:
	if not initialized:
		return

	feedback_timer = maxf(feedback_timer - delta, 0.0)
	if feedback_timer <= 0.0:
		feedback_text = ""

	_refresh_nearest_terminal()
	_update_hold(delta)
	_publish_state()


func _initialize() -> void:
	if initialized:
		return
	if level == null or player == null or blockout == null:
		return
	if not is_instance_valid(level) or not is_instance_valid(player) or not is_instance_valid(blockout):
		return

	initialized = true
	_load_progress()
	for branch in BRANCHES:
		_build_branch(branch)
	_refresh_visuals()
	_publish_state()


func _build_branch(branch: Dictionary) -> void:
	var branch_id := StringName(String(branch.get("id", "")))
	var start := branch.get("start", Vector2.ZERO) as Vector2
	var direction := float(branch.get("direction", 1.0))
	var title := String(branch.get("title", "SERVICE ROUTE"))

	var root := Node2D.new()
	root.name = "M507Branch%s" % String(branch_id)
	blockout.add_child(root)

	_create_label(root, start + Vector2(direction * 260.0, -125.0), title, COLOR_ORANGE)

	# Long route with readable rhythm: safe floor, three jump gaps and two raised steps.
	var cursor_x := start.x
	var surface_y := start.y
	for index in range(12):
		var width := 420.0 if index % 3 != 2 else 330.0
		var gap := 86.0 if index in [2, 5, 8] else 28.0
		if index in [3, 7]:
			surface_y -= 42.0
		elif index in [4, 9]:
			surface_y += 42.0

		var center_x := cursor_x + direction * width * 0.5
		_create_platform(
			root,
			Vector2(center_x, surface_y + 42.0),
			Vector2(width, 84.0)
		)
		cursor_x += direction * (width + gap)

		if index in [2, 5, 8]:
			_create_marker(
				root,
				Vector2(cursor_x - direction * gap * 0.5, surface_y - 20.0),
				"JUMP",
				COLOR_PURPLE
			)

	# Wide safe terminal platform.
	var terminal_position := branch.get("terminal", Vector2.ZERO) as Vector2
	_create_platform(
		root,
		Vector2(terminal_position.x, terminal_position.y + 52.0),
		Vector2(620.0, 104.0)
	)
	_create_marker(root, terminal_position + Vector2(0.0, -92.0), "STABILIZER %s" % String(branch_id), COLOR_CYAN)
	_create_terminal(root, branch_id, terminal_position)


func _create_platform(parent: Node2D, center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)

	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array(
		[
			Vector2(-size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, size.y * 0.5),
			Vector2(-size.x * 0.5, size.y * 0.5),
		]
	)
	visual.color = COLOR_PLATFORM
	body.add_child(visual)

	var edge := Line2D.new()
	edge.points = PackedVector2Array(
		[
			Vector2(-size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, -size.y * 0.5),
		]
	)
	edge.width = 4.0
	edge.default_color = COLOR_CYAN
	body.add_child(edge)


func _create_terminal(parent: Node2D, branch_id: StringName, position_value: Vector2) -> void:
	var node := Node2D.new()
	node.name = "M507Stabilizer%s" % String(branch_id)
	node.position = position_value
	node.z_index = 12
	parent.add_child(node)
	terminals[branch_id] = node

	var panel := Polygon2D.new()
	panel.polygon = PackedVector2Array(
		[
			Vector2(-38.0, -58.0),
			Vector2(38.0, -58.0),
			Vector2(38.0, 8.0),
			Vector2(-38.0, 8.0),
		]
	)
	panel.color = Color(0.04, 0.07, 0.12, 0.98)
	node.add_child(panel)

	var core := Polygon2D.new()
	core.name = "Core"
	core.polygon = PackedVector2Array(
		[
			Vector2(-18.0, -42.0),
			Vector2(18.0, -42.0),
			Vector2(18.0, -8.0),
			Vector2(-18.0, -8.0),
		]
	)
	core.color = COLOR_CYAN
	node.add_child(core)

	var prompt := Label.new()
	prompt.name = "Prompt"
	prompt.position = Vector2(-170.0, -105.0)
	prompt.size = Vector2(340.0, 38.0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.visible = false
	prompt.add_theme_font_size_override("font_size", 11)
	prompt.add_theme_color_override("font_color", COLOR_CYAN)
	node.add_child(prompt)
	prompts[branch_id] = prompt


func _create_label(
	parent: Node2D, position_value: Vector2, text_value: String, color_value: Color
) -> void:
	var label := Label.new()
	label.position = position_value - Vector2(220.0, 22.0)
	label.size = Vector2(440.0, 44.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = text_value
	label.z_index = 10
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", color_value)
	parent.add_child(label)


func _create_marker(
	parent: Node2D, position_value: Vector2, text_value: String, color_value: Color
) -> void:
	var label := Label.new()
	label.position = position_value - Vector2(80.0, 18.0)
	label.size = Vector2(160.0, 36.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text_value
	label.z_index = 10
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", color_value)
	parent.add_child(label)


func _refresh_nearest_terminal() -> void:
	for prompt_variant in prompts.values():
		var prompt := prompt_variant as Label
		if prompt != null:
			prompt.visible = false

	active_terminal = &""
	var best_distance := INF
	for branch_id_variant in terminals:
		var branch_id := StringName(String(branch_id_variant))
		if completed.has(branch_id):
			continue
		var terminal := terminals[branch_id_variant] as Node2D
		if terminal == null:
			continue
		var distance := player.global_position.distance_to(terminal.global_position)
		if distance <= INTERACTION_DISTANCE and distance < best_distance:
			best_distance = distance
			active_terminal = branch_id

	if active_terminal.is_empty():
		hold_progress = 0.0
		return

	var active_prompt := prompts.get(active_terminal) as Label
	if active_prompt != null:
		active_prompt.visible = true
		active_prompt.text = "HOLD F/Y - STABILIZE %s  %d%%" % [
			String(active_terminal),
			roundi(hold_progress / HOLD_SECONDS * 100.0),
		]


func _update_hold(delta: float) -> void:
	if active_terminal.is_empty():
		hold_progress = 0.0
		return
	if not Input.is_action_pressed(&"interact"):
		hold_progress = 0.0
		return

	hold_progress += delta
	if hold_progress < HOLD_SECONDS:
		return

	completed[active_terminal] = true
	feedback_text = "STABILIZER %s ONLINE • RETURN ROUTE OPEN" % String(active_terminal)
	feedback_timer = 4.0
	hold_progress = 0.0
	_save_progress()
	_refresh_visuals()


func _refresh_visuals() -> void:
	for branch_id_variant in terminals:
		var branch_id := StringName(String(branch_id_variant))
		var terminal := terminals[branch_id_variant] as Node2D
		if terminal == null:
			continue
		var core := terminal.get_node_or_null("Core") as Polygon2D
		if core != null:
			core.color = COLOR_GREEN if completed.has(branch_id) else COLOR_CYAN


func _load_progress() -> void:
	completed.clear()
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
	var completed_variant = state.get("completed", [])
	if completed_variant is Array:
		for item in completed_variant as Array:
			completed[StringName(String(item))] = true


func _save_progress() -> bool:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false
	var ids: Array[String] = []
	for branch_id in completed:
		ids.append(String(branch_id))
	ids.sort()
	payload[SAVE_KEY] = {
		"version": 1,
		"completed": ids,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
	}
	return SaveManager.save_slot(slot_id, payload)


func _publish_state() -> void:
	if level == null:
		return
	level.set_meta(&"m507_stabilizers", completed.size())
	level.set_meta(&"m507_feedback", feedback_text)
	level.set_meta(&"m507_route_ready", completed.size() >= 4)
