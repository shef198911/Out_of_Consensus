class_name SilentRelayM502Session
extends Node

const CAMERA_NODE_NAME := "M5022RouteCamera"
const ROUTE_MARGIN := 220.0
const FALL_RESET_MARGIN := 180.0
const LADDER_ENTRY_INTENT_DEADZONE := 0.62
const LADDER_ENTRY_HORIZONTAL_LIMIT := 0.42
const RELAY_CORE_CLEAR_X := 500.0
const LEGACY_LAYER_META := &"m5044_legacy_collision_layer"
const LEGACY_MASK_META := &"m5044_legacy_collision_mask"
const LEGACY_MONITORING_META := &"m5044_legacy_monitoring"
const LEGACY_MONITORABLE_META := &"m5044_legacy_monitorable"
const OBJECTIVE_SAVE_KEY := "m5_silent_relay"
const SAVED_CHECKPOINT_POSITIONS := {
	&"A": Vector2(-3920.0, 199.0),
	&"B": Vector2(-3920.0, 1036.0),
	&"C": Vector2(3920.0, 199.0),
	&"D": Vector2(3920.0, 1036.0),
}

var level: Node
var player: PlayerController
var blockout: SilentRelayM502Blockout
var route_camera: Camera2D
var route_bounds: Rect2
var spawn_position: Vector2
var configured: bool = false
var legacy_level_process_was_enabled: bool = false
var route_ladders: Array[Node] = []
var legacy_collision_objects: Array[CollisionObject2D] = []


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
	legacy_level_process_was_enabled = level.is_processing()
	configured = true

	if is_node_ready():
		_disable_legacy_level_process()
		_capture_route_ladders()
		_apply_relay_chamber_clearance()


func _ready() -> void:
	# Run before the player so the ladder group is gated before the
	# controller searches for an entry candidate on this physics frame.
	process_physics_priority = -1000

	if not configured:
		set_physics_process(false)
		return

	_disable_legacy_level_process()
	_hide_legacy_content()
	_capture_route_ladders()
	_apply_relay_chamber_clearance()
	_update_ladder_entry_gate()
	_install_route_camera()
	_restore_route_spawn()


func _exit_tree() -> void:
	if level == null or not is_instance_valid(level):
		return

	_restore_route_ladder_groups()
	_restore_legacy_collisions()
	level.set_process(legacy_level_process_was_enabled)
	level.remove_meta(&"m5_blockout_active")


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

	_disable_legacy_level_process()
	_hide_legacy_content()
	_update_ladder_entry_gate()
	_ensure_route_camera_current()

	var allowed_bounds := route_bounds.grow(ROUTE_MARGIN)
	var player_position := player.global_position

	if (
		not allowed_bounds.has_point(player_position)
		or player_position.y > route_bounds.end.y + FALL_RESET_MARGIN
	):
		_restore_route_spawn()


func _capture_route_ladders() -> void:
	if blockout == null or not is_instance_valid(blockout):
		return

	route_ladders.clear()
	for node in get_tree().get_nodes_in_group(&"ladder_area"):
		if node == null or not is_instance_valid(node):
			continue
		if blockout.is_ancestor_of(node):
			route_ladders.append(node)


func _restore_route_ladder_groups() -> void:
	for ladder in route_ladders:
		if ladder == null or not is_instance_valid(ladder):
			continue
		if not ladder.is_in_group(&"ladder_area"):
			ladder.add_to_group(&"ladder_area")


func _update_ladder_entry_gate() -> void:
	if player == null or not is_instance_valid(player):
		return
	if route_ladders.is_empty():
		_capture_route_ladders()

	var ladder_active := bool(player.get("ladder_active"))
	var vertical_axis := _read_ladder_entry_vertical_axis()
	var horizontal_axis := Input.get_axis(&"move_left", &"move_right")
	var deliberate_entry := (
		absf(vertical_axis) >= LADDER_ENTRY_INTENT_DEADZONE
		and absf(horizontal_axis) <= LADDER_ENTRY_HORIZONTAL_LIMIT
	)
	var ladders_enabled := ladder_active or deliberate_entry

	for ladder in route_ladders:
		if ladder == null or not is_instance_valid(ladder):
			continue
		if ladders_enabled:
			if not ladder.is_in_group(&"ladder_area"):
				ladder.add_to_group(&"ladder_area")
		else:
			if ladder.is_in_group(&"ladder_area"):
				ladder.remove_from_group(&"ladder_area")


func _read_ladder_entry_vertical_axis() -> float:
	var keyboard_axis := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard_axis -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard_axis += 1.0

	if not is_zero_approx(keyboard_axis):
		return clampf(keyboard_axis, -1.0, 1.0)

	var strongest_axis := 0.0
	for device_id in Input.get_connected_joypads():
		var device_axis := Input.get_joy_axis(
			device_id,
			JOY_AXIS_LEFT_Y
		)
		if Input.is_joy_button_pressed(
			device_id,
			JOY_BUTTON_DPAD_UP
		):
			device_axis = -1.0
		elif Input.is_joy_button_pressed(
			device_id,
			JOY_BUTTON_DPAD_DOWN
		):
			device_axis = 1.0

		if absf(device_axis) > absf(strongest_axis):
			strongest_axis = device_axis

	return strongest_axis


func _apply_relay_chamber_clearance() -> void:
	if blockout == null or not is_instance_valid(blockout):
		return

	# The original pedestal occupied the exact landing point of the central
	# ladder. Move the pedestal and its marker to the right, keeping the
	# ladder landing on the chamber floor completely clear.
	var pedestal := blockout.get_node_or_null("RelayCorePedestal") as Node2D
	if pedestal != null:
		pedestal.position.x = RELAY_CORE_CLEAR_X

	var relay_core := blockout.get_node_or_null("RelayCore") as Node2D
	if relay_core != null:
		relay_core.position.x = RELAY_CORE_CLEAR_X

	var relay_core_label := blockout.get_node_or_null("RelayCoreLabel") as Label
	if relay_core_label != null:
		relay_core_label.position.x = RELAY_CORE_CLEAR_X - 260.0


func _disable_legacy_level_process() -> void:
	if level == null or not is_instance_valid(level):
		return

	# The original Silent Relay uses WORLD_SIZE.y = 720 and treats y > 1140
	# as a fall. M5 extends safely down to the Relay Chamber at y ~= 1600.
	# Disable only the old level node's _process loop while this isolated
	# greybox session is active. Child nodes, input and the M5 session keep
	# processing normally.
	level.set_meta(&"m5_blockout_active", true)
	level.set_process(false)


func _hide_legacy_content() -> void:
	if level == null:
		return

	var allowed_names: Array[StringName] = [
		&"UI",
		&"Projectiles",
		&"EnemyProjectiles",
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

		_disable_legacy_collisions_in(child)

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

	# Projectile containers belong to the active M5 runtime. They must remain
	# visible and processing even while every legacy scene branch is disabled.
	for container_name in [&"Projectiles", &"EnemyProjectiles"]:
		var projectile_container := level.get_node_or_null(
			String(container_name)
		) as CanvasItem
		if projectile_container == null:
			continue
		projectile_container.visible = true
		projectile_container.process_mode = Node.PROCESS_MODE_INHERIT

	for camera_node in level.find_children("*", "Camera2D", true, false):
		var camera := camera_node as Camera2D
		if camera == null or camera == route_camera:
			continue
		camera.enabled = false


func _disable_legacy_collisions_in(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return

	if root is CollisionObject2D:
		_disable_legacy_collision_object(root as CollisionObject2D)

	for candidate in root.find_children("*", "CollisionObject2D", true, false):
		if candidate is CollisionObject2D:
			_disable_legacy_collision_object(candidate as CollisionObject2D)

	if level != null:
		level.set_meta(
			&"m5_legacy_colliders_disabled",
			legacy_collision_objects.size()
		)


func _disable_legacy_collision_object(collision_object: CollisionObject2D) -> void:
	if collision_object == null or not is_instance_valid(collision_object):
		return

	if not collision_object.has_meta(LEGACY_LAYER_META):
		collision_object.set_meta(
			LEGACY_LAYER_META,
			collision_object.collision_layer
		)
		collision_object.set_meta(
			LEGACY_MASK_META,
			collision_object.collision_mask
		)
		legacy_collision_objects.append(collision_object)

	collision_object.collision_layer = 0
	collision_object.collision_mask = 0

	if collision_object is Area2D:
		var area := collision_object as Area2D
		if not area.has_meta(LEGACY_MONITORING_META):
			area.set_meta(LEGACY_MONITORING_META, area.monitoring)
			area.set_meta(LEGACY_MONITORABLE_META, area.monitorable)
		area.set_deferred("monitoring", false)
		area.set_deferred("monitorable", false)


func _restore_legacy_collisions() -> void:
	for collision_object in legacy_collision_objects:
		if collision_object == null or not is_instance_valid(collision_object):
			continue

		collision_object.collision_layer = int(
			collision_object.get_meta(LEGACY_LAYER_META, 0)
		)
		collision_object.collision_mask = int(
			collision_object.get_meta(LEGACY_MASK_META, 0)
		)

		if collision_object is Area2D:
			var area := collision_object as Area2D
			area.set_deferred(
				"monitoring",
				bool(area.get_meta(LEGACY_MONITORING_META, false))
			)
			area.set_deferred(
				"monitorable",
				bool(area.get_meta(LEGACY_MONITORABLE_META, false))
			)

	legacy_collision_objects.clear()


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


func _resolve_route_spawn_position() -> Vector2:
	if level != null and level.has_meta(&"m5_checkpoint_global_position"):
		var meta_position = level.get_meta(&"m5_checkpoint_global_position")
		if meta_position is Vector2:
			return meta_position as Vector2

	var slot_id := AppState.active_slot_id
	if SaveManager.ensure_slot(slot_id):
		var payload := SaveManager.load_slot(slot_id)
		var state_variant = payload.get(OBJECTIVE_SAVE_KEY, {})
		if state_variant is Dictionary:
			var state := state_variant as Dictionary
			var checkpoint_id := StringName(
				String(state.get("checkpoint_id", ""))
			)
			var local_position = SAVED_CHECKPOINT_POSITIONS.get(
				checkpoint_id
			)
			if local_position is Vector2:
				return blockout.to_global(local_position as Vector2)

	return spawn_position


func _restore_route_spawn() -> void:
	if player == null or not is_instance_valid(player):
		return

	if player.has_method(&"_force_leave_ledge"):
		player.call(&"_force_leave_ledge")
	if player.has_method(&"_force_leave_ladder"):
		player.call(&"_force_leave_ladder")

	var resolved_spawn := _resolve_route_spawn_position()
	player.global_position = resolved_spawn
	player.velocity = Vector2.ZERO
	player.last_floor_position = resolved_spawn

	if player.has_method(&"reset_motion_state"):
		player.call(&"reset_motion_state")

	_ensure_route_camera_current()
