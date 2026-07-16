extends Node

const LEDGE_ANCHOR_SCENE := preload("res://gameplay/traversal/ledge_anchor.tscn")

const SAVE_KEY := "m5_silent_relay_m507"
const WORLD_LAYER := 1
const INTERACTION_DISTANCE := 124.0
const HOLD_SECONDS := 1.50

const ROUTE_LEFT := -11200.0
const ROUTE_RIGHT := 11200.0
const ROUTE_TOP := -500.0
const ROUTE_BOTTOM := 1900.0

const COLOR_CYAN := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_PURPLE := Color(0.60, 0.42, 1.0, 1.0)
const COLOR_GREEN := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_ORANGE := Color(1.0, 0.62, 0.20, 1.0)
const COLOR_DIM := Color(0.24, 0.29, 0.38, 1.0)
const COLOR_PANEL := Color(0.015, 0.025, 0.045, 0.94)

const STABILIZER_IDS: Array[StringName] = [&"A", &"B", &"C", &"D"]
const STABILIZER_POSITIONS := {
	&"A": Vector2(-10260.0, 50.0),
	&"B": Vector2(-10260.0, 1435.0),
	&"C": Vector2(10260.0, 50.0),
	&"D": Vector2(10260.0, 1435.0),
}

var level: Node
var player: Node2D
var blockout: Node2D
var expansion_root: Node2D

var active_stabilizers: Dictionary = {}
var stabilizer_nodes: Dictionary = {}
var nearby_id: StringName = &""
var hold_progress := 0.0
var feedback_text := ""
var feedback_timer := 0.0
var bounds_applied := false

var hud_layer: CanvasLayer
var hud_panel: PanelContainer
var hud_label: Label
var legacy_hud_label: Label


func _ready() -> void:
	process_priority = 2000
	process_physics_priority = -820
	set_process(false)
	set_physics_process(false)
	call_deferred("_initialize")


func _initialize() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	blockout = get_parent() as Node2D
	if blockout == null:
		push_error("M5.0.7.3 route expansion has no blockout parent")
		return

	level = blockout.get_parent()
	if level == null:
		push_error("M5.0.7.3 route expansion has no level parent")
		return

	player = level.get_node_or_null("Player") as Node2D
	if player == null:
		push_error("M5.0.7.3 route expansion could not find Player")
		return

	_resize_route_envelope()
	_build_expansion()
	_load_progress()
	_apply_all_visuals()
	_install_hud()
	_capture_legacy_hud_label()
	_publish_state()
	_update_session_bounds()
	set_process(true)
	set_physics_process(true)


func _process(_delta: float) -> void:
	_sanitize_legacy_hud()


func _capture_legacy_hud_label() -> void:
	if level == null:
		return
	legacy_hud_label = level.find_child("M506StatusLabel", true, false) as Label


func _sanitize_legacy_hud() -> void:
	if legacy_hud_label == null or not is_instance_valid(legacy_hud_label):
		_capture_legacy_hud_label()
	if legacy_hud_label == null:
		return
	if "%s" in legacy_hud_label.text:
		legacy_hud_label.text = legacy_hud_label.text.replace("%s", "--")


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	if not bounds_applied:
		_update_session_bounds()

	if feedback_timer > 0.0:
		feedback_timer = maxf(feedback_timer - delta, 0.0)
		if feedback_timer <= 0.0:
			feedback_text = ""

	nearby_id = _find_nearby_stabilizer()
	_refresh_prompts()

	if nearby_id.is_empty():
		hold_progress = 0.0
		_refresh_hud()
		return

	if Input.is_action_pressed(&"interact"):
		if Input.is_action_just_pressed(&"interact"):
			_suppress_shared_gamepad_reload()
		hold_progress = minf(hold_progress + delta, HOLD_SECONDS)
		_refresh_prompts()
		if hold_progress >= HOLD_SECONDS:
			_activate_stabilizer(nearby_id)
			hold_progress = 0.0
	else:
		hold_progress = 0.0

	_refresh_hud()


func _build_expansion() -> void:
	expansion_root = blockout.get_node_or_null("M507RouteExpansion") as Node2D
	if expansion_root != null:
		for child in expansion_root.get_children():
			child.queue_free()
	else:
		expansion_root = Node2D.new()
		expansion_root.name = "M507RouteExpansion"
		blockout.add_child(expansion_root)

	_build_branch_a_extension()
	_build_branch_b_extension()
	_build_branch_c_extension()
	_build_branch_d_extension()
	_build_stabilizers()


func _build_branch_a_extension() -> void:
	var platforms := [
		[Vector2(-4560.0, 250.0), Vector2(760.0, 44.0)],
		[Vector2(-5250.0, 170.0), Vector2(620.0, 44.0)],
		[Vector2(-5880.0, 80.0), Vector2(600.0, 44.0)],
		[Vector2(-6500.0, 180.0), Vector2(600.0, 44.0)],
		[Vector2(-7130.0, 40.0), Vector2(600.0, 44.0)],
		[Vector2(-7760.0, 160.0), Vector2(600.0, 44.0)],
		[Vector2(-8390.0, 20.0), Vector2(600.0, 44.0)],
		[Vector2(-9020.0, 140.0), Vector2(600.0, 44.0)],
		[Vector2(-9650.0, 0.0), Vector2(600.0, 44.0)],
		[Vector2(-10260.0, 120.0), Vector2(620.0, 44.0)],
	]
	_build_platform_route("AService", platforms, Color(0.15, 0.34, 0.39, 1.0))
	_add_sign("AServiceSign", Vector2(-5250.0, 40.0), "A SERVICE RELAY", COLOR_CYAN)


func _build_branch_b_extension() -> void:
	var platforms := [
		[Vector2(-4560.0, 1100.0), Vector2(760.0, 70.0)],
		[Vector2(-5250.0, 1190.0), Vector2(620.0, 70.0)],
		[Vector2(-5880.0, 1310.0), Vector2(600.0, 70.0)],
		[Vector2(-6500.0, 1200.0), Vector2(600.0, 70.0)],
		[Vector2(-7130.0, 1360.0), Vector2(600.0, 70.0)],
		[Vector2(-7760.0, 1230.0), Vector2(600.0, 70.0)],
		[Vector2(-8390.0, 1410.0), Vector2(600.0, 70.0)],
		[Vector2(-9020.0, 1280.0), Vector2(600.0, 70.0)],
		[Vector2(-9650.0, 1450.0), Vector2(600.0, 70.0)],
		[Vector2(-10260.0, 1520.0), Vector2(620.0, 70.0)],
	]
	_build_platform_route("BService", platforms, Color(0.24, 0.23, 0.39, 1.0))
	_add_sign("BServiceSign", Vector2(-5250.0, 1030.0), "B DRAIN SERVICE", COLOR_PURPLE)


func _build_branch_c_extension() -> void:
	var platforms := [
		[Vector2(4560.0, 250.0), Vector2(760.0, 44.0)],
		[Vector2(5250.0, 170.0), Vector2(620.0, 44.0)],
		[Vector2(5880.0, 80.0), Vector2(600.0, 44.0)],
		[Vector2(6500.0, 180.0), Vector2(600.0, 44.0)],
		[Vector2(7130.0, 40.0), Vector2(600.0, 44.0)],
		[Vector2(7760.0, 160.0), Vector2(600.0, 44.0)],
		[Vector2(8390.0, 20.0), Vector2(600.0, 44.0)],
		[Vector2(9020.0, 140.0), Vector2(600.0, 44.0)],
		[Vector2(9650.0, 0.0), Vector2(600.0, 44.0)],
		[Vector2(10260.0, 120.0), Vector2(620.0, 44.0)],
	]
	_build_platform_route("CService", platforms, Color(0.30, 0.23, 0.42, 1.0))
	_add_sign("CServiceSign", Vector2(5250.0, 40.0), "C POWER SERVICE", COLOR_PURPLE)


func _build_branch_d_extension() -> void:
	var platforms := [
		[Vector2(4560.0, 1100.0), Vector2(760.0, 70.0)],
		[Vector2(5250.0, 1190.0), Vector2(620.0, 70.0)],
		[Vector2(5880.0, 1310.0), Vector2(600.0, 70.0)],
		[Vector2(6500.0, 1200.0), Vector2(600.0, 70.0)],
		[Vector2(7130.0, 1360.0), Vector2(600.0, 70.0)],
		[Vector2(7760.0, 1230.0), Vector2(600.0, 70.0)],
		[Vector2(8390.0, 1410.0), Vector2(600.0, 70.0)],
		[Vector2(9020.0, 1280.0), Vector2(600.0, 70.0)],
		[Vector2(9650.0, 1450.0), Vector2(600.0, 70.0)],
		[Vector2(10260.0, 1520.0), Vector2(620.0, 70.0)],
	]
	_build_platform_route("DService", platforms, Color(0.19, 0.30, 0.42, 1.0))
	_add_sign("DServiceSign", Vector2(5250.0, 1030.0), "D SIGNAL SERVICE", COLOR_CYAN)


func _build_platform_route(prefix: String, platforms: Array, color: Color) -> void:
	for index in range(platforms.size()):
		var entry = platforms[index]
		_add_block(
			"%s_%02d" % [prefix, index + 1],
			entry[0] as Vector2,
			entry[1] as Vector2,
			color,
			true,
			true
		)


func _build_stabilizers() -> void:
	for stabilizer_id in STABILIZER_IDS:
		var position_variant = STABILIZER_POSITIONS.get(stabilizer_id)
		if not (position_variant is Vector2):
			continue
		var node := _create_stabilizer(stabilizer_id, position_variant as Vector2)
		stabilizer_nodes[stabilizer_id] = node


func _create_stabilizer(stabilizer_id: StringName, local_position: Vector2) -> Node2D:
	var node := Node2D.new()
	node.name = "M507Stabilizer%s" % String(stabilizer_id)
	node.position = local_position
	node.z_index = 10
	expansion_root.add_child(node)

	var frame := Line2D.new()
	frame.name = "Frame"
	frame.points = PackedVector2Array(
		[
			Vector2(-28.0, -36.0),
			Vector2(28.0, -36.0),
			Vector2(28.0, 22.0),
			Vector2(-28.0, 22.0),
			Vector2(-28.0, -36.0),
		]
	)
	frame.width = 3.0
	frame.default_color = COLOR_CYAN
	node.add_child(frame)

	var core := Polygon2D.new()
	core.name = "Core"
	core.polygon = PackedVector2Array(
		[
			Vector2(0.0, -27.0),
			Vector2(17.0, -8.0),
			Vector2(12.0, 14.0),
			Vector2(0.0, 21.0),
			Vector2(-12.0, 14.0),
			Vector2(-17.0, -8.0),
		]
	)
	core.color = COLOR_PURPLE
	node.add_child(core)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(-150.0, -82.0)
	title.size = Vector2(300.0, 32.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "STABILIZER %s" % String(stabilizer_id)
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", COLOR_CYAN)
	node.add_child(title)

	var prompt := Label.new()
	prompt.name = "Prompt"
	prompt.position = Vector2(-180.0, 34.0)
	prompt.size = Vector2(360.0, 36.0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.visible = false
	prompt.add_theme_font_size_override("font_size", 10)
	prompt.add_theme_color_override("font_color", COLOR_CYAN)
	node.add_child(prompt)
	return node


func _find_nearby_stabilizer() -> StringName:
	var best_id: StringName = &""
	var best_distance := INF
	for stabilizer_id in STABILIZER_IDS:
		if active_stabilizers.has(stabilizer_id):
			continue
		var node := stabilizer_nodes.get(stabilizer_id) as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var distance := player.global_position.distance_to(node.global_position)
		if distance <= INTERACTION_DISTANCE and distance < best_distance:
			best_id = stabilizer_id
			best_distance = distance
	return best_id


func _refresh_prompts() -> void:
	for stabilizer_id in STABILIZER_IDS:
		var node := stabilizer_nodes.get(stabilizer_id) as Node2D
		if node == null:
			continue
		var prompt := node.get_node_or_null("Prompt") as Label
		if prompt == null:
			continue

		if active_stabilizers.has(stabilizer_id):
			prompt.text = "STABILIZED"
			prompt.visible = true
			prompt.add_theme_color_override("font_color", COLOR_GREEN)
		elif stabilizer_id == nearby_id:
			var percent := roundi((hold_progress / HOLD_SECONDS) * 100.0)
			prompt.text = (
				"HOLD F / Y • %d%%" % percent if hold_progress > 0.0 else "HOLD F / Y • STABILIZE"
			)
			prompt.visible = true
			prompt.add_theme_color_override("font_color", COLOR_CYAN)
		else:
			prompt.visible = false


func _activate_stabilizer(stabilizer_id: StringName) -> void:
	if stabilizer_id not in STABILIZER_IDS or active_stabilizers.has(stabilizer_id):
		return

	active_stabilizers[stabilizer_id] = true
	if not _save_progress():
		active_stabilizers.erase(stabilizer_id)
		feedback_text = "STABILIZER SAVE FAILED"
		feedback_timer = 3.0
		_apply_all_visuals()
		_publish_state()
		return

	feedback_text = "STABILIZER %s SAVED" % String(stabilizer_id)
	feedback_timer = 2.8
	_apply_all_visuals()
	_publish_state()


func _apply_all_visuals() -> void:
	for stabilizer_id in STABILIZER_IDS:
		var node := stabilizer_nodes.get(stabilizer_id) as Node2D
		if node == null:
			continue
		var active := active_stabilizers.has(stabilizer_id)
		var color := COLOR_GREEN if active else COLOR_CYAN
		var frame := node.get_node_or_null("Frame") as Line2D
		if frame != null:
			frame.default_color = color
		var core := node.get_node_or_null("Core") as Polygon2D
		if core != null:
			core.color = Color(0.08, 0.48, 0.28, 1.0) if active else COLOR_PURPLE
		var title := node.get_node_or_null("Title") as Label
		if title != null:
			title.text = (
				"STABILIZER %s • ONLINE" % String(stabilizer_id)
				if active
				else "STABILIZER %s" % String(stabilizer_id)
			)
			title.add_theme_color_override("font_color", color)


func _load_progress() -> void:
	active_stabilizers.clear()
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
	var ids_variant = state.get("stabilizer_ids", [])
	if ids_variant is Array:
		for id_variant in ids_variant as Array:
			var stabilizer_id := StringName(String(id_variant))
			if stabilizer_id in STABILIZER_IDS:
				active_stabilizers[stabilizer_id] = true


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

	var serialized_ids: Array[String] = []
	for stabilizer_id in STABILIZER_IDS:
		if active_stabilizers.has(stabilizer_id):
			serialized_ids.append(String(stabilizer_id))

	state["version"] = 1
	state["stabilizer_ids"] = serialized_ids
	state["stabilizer_count"] = serialized_ids.size()
	if not state.has("core_complete"):
		state["core_complete"] = false
	state["updated_at_utc"] = Time.get_datetime_string_from_system(true)
	payload[SAVE_KEY] = state
	return SaveManager.save_slot(slot_id, payload)


func _publish_state() -> void:
	if level == null:
		return
	level.set_meta(&"m507_stabilizer_count", active_stabilizers.size())
	level.set_meta(&"m507_stabilizer_feedback", feedback_text)
	_refresh_hud()


func _install_hud() -> void:
	hud_layer = level.get_node_or_null("M507HudLayer") as CanvasLayer
	if hud_layer == null:
		hud_layer = CanvasLayer.new()
		hud_layer.name = "M507HudLayer"
		hud_layer.layer = 43
		level.add_child(hud_layer)

	hud_panel = PanelContainer.new()
	hud_panel.name = "M507HudPanel"
	hud_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud_panel.position = Vector2(20.0, 304.0)
	hud_panel.size = Vector2(820.0, 54.0)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = COLOR_ORANGE
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	hud_panel.add_theme_stylebox_override("panel", style)
	hud_layer.add_child(hud_panel)

	hud_label = Label.new()
	hud_label.name = "M507StatusLabel"
	hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_label.add_theme_font_size_override("font_size", 10)
	hud_label.add_theme_color_override("font_color", Color(0.80, 0.95, 1.0, 1.0))
	hud_panel.add_child(hud_label)
	_refresh_hud()


func _refresh_hud() -> void:
	if hud_label == null:
		return
	var count := active_stabilizers.size()
	var core_complete := (
		bool(level.get_meta(&"m507_relay_core_complete", false)) if level != null else false
	)
	var core_status := "ONLINE" if core_complete else ("READY" if count >= 4 else "LOCKED")
	var base_text := (
		"M5.0.7.3 ROUTE EXPANSION • STABILIZERS %d/4 • RELAY CORE %s" % [count, core_status]
	)
	if LocalizationManager.get_language() == &"ru":
		base_text = (
			"M5.0.7.3 РАСШИРЕНИЕ МАРШРУТА • СТАБИЛИЗАТОРЫ %d/4 • RELAY CORE %s"
			% [count, core_status]
		)
	if not feedback_text.is_empty():
		base_text += " • %s" % feedback_text
	hud_label.text = base_text


func _resize_route_envelope() -> void:
	_disable_safety_floor()
	_resize_existing_block("LeftBoundary", Vector2(-11350.0, 800.0), Vector2(100.0, 2600.0))
	_resize_existing_block("RightBoundary", Vector2(11350.0, 800.0), Vector2(100.0, 2600.0))


func _disable_safety_floor() -> void:
	var body := blockout.get_node_or_null("SafetyFloor") as StaticBody2D
	if body == null:
		return
	body.collision_layer = 0
	body.collision_mask = 0
	var collision := body.get_node_or_null("Collision") as CollisionShape2D
	if collision != null:
		collision.set_deferred("disabled", true)
	var visual := body.get_node_or_null("Visual") as CanvasItem
	if visual != null:
		visual.visible = false
	var top_edge := body.get_node_or_null("TopEdge") as CanvasItem
	if top_edge != null:
		top_edge.visible = false


func _resize_existing_block(node_name: String, center: Vector2, size: Vector2) -> void:
	var body := blockout.get_node_or_null(node_name) as StaticBody2D
	if body == null:
		return
	body.position = center
	var collision := body.get_node_or_null("Collision") as CollisionShape2D
	if collision != null and collision.shape is RectangleShape2D:
		(collision.shape as RectangleShape2D).size = size
	var visual := body.get_node_or_null("Visual") as Polygon2D
	if visual != null:
		visual.polygon = _rectangle_polygon(size)
	var top_edge := body.get_node_or_null("TopEdge") as Line2D
	if top_edge != null:
		top_edge.points = PackedVector2Array(
			[
				Vector2(-size.x * 0.5, -size.y * 0.5),
				Vector2(size.x * 0.5, -size.y * 0.5),
			]
		)


func _update_session_bounds() -> void:
	if level == null or blockout == null:
		return
	var bounds := Rect2(
		blockout.to_global(Vector2(ROUTE_LEFT, ROUTE_TOP)),
		Vector2(ROUTE_RIGHT - ROUTE_LEFT, ROUTE_BOTTOM - ROUTE_TOP)
	)
	var session := level.get_node_or_null("M5022BlockoutSession")
	if session == null:
		return
	session.set("route_bounds", bounds)

	var camera := player.get_node_or_null("M5022RouteCamera") as Camera2D
	if camera == null:
		return
	camera.limit_left = floori(bounds.position.x - 220.0)
	camera.limit_right = ceili(bounds.end.x + 220.0)
	camera.limit_top = floori(bounds.position.y - 220.0)
	camera.limit_bottom = ceili(bounds.end.y + 220.0)
	bounds_applied = true


func _add_block(
	node_name: String,
	center: Vector2,
	size: Vector2,
	body_color: Color,
	add_left_ledge: bool = false,
	add_right_ledge: bool = false
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	expansion_root.add_child(body)

	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	var collision := CollisionShape2D.new()
	collision.name = "Collision"
	collision.shape = rectangle
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.polygon = _rectangle_polygon(size)
	visual.color = body_color
	body.add_child(visual)

	var top_line := Line2D.new()
	top_line.name = "TopEdge"
	top_line.points = PackedVector2Array(
		[
			Vector2(-size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, -size.y * 0.5),
		]
	)
	top_line.width = 4.0
	top_line.default_color = COLOR_CYAN
	body.add_child(top_line)

	if add_left_ledge:
		_add_ledge_anchor(
			body,
			"LeftLedge",
			Vector2(-size.x * 0.5, -size.y * 0.5),
			-1
		)
	if add_right_ledge:
		_add_ledge_anchor(
			body,
			"RightLedge",
			Vector2(size.x * 0.5, -size.y * 0.5),
			1
		)
	return body


func _add_ledge_anchor(
	parent_body: StaticBody2D,
	node_name: String,
	local_position: Vector2,
	hang_side: int
) -> void:
	var anchor := LEDGE_ANCHOR_SCENE.instantiate() as LedgeAnchor
	if anchor == null:
		return
	anchor.name = node_name
	anchor.position = local_position
	anchor.hang_side = hang_side
	parent_body.add_child(anchor)


func _rectangle_polygon(size: Vector2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(-size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, size.y * 0.5),
			Vector2(-size.x * 0.5, size.y * 0.5),
		]
	)


func _add_sign(node_name: String, center: Vector2, text_value: String, text_color: Color) -> void:
	var label := Label.new()
	label.name = node_name
	label.position = center - Vector2(260.0, 28.0)
	label.size = Vector2(520.0, 56.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = text_value
	label.z_index = 9
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", text_color)
	expansion_root.add_child(label)


func _suppress_shared_gamepad_reload() -> void:
	if player == null or not player.has_method(&"get_weapon_controller"):
		return
	var weapon = player.call(&"get_weapon_controller")
	if weapon != null and weapon.has_method(&"suppress_next_reload_input"):
		weapon.call(&"suppress_next_reload_input")
