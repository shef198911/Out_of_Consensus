class_name SilentRelayM502Session
extends Node

const CAMERA_NODE_NAME := "M5022RouteCamera"
const ROUTE_MARGIN := 220.0
const FALL_RESET_MARGIN := 180.0

var level: Node
var player: PlayerController
var blockout: SilentRelayM502Blockout
var route_camera: Camera2D
var route_bounds: Rect2
var spawn_position: Vector2
var configured: bool = false


func configure(
	p_level: Node,
	p_player: PlayerController,
	p_blockout: SilentRelayM502Blockout
) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	route_bounds = blockout.get_route_bounds()
	spawn_position = blockout.get_spawn_position()
	configured = true


func _ready() -> void:
	process_physics_priority = 1000

	if not configured:
		set_physics_process(false)
		return

	_hide_legacy_content()
	_install_route_camera()
	_restore_route_spawn()


func _physics_process(_delta: float) -> void:
	if (
		not configured
		or level == null
		or player == null
		or blockout == null
		or not is_instance_valid(level)
		or not is_instance_valid(player)
		or not is_instance_valid(blockout)
	):
		return

	_hide_legacy_content()
	_ensure_route_camera_current()

	var allowed_bounds := route_bounds.grow(ROUTE_MARGIN)
	var player_position := player.global_position

	if (
		not allowed_bounds.has_point(player_position)
		or player_position.y > route_bounds.end.y + FALL_RESET_MARGIN
	):
		_restore_route_spawn()


func _hide_legacy_content() -> void:
	if level == null:
		return

	var allowed_names: Array[StringName] = [
		&"UI",
		&"M501RouteMapOverlay",
		&"M502FullBlockout",
		&"M5021BlockoutHud",
		&"M5022BlockoutSession",
	]

	for child in level.get_children():
		if child == player or child == blockout:
			continue
		if child.name in allowed_names:
			continue

		if child is Camera2D:
			var old_camera := child as Camera2D
			old_camera.enabled = false
			continue

		if child is CanvasItem:
			var canvas_item := child as CanvasItem
			canvas_item.visible = false
			canvas_item.process_mode = Node.PROCESS_MODE_DISABLED

	var old_top_panel := level.get_node_or_null("UI/TopPanel") as CanvasItem
	if old_top_panel != null:
		old_top_panel.visible = false

	for camera_node in level.find_children("*", "Camera2D", true, false):
		var camera := camera_node as Camera2D
		if camera == null or camera == route_camera:
			continue
		camera.enabled = false


func _install_route_camera() -> void:
	if player == null:
		return

	route_camera = player.get_node_or_null(CAMERA_NODE_NAME) as Camera2D
	if route_camera == null:
		route_camera = Camera2D.new()
		route_camera.name = CAMERA_NODE_NAME
		player.add_child(route_camera)

	route_camera.position = Vector2(0.0, -72.0)
	route_camera.position_smoothing_enabled = false
	route_camera.drag_horizontal_enabled = false
	route_camera.drag_vertical_enabled = false
	route_camera.limit_smoothed = false
	route_camera.limit_left = floori(route_bounds.position.x - ROUTE_MARGIN)
	route_camera.limit_right = ceili(route_bounds.end.x + ROUTE_MARGIN)
	route_camera.limit_top = floori(route_bounds.position.y - ROUTE_MARGIN)
	route_camera.limit_bottom = ceili(route_bounds.end.y + ROUTE_MARGIN)
	route_camera.enabled = true
	route_camera.make_current()


func _ensure_route_camera_current() -> void:
	if route_camera == null or not is_instance_valid(route_camera):
		_install_route_camera()
		return

	if not route_camera.enabled:
		route_camera.enabled = true

	if get_viewport().get_camera_2d() != route_camera:
		route_camera.make_current()


func _restore_route_spawn() -> void:
	if player == null or not is_instance_valid(player):
		return

	if player.has_method(&"_force_leave_ledge"):
		player.call(&"_force_leave_ledge")
	if player.has_method(&"_force_leave_ladder"):
		player.call(&"_force_leave_ladder")

	player.global_position = spawn_position
	player.velocity = Vector2.ZERO
	player.last_floor_position = spawn_position

	if player.has_method(&"reset_motion_state"):
		player.call(&"reset_motion_state")

	_ensure_route_camera_current()
