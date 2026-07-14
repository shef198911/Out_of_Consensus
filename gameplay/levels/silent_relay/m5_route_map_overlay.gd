extends CanvasLayer
# gdlint: disable=max-line-length,max-file-lines,max-public-methods

const SAVE_KEY := "m5_silent_relay_map"
const DISCOVERY_RADIUS_WORLD := 200.0
const GRID_CELL_WORLD := 100.0
const SAVE_DELAY := 0.65

const COLOR_BACKGROUND := Color(0.008, 0.014, 0.026, 0.76)
const COLOR_PANEL := Color(0.015, 0.027, 0.047, 0.86)
const COLOR_BORDER := Color(0.28, 0.88, 0.84, 0.92)
const COLOR_ROUTE_HIDDEN := Color(0.19, 0.25, 0.34, 0.32)
const COLOR_ROUTE_SEEN := Color(0.28, 0.88, 0.84, 0.82)
const COLOR_ROUTE_EDGE := Color(0.55, 1.0, 0.94, 0.78)
const COLOR_PLAYER := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_SYNC := Color(0.60, 0.42, 1.0, 1.0)
const COLOR_POWER := Color(1.0, 0.62, 0.20, 1.0)
const COLOR_SECTOR := Color(0.32, 0.78, 1.0, 1.0)
const COLOR_DOOR_LOCKED := Color(1.0, 0.52, 0.18, 1.0)
const COLOR_DOOR_OPEN := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_TEXT := Color(0.84, 0.94, 1.0, 1.0)
const COLOR_TEXT_DIM := Color(0.62, 0.70, 0.82, 0.78)

const ROUTE_BOUNDS_LOCAL := Rect2(
	Vector2(-5500.0, -120.0),
	Vector2(10050.0, 2020.0)
)

const TERMINAL_MARKERS := [
	{"id": &"SYNC_A", "position": Vector2(-4100.0, 170.0), "label": "A", "kind": &"sync"},
	{"id": &"SYNC_B", "position": Vector2(-4100.0, 1010.0), "label": "B", "kind": &"sync"},
	{"id": &"SYNC_C", "position": Vector2(4100.0, 170.0), "label": "C", "kind": &"sync"},
	{"id": &"SYNC_D", "position": Vector2(4100.0, 1010.0), "label": "D", "kind": &"sync"},
	{"id": &"POWER_1", "position": Vector2(2250.0, 149.0), "label": "P1", "kind": &"power"},
	{"id": &"POWER_2", "position": Vector2(2700.0, -14.0), "label": "P2", "kind": &"power"},
	{"id": &"POWER_3", "position": Vector2(3150.0, 149.0), "label": "P3", "kind": &"power"},
	{"id": &"SECTOR_1", "position": Vector2(-620.0, 1526.0), "label": "S1", "kind": &"sector"},
	{"id": &"SECTOR_2", "position": Vector2(-210.0, 1526.0), "label": "S2", "kind": &"sector"},
	{"id": &"SECTOR_3", "position": Vector2(210.0, 1526.0), "label": "S3", "kind": &"sector"},
	{"id": &"SECTOR_4", "position": Vector2(620.0, 1526.0), "label": "S4", "kind": &"sector"},
]

const DOOR_MARKERS := [
	{"id": &"CENTRAL", "position": Vector2(0.0, 620.0), "label": "CENTRAL LOCK", "required": 4},
	{"id": &"RELAY", "position": Vector2(0.0, 1125.0), "label": "RELAY", "required": 4},
]

var board: Control
var panel: PanelContainer
var map_canvas: Control
var title_label: Label
var subtitle_label: Label
var legend_label: Label
var hint_label: Label

var level: Node
var player: Node2D
var blockout: Node2D
var initialized := false
var board_visible := false

var route_cells: Dictionary = {}
var discovered_cells: Dictionary = {}
var geometry_rects: Array[Rect2] = []
var ladder_rects: Array[Rect2] = []

var save_pending := false
var save_timer := 0.0
var last_player_cell := Vector2i(999999, 999999)


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_refresh_text()
	_set_board_visible(false)
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)
	set_process_input(true)
	call_deferred("_bind_world")


func _process(delta: float) -> void:
	if initialized:
		_reveal_around_player()
		if save_pending:
			save_timer = maxf(save_timer - delta, 0.0)
			if save_timer <= 0.0:
				_save_discovery()
		if board_visible and map_canvas != null:
			map_canvas.queue_redraw()


func _exit_tree() -> void:
	if save_pending:
		_save_discovery()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if (
			key_event.pressed
			and not key_event.echo
			and (
				key_event.physical_keycode == KEY_M
				or key_event.keycode == KEY_M
			)
		):
			_toggle_board()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		if (
			button_event.pressed
			and button_event.button_index == JOY_BUTTON_BACK
		):
			_toggle_board()
			get_viewport().set_input_as_handled()


func _bind_world() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	level = get_parent()
	if level == null:
		return

	player = level.get_node_or_null("Player") as Node2D
	blockout = level.get_node_or_null("M502FullBlockout") as Node2D
	if player == null or blockout == null:
		push_error("M5 map could not find Player or M502FullBlockout")
		return

	_load_discovery()
	_capture_route_geometry()
	_build_route_cell_mask()
	initialized = true
	_reveal_around_player(true)
	map_canvas.queue_redraw()


func _toggle_board() -> void:
	_set_board_visible(not board_visible)


func _set_board_visible(value: bool) -> void:
	board_visible = value
	if board != null:
		board.visible = value
	if value and map_canvas != null:
		map_canvas.queue_redraw()


func _build_ui() -> void:
	board = Control.new()
	board.name = "M505ExplorationMap"
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = COLOR_BACKGROUND
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(backdrop)

	panel = PanelContainer.new()
	panel.name = "MapPanel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 42.0
	panel.offset_top = 34.0
	panel.offset_right = -42.0
	panel.offset_bottom = -34.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = COLOR_PANEL
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = COLOR_BORDER
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel_style.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	board.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	margin.add_child(content)

	title_label = Label.new()
	title_label.name = "Title"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", COLOR_ROUTE_EDGE)
	content.add_child(title_label)

	subtitle_label = Label.new()
	subtitle_label.name = "Subtitle"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 10)
	subtitle_label.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	content.add_child(subtitle_label)

	map_canvas = Control.new()
	map_canvas.name = "MapCanvas"
	map_canvas.custom_minimum_size = Vector2(900.0, 500.0)
	map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_canvas.draw.connect(_draw_map)
	content.add_child(map_canvas)

	legend_label = Label.new()
	legend_label.name = "Legend"
	legend_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend_label.add_theme_font_size_override("font_size", 10)
	legend_label.add_theme_color_override("font_color", COLOR_TEXT)
	content.add_child(legend_label)

	hint_label = Label.new()
	hint_label.name = "MapHint"
	hint_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint_label.position = Vector2(-310.0, 92.0)
	hint_label.size = Vector2(286.0, 30.0)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.add_theme_font_size_override("font_size", 11)
	hint_label.add_theme_color_override("font_color", COLOR_ROUTE_EDGE)
	add_child(hint_label)


func _refresh_text() -> void:
	if title_label == null:
		return

	var russian := LocalizationManager.get_language() == &"ru"
	if russian:
		title_label.text = "КАРТА SILENT RELAY"
		subtitle_label.text = (
			"Карта открывается только рядом с Rin и сохраняет уже исследованные участки. "
			+ "Неизвестные зоны и их объекты полностью скрыты."
		)
		legend_label.text = (
			"● RIN   ◆ SYNC   ■ POWER   ▲ SECTOR   ║ ДВЕРЬ   "
			+ "M / VIEW - ЗАКРЫТЬ"
		)
		hint_label.text = "M или View/Back - открыть карту"
	else:
		title_label.text = "SILENT RELAY MAP"
		subtitle_label.text = (
			"The map reveals only near Rin and permanently keeps explored sections. "
			+ "Unknown areas and their objects remain fully hidden."
		)
		legend_label.text = (
			"● RIN   ◆ SYNC   ■ POWER   ▲ SECTOR   ║ DOOR   "
			+ "M / VIEW - CLOSE"
		)
		hint_label.text = "M or View/Back - open map"


func _capture_route_geometry() -> void:
	geometry_rects.clear()
	ladder_rects.clear()

	for node in blockout.find_children("*", "StaticBody2D", true, false):
		var body := node as StaticBody2D
		if body == null:
			continue
		var body_name := String(body.name)
		if body_name in ["SafetyFloor", "LeftBoundary", "RightBoundary"]:
			continue
		if body_name.begins_with("M503"):
			continue

		for child in body.get_children():
			if not (child is CollisionShape2D):
				continue
			var collision := child as CollisionShape2D
			if collision.shape is RectangleShape2D:
				var rectangle := collision.shape as RectangleShape2D
				var center := blockout.to_local(collision.global_position)
				geometry_rects.append(
					Rect2(center - rectangle.size * 0.5, rectangle.size)
				)

	# M5 session temporarily removes ladders from the ladder_area group when
	# there is no deliberate vertical input. Read them directly from the
	# blockout tree so the map always contains every vertical connection.
	for node in blockout.find_children("*", "Area2D", true, false):
		if not (node is LadderArea):
			continue
		var ladder := node as LadderArea

		var center_x := blockout.to_local(ladder.global_position).x
		var top_y := blockout.to_local(
			Vector2(ladder.global_position.x, ladder.get_top_world_y())
		).y
		var bottom_y := blockout.to_local(
			Vector2(ladder.global_position.x, ladder.get_bottom_world_y())
		).y
		var min_y := minf(top_y, bottom_y)
		var max_y := maxf(top_y, bottom_y)
		ladder_rects.append(
			Rect2(Vector2(center_x - 24.0, min_y), Vector2(48.0, max_y - min_y))
		)


func _build_route_cell_mask() -> void:
	route_cells.clear()
	var columns := ceili(ROUTE_BOUNDS_LOCAL.size.x / GRID_CELL_WORLD)
	var rows := ceili(ROUTE_BOUNDS_LOCAL.size.y / GRID_CELL_WORLD)

	for y in range(rows):
		for x in range(columns):
			var cell := Vector2i(x, y)
			var cell_rect := _get_cell_world_rect(cell)
			var occupied := false
			for geometry_rect in geometry_rects:
				if geometry_rect.intersects(cell_rect, true):
					occupied = true
					break
			if not occupied:
				for ladder_rect in ladder_rects:
					if ladder_rect.intersects(cell_rect, true):
						occupied = true
						break
			if occupied:
				route_cells[_cell_key(cell)] = cell


func _reveal_around_player(force_save: bool = false) -> void:
	if player == null or blockout == null:
		return

	var local_position := blockout.to_local(player.global_position)
	var player_cell := _world_to_cell(local_position)
	if player_cell == last_player_cell and not force_save:
		return
	last_player_cell = player_cell

	var radius_cells := ceili(DISCOVERY_RADIUS_WORLD / GRID_CELL_WORLD) + 1
	var changed := false
	for y in range(player_cell.y - radius_cells, player_cell.y + radius_cells + 1):
		for x in range(player_cell.x - radius_cells, player_cell.x + radius_cells + 1):
			var cell := Vector2i(x, y)
			if not _is_cell_inside_bounds(cell):
				continue
			var center := _get_cell_world_rect(cell).get_center()
			if center.distance_to(local_position) > DISCOVERY_RADIUS_WORLD:
				continue
			var key := _cell_key(cell)
			if discovered_cells.has(key):
				continue
			discovered_cells[key] = true
			changed = true

	if changed:
		save_pending = true
		save_timer = 0.0 if force_save else SAVE_DELAY
		if force_save:
			_save_discovery()


func _draw_map() -> void:
	if map_canvas == null or not initialized:
		return

	var map_area := _get_map_area()
	map_canvas.draw_rect(map_area, Color(0.01, 0.02, 0.035, 0.52), true)
	map_canvas.draw_rect(map_area, Color(0.28, 0.88, 0.84, 0.32), false, 1.0)

	# Undiscovered geometry is not drawn at all.
	for key in route_cells:
		if not discovered_cells.has(String(key)):
			continue
		var cell := route_cells[key] as Vector2i
		var rect := _cell_to_map_rect(cell, map_area)
		map_canvas.draw_rect(rect, COLOR_ROUTE_SEEN, true)

	_draw_terminal_markers(map_area)
	_draw_door_markers(map_area)
	_draw_player_marker(map_area)


func _draw_terminal_markers(map_area: Rect2) -> void:
	var font := ThemeDB.fallback_font
	for marker in TERMINAL_MARKERS:
		var local_position: Vector2 = marker.get("position", Vector2.ZERO)
		var screen_position := _world_to_map(local_position, map_area)
		var discovered := _is_world_position_discovered(local_position)
		if not discovered:
			continue
		var kind := StringName(String(marker.get("kind", "")))
		var color := _get_marker_color(kind)

		match kind:
			&"sync":
				var points := PackedVector2Array([
					screen_position + Vector2(0.0, -7.0),
					screen_position + Vector2(7.0, 0.0),
					screen_position + Vector2(0.0, 7.0),
					screen_position + Vector2(-7.0, 0.0),
				])
				map_canvas.draw_colored_polygon(points, color)
			&"power":
				map_canvas.draw_rect(
					Rect2(screen_position - Vector2(6.0, 6.0), Vector2(12.0, 12.0)),
					color,
					true
				)
			&"sector":
				var triangle := PackedVector2Array([
					screen_position + Vector2(0.0, -7.0),
					screen_position + Vector2(7.0, 6.0),
					screen_position + Vector2(-7.0, 6.0),
				])
				map_canvas.draw_colored_polygon(triangle, color)

		var label := String(marker.get("label", ""))
		map_canvas.draw_string(
			font,
			screen_position + Vector2(-14.0, -10.0),
			label,
			HORIZONTAL_ALIGNMENT_CENTER,
			28.0,
			9,
			color
		)


func _draw_door_markers(map_area: Rect2) -> void:
	var font := ThemeDB.fallback_font
	var sync_count := int(level.get_meta(&"m5_sync_count", 0)) if level != null else 0

	for marker in DOOR_MARKERS:
		var local_position: Vector2 = marker.get("position", Vector2.ZERO)
		var screen_position := _world_to_map(local_position, map_area)
		var required := int(marker.get("required", 4))
		var discovered := _is_world_position_discovered(local_position)
		if not discovered:
			continue
		var opened := sync_count >= required
		var color := COLOR_DOOR_OPEN if opened else COLOR_DOOR_LOCKED

		map_canvas.draw_line(
			screen_position + Vector2(0.0, -10.0),
			screen_position + Vector2(0.0, 10.0),
			color,
			4.0
		)
		map_canvas.draw_line(
			screen_position + Vector2(-5.0, -10.0),
			screen_position + Vector2(5.0, -10.0),
			color,
			2.0
		)
		map_canvas.draw_string(
			font,
			screen_position + Vector2(-45.0, -14.0),
			String(marker.get("label", "")),
			HORIZONTAL_ALIGNMENT_CENTER,
			90.0,
			8,
			color
		)


func _draw_player_marker(map_area: Rect2) -> void:
	if player == null or blockout == null:
		return
	var local_position := blockout.to_local(player.global_position)
	var screen_position := _world_to_map(local_position, map_area)

	map_canvas.draw_circle(screen_position, 8.0, Color(0.02, 0.08, 0.06, 0.92))
	map_canvas.draw_circle(screen_position, 5.0, COLOR_PLAYER)
	map_canvas.draw_circle(screen_position, 9.0, COLOR_PLAYER, false, 2.0)


func _get_marker_color(kind: StringName) -> Color:
	match kind:
		&"sync":
			return COLOR_SYNC
		&"power":
			return COLOR_POWER
		&"sector":
			return COLOR_SECTOR
	return COLOR_TEXT


func _get_map_area() -> Rect2:
	var margin := Vector2(24.0, 18.0)
	return Rect2(
		margin,
		Vector2(
			maxf(map_canvas.size.x - margin.x * 2.0, 1.0),
			maxf(map_canvas.size.y - margin.y * 2.0, 1.0)
		)
	)


func _world_to_map(local_position: Vector2, map_area: Rect2) -> Vector2:
	var scale_factor := minf(
		map_area.size.x / ROUTE_BOUNDS_LOCAL.size.x,
		map_area.size.y / ROUTE_BOUNDS_LOCAL.size.y
	)
	var used_size := ROUTE_BOUNDS_LOCAL.size * scale_factor
	var origin := map_area.position + (map_area.size - used_size) * 0.5
	return origin + (local_position - ROUTE_BOUNDS_LOCAL.position) * scale_factor


func _cell_to_map_rect(cell: Vector2i, map_area: Rect2) -> Rect2:
	var world_rect := _get_cell_world_rect(cell)
	var top_left := _world_to_map(world_rect.position, map_area)
	var bottom_right := _world_to_map(world_rect.end, map_area)
	var size := bottom_right - top_left
	return Rect2(top_left, Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0)))


func _world_to_cell(local_position: Vector2) -> Vector2i:
	var relative := local_position - ROUTE_BOUNDS_LOCAL.position
	return Vector2i(
		floori(relative.x / GRID_CELL_WORLD),
		floori(relative.y / GRID_CELL_WORLD)
	)


func _get_cell_world_rect(cell: Vector2i) -> Rect2:
	return Rect2(
		ROUTE_BOUNDS_LOCAL.position
		+ Vector2(float(cell.x), float(cell.y)) * GRID_CELL_WORLD,
		Vector2(GRID_CELL_WORLD, GRID_CELL_WORLD)
	)


func _is_cell_inside_bounds(cell: Vector2i) -> bool:
	var columns := ceili(ROUTE_BOUNDS_LOCAL.size.x / GRID_CELL_WORLD)
	var rows := ceili(ROUTE_BOUNDS_LOCAL.size.y / GRID_CELL_WORLD)
	return cell.x >= 0 and cell.y >= 0 and cell.x < columns and cell.y < rows


func _is_world_position_discovered(local_position: Vector2) -> bool:
	return discovered_cells.has(_cell_key(_world_to_cell(local_position)))


func _cell_key(cell: Vector2i) -> String:
	return "%d:%d" % [cell.x, cell.y]


func _load_discovery() -> void:
	discovered_cells.clear()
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
	var cells_variant = state.get("discovered_cells", [])
	if not (cells_variant is Array):
		return

	for cell_variant in cells_variant as Array:
		discovered_cells[String(cell_variant)] = true


func _save_discovery() -> bool:
	if not initialized:
		return false

	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false

	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false

	var cells: Array[String] = []
	for key in discovered_cells:
		cells.append(String(key))
	cells.sort()

	payload[SAVE_KEY] = {
		"version": 1,
		"discovered_cells": cells,
		"discovery_radius_world": DISCOVERY_RADIUS_WORLD,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
	}

	var saved := SaveManager.save_slot(slot_id, payload)
	if saved:
		save_pending = false
		save_timer = 0.0
	return saved


func _on_language_changed(_language: StringName) -> void:
	_refresh_text()
