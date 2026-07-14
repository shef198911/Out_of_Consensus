extends Node

const SAVE_KEY := "m5_silent_relay"
const STAGE_TWO_REQUIRED := 2
const RELAY_REQUIRED := 4
const INTERACTION_DISTANCE := 112.0
const LOCKED_HINT_DISTANCE := 190.0
const WORLD_LAYER := 1
const CHECKPOINT_DISTANCE := 96.0

# Safe standing positions beside each SYNC.
const CHECKPOINT_POSITIONS := {
	&"A": Vector2(-3920.0, 199.0),
	&"B": Vector2(-3920.0, 1036.0),
	&"C": Vector2(3920.0, 199.0),
	&"D": Vector2(3920.0, 1036.0),
}

const COLOR_AVAILABLE := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_INNER := Color(0.60, 0.42, 1.0, 1.0)
const COLOR_ACTIVE := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_ACTIVE_INNER := Color(0.08, 0.48, 0.28, 1.0)
const COLOR_LOCKED := Color(1.0, 0.52, 0.18, 1.0)
const COLOR_DIM := Color(0.34, 0.37, 0.46, 1.0)

const SYNC_IDS: Array[StringName] = [&"A", &"B", &"C", &"D"]
const SYNC_NODE_NAMES := {
	&"A": &"SyncA",
	&"B": &"SyncB",
	&"C": &"SyncC",
	&"D": &"SyncD",
}

var level: Node
var player: Node2D
var blockout: Node2D
var configured := false
var initialized := false

var active_syncs: Dictionary = {}
var sync_markers: Dictionary = {}
var sync_prompt_labels: Dictionary = {}
var checkpoint_nodes: Dictionary = {}
var active_checkpoint_id: StringName = &""
var checkpoint_contact_id: StringName = &""
var central_counter: Label
var stage_two_gate: StaticBody2D
var relay_gate: StaticBody2D
var stage_two_gate_label: Label
var relay_gate_label: Label
var central_descent_ladder: Node
var nearby_sync_id: StringName = &""
var save_feedback_timer := 0.0
var save_feedback_text := ""


func configure(p_level: Node, p_player: Node2D, p_blockout: Node2D) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	configured = true
	if is_node_ready():
		_initialize()


func _ready() -> void:
	# M5 session runs at -1000. This controller runs next, before Player at 0.
	process_physics_priority = -900
	if configured:
		_initialize()
	else:
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not initialized:
		return
	if player == null or not is_instance_valid(player):
		return

	save_feedback_timer = maxf(save_feedback_timer - delta, 0.0)
	if save_feedback_timer <= 0.0 and not save_feedback_text.is_empty():
		save_feedback_text = ""
		_publish_hud_state()

	_set_relay_ladder_enabled(_get_sync_count() >= RELAY_REQUIRED)
	nearby_sync_id = _find_nearby_sync()
	_refresh_sync_prompts()
	_update_checkpoint_contact()

	if nearby_sync_id.is_empty():
		return
	if not Input.is_action_just_pressed(&"interact"):
		return

	_suppress_shared_gamepad_reload()
	_attempt_activate(nearby_sync_id)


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
		set_physics_process(false)
		return

	initialized = true
	_capture_route_nodes()
	_build_sync_checkpoints()
	_build_access_gates()
	_load_progress()
	_apply_complete_state()
	set_physics_process(true)


func _capture_route_nodes() -> void:
	for sync_id in SYNC_IDS:
		var node_name := StringName(SYNC_NODE_NAMES.get(sync_id, &""))
		var marker := blockout.get_node_or_null(String(node_name)) as Node2D
		if marker == null:
			push_error("M5.0.3 missing sync marker: %s" % String(node_name))
			continue

		# The temporary animated player renders at effective z_index 5.
		# Keep the SYNC crystal one layer behind Rin while its label and
		# interaction prompt remain above both.
		marker.z_index = 4
		sync_markers[sync_id] = marker
		sync_prompt_labels[sync_id] = _create_sync_prompt(marker, sync_id)

	var gate := blockout.get_node_or_null("CentralLockGate") as Node2D
	if gate != null:
		for child in gate.get_children():
			if child is Label:
				central_counter = child as Label
				break

	central_descent_ladder = blockout.get_node_or_null("CentralLockDescent")


func _create_sync_prompt(marker: Node2D, sync_id: StringName) -> Label:
	var label := Label.new()
	label.name = "M503Prompt%s" % String(sync_id)
	label.position = Vector2(-150.0, 42.0)
	label.size = Vector2(300.0, 44.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.z_index = 12
	label.visible = false
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", COLOR_AVAILABLE)
	marker.add_child(label)
	return label


func _build_sync_checkpoints() -> void:
	for sync_id in SYNC_IDS:
		var position_variant = CHECKPOINT_POSITIONS.get(sync_id)
		if not (position_variant is Vector2):
			continue

		var checkpoint := Node2D.new()
		checkpoint.name = "M5056Checkpoint%s" % String(sync_id)
		checkpoint.position = position_variant as Vector2
		checkpoint.z_index = 8
		blockout.add_child(checkpoint)

		var frame := Line2D.new()
		frame.name = "Frame"
		frame.points = PackedVector2Array([
			Vector2(-18.0, -28.0),
			Vector2(18.0, -28.0),
			Vector2(18.0, 18.0),
			Vector2(-18.0, 18.0),
			Vector2(-18.0, -28.0),
		])
		frame.width = 2.0
		frame.default_color = COLOR_DIM
		checkpoint.add_child(frame)

		var core := Polygon2D.new()
		core.name = "Core"
		core.polygon = PackedVector2Array([
			Vector2(0.0, -18.0),
			Vector2(11.0, -5.0),
			Vector2(6.0, 10.0),
			Vector2(-6.0, 10.0),
			Vector2(-11.0, -5.0),
		])
		core.color = COLOR_DIM
		checkpoint.add_child(core)

		var label := Label.new()
		label.name = "Label"
		label.position = Vector2(-90.0, -58.0)
		label.size = Vector2(180.0, 26.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.text = "SAVE %s" % String(sync_id)
		label.z_index = 12
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", COLOR_DIM)
		checkpoint.add_child(label)

		checkpoint_nodes[sync_id] = checkpoint


func _update_checkpoint_contact() -> void:
	var nearby_checkpoint := _find_nearby_checkpoint()
	if nearby_checkpoint.is_empty():
		checkpoint_contact_id = &""
		return
	if nearby_checkpoint == checkpoint_contact_id:
		return

	checkpoint_contact_id = nearby_checkpoint
	_activate_checkpoint(nearby_checkpoint, true)


func _find_nearby_checkpoint() -> StringName:
	var best_id: StringName = &""
	var best_distance := INF

	for sync_id in SYNC_IDS:
		if not active_syncs.has(sync_id):
			continue
		var checkpoint := checkpoint_nodes.get(sync_id) as Node2D
		if checkpoint == null or not is_instance_valid(checkpoint):
			continue
		var distance := player.global_position.distance_to(
			checkpoint.global_position
		)
		if distance <= CHECKPOINT_DISTANCE and distance < best_distance:
			best_distance = distance
			best_id = sync_id

	return best_id


func _activate_checkpoint(
	sync_id: StringName, show_feedback: bool
) -> bool:
	if sync_id not in SYNC_IDS or not active_syncs.has(sync_id):
		return false

	var previous_checkpoint := active_checkpoint_id
	active_checkpoint_id = sync_id
	if not _save_progress():
		active_checkpoint_id = previous_checkpoint
		_publish_checkpoint_meta()
		save_feedback_text = "CHECKPOINT SAVE FAILED"
		save_feedback_timer = 3.0
		_apply_complete_state()
		return false

	_apply_checkpoint_to_player(sync_id)
	if show_feedback:
		save_feedback_text = (
			"CHECKPOINT %s SAVED • HP RESTORED" % String(sync_id)
		)
		save_feedback_timer = 2.4
	_apply_complete_state()
	return true


func _apply_checkpoint_to_player(sync_id: StringName) -> void:
	var position_variant = CHECKPOINT_POSITIONS.get(sync_id)
	if not (position_variant is Vector2):
		return

	var checkpoint_global := blockout.to_global(position_variant as Vector2)
	player.set("last_floor_position", checkpoint_global)
	if player.has_method(&"heal"):
		player.call(&"heal", 99999.0)


func _apply_checkpoint_visual(sync_id: StringName) -> void:
	var checkpoint := checkpoint_nodes.get(sync_id) as Node2D
	if checkpoint == null or not is_instance_valid(checkpoint):
		return

	var unlocked := active_syncs.has(sync_id)
	var selected := active_checkpoint_id == sync_id
	var color := (
		COLOR_ACTIVE
		if selected
		else (COLOR_AVAILABLE if unlocked else COLOR_DIM)
	)

	var frame := checkpoint.get_node_or_null("Frame") as Line2D
	if frame != null:
		frame.default_color = color
	var core := checkpoint.get_node_or_null("Core") as Polygon2D
	if core != null:
		core.color = color
	var label := checkpoint.get_node_or_null("Label") as Label
	if label != null:
		label.text = (
			"SAVE %s • ACTIVE" % String(sync_id)
			if selected
			else (
				"SAVE %s" % String(sync_id)
				if unlocked
				else "SAVE %s • LOCKED" % String(sync_id)
			)
		)
		label.add_theme_color_override("font_color", color)


func _publish_checkpoint_meta() -> void:
	if level == null:
		return
	level.set_meta(&"m5_checkpoint_id", String(active_checkpoint_id))
	if active_checkpoint_id.is_empty():
		if level.has_meta(&"m5_checkpoint_global_position"):
			level.remove_meta(&"m5_checkpoint_global_position")
		return

	var position_variant = CHECKPOINT_POSITIONS.get(active_checkpoint_id)
	if position_variant is Vector2:
		level.set_meta(
			&"m5_checkpoint_global_position",
			blockout.to_global(position_variant as Vector2)
		)


func _build_access_gates() -> void:
	stage_two_gate = _create_gate_body(
		"M503StageTwoGate",
		Vector2(1035.0, 850.0),
		Vector2(70.0, 2300.0),
		COLOR_LOCKED
	)
	stage_two_gate_label = _create_world_label(
		"M503StageTwoGateLabel",
		Vector2(1035.0, 520.0),
		Vector2(500.0, 60.0),
		COLOR_LOCKED
	)

	relay_gate = _create_gate_body(
		"M503RelayGate",
		Vector2(0.0, 1125.0),
		Vector2(270.0, 52.0),
		COLOR_LOCKED
	)
	relay_gate_label = _create_world_label(
		"M503RelayGateLabel",
		Vector2(0.0, 1090.0),
		Vector2(620.0, 56.0),
		COLOR_LOCKED
	)


func _create_gate_body(
	node_name: String,
	local_position: Vector2,
	size: Vector2,
	color: Color
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = local_position
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.z_index = 10
	blockout.add_child(body)

	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.name = "Collision"
	collision.shape = shape
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5),
		Vector2(-size.x * 0.5, size.y * 0.5),
	])
	visual.color = Color(color.r, color.g, color.b, 0.72)
	body.add_child(visual)
	return body


func _create_world_label(
	node_name: String,
	center: Vector2,
	size: Vector2,
	color: Color
) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = center - size * 0.5
	label.size = size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.z_index = 13
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", color)
	blockout.add_child(label)
	return label


func _find_nearby_sync() -> StringName:
	var best_id: StringName = &""
	var best_distance := INF
	var count := _get_sync_count()

	for sync_id in SYNC_IDS:
		if active_syncs.has(sync_id):
			continue
		if sync_id in [&"C", &"D"] and count < STAGE_TWO_REQUIRED:
			continue
		var marker := sync_markers.get(sync_id) as Node2D
		if marker == null or not is_instance_valid(marker):
			continue
		var distance := player.global_position.distance_to(marker.global_position)
		if distance <= INTERACTION_DISTANCE and distance < best_distance:
			best_distance = distance
			best_id = sync_id

	return best_id


func _attempt_activate(sync_id: StringName) -> void:
	if sync_id not in SYNC_IDS:
		return
	if active_syncs.has(sync_id):
		return
	if sync_id in [&"C", &"D"] and _get_sync_count() < STAGE_TWO_REQUIRED:
		return

	var previous_checkpoint := active_checkpoint_id
	active_syncs[sync_id] = true
	active_checkpoint_id = sync_id
	if not _save_progress():
		active_syncs.erase(sync_id)
		active_checkpoint_id = previous_checkpoint
		save_feedback_text = "SAVE FAILED"
		save_feedback_timer = 3.0
		_apply_complete_state()
		return

	_apply_checkpoint_to_player(sync_id)
	save_feedback_text = (
		"SYNC %s + CHECKPOINT SAVED • HP RESTORED" % String(sync_id)
	)
	save_feedback_timer = 2.6
	_apply_complete_state()


func _load_progress() -> void:
	active_syncs.clear()
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		push_warning("M5.0.3 could not ensure save slot: %s" % String(slot_id))
		return

	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return

	var state_variant = payload.get(SAVE_KEY, {})
	if not (state_variant is Dictionary):
		return
	var state := state_variant as Dictionary
	var saved_ids_variant = state.get("sync_ids", [])
	if not (saved_ids_variant is Array):
		return

	for saved_variant in saved_ids_variant as Array:
		var sync_id := StringName(String(saved_variant))
		if sync_id in SYNC_IDS:
			active_syncs[sync_id] = true

	var saved_checkpoint := StringName(String(state.get("checkpoint_id", "")))
	if saved_checkpoint in SYNC_IDS and active_syncs.has(saved_checkpoint):
		active_checkpoint_id = saved_checkpoint
	else:
		active_checkpoint_id = &""
		for sync_id in SYNC_IDS:
			if active_syncs.has(sync_id):
				active_checkpoint_id = sync_id


func _save_progress() -> bool:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false

	var serialized_ids: Array[String] = []
	for sync_id in SYNC_IDS:
		if active_syncs.has(sync_id):
			serialized_ids.append(String(sync_id))

	payload[SAVE_KEY] = {
		"version": 2,
		"sync_ids": serialized_ids,
		"checkpoint_id": String(active_checkpoint_id),
		"sync_count": serialized_ids.size(),
		"stage_two_open": serialized_ids.size() >= STAGE_TWO_REQUIRED,
		"relay_chamber_open": serialized_ids.size() >= RELAY_REQUIRED,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
	}
	return SaveManager.save_slot(slot_id, payload)


func _apply_complete_state() -> void:
	for sync_id in SYNC_IDS:
		_apply_sync_visual(sync_id)
		_apply_checkpoint_visual(sync_id)
	_publish_checkpoint_meta()
	_apply_access_state()
	_refresh_sync_prompts()
	_publish_hud_state()


func _apply_sync_visual(sync_id: StringName) -> void:
	var marker := sync_markers.get(sync_id) as Node2D
	if marker == null:
		return

	var polygons: Array[Polygon2D] = []
	for child in marker.get_children():
		if child is Polygon2D:
			polygons.append(child as Polygon2D)

	var is_active := active_syncs.has(sync_id)
	var is_locked := (
		sync_id in [&"C", &"D"]
		and _get_sync_count() < STAGE_TWO_REQUIRED
	)
	if polygons.size() >= 1:
		polygons[0].color = (
			COLOR_ACTIVE
			if is_active
			else (COLOR_DIM if is_locked else COLOR_AVAILABLE)
		)
	if polygons.size() >= 2:
		polygons[1].color = (
			COLOR_ACTIVE_INNER
			if is_active
			else (COLOR_LOCKED if is_locked else COLOR_INNER)
		)

	var label := blockout.get_node_or_null(
		"Sync%sLabel" % String(sync_id)
	) as Label
	if label != null:
		label.add_theme_color_override(
			"font_color",
			COLOR_ACTIVE
			if is_active
			else (COLOR_DIM if is_locked else COLOR_AVAILABLE)
		)


func _apply_access_state() -> void:
	var count := _get_sync_count()
	var stage_two_open := count >= STAGE_TWO_REQUIRED
	var relay_open := count >= RELAY_REQUIRED

	_set_gate_open(stage_two_gate, stage_two_open)
	_set_gate_open(relay_gate, relay_open)
	_set_relay_ladder_enabled(relay_open)

	if stage_two_gate_label != null:
		stage_two_gate_label.text = (
			"STAGE 2 OPEN"
			if stage_two_open
			else "STAGE 2 LOCKED • ACTIVATE A + B • %d/2" % mini(count, 2)
		)
		stage_two_gate_label.add_theme_color_override(
			"font_color",
			COLOR_ACTIVE if stage_two_open else COLOR_LOCKED
		)
		stage_two_gate_label.visible = not stage_two_open

	if relay_gate_label != null:
		relay_gate_label.text = (
			"RELAY CHAMBER OPEN"
			if relay_open
			else "RELAY CHAMBER LOCKED • %d/4" % count
		)
		relay_gate_label.add_theme_color_override(
			"font_color",
			COLOR_ACTIVE if relay_open else COLOR_LOCKED
		)
		relay_gate_label.visible = not relay_open

	if central_counter != null:
		central_counter.text = "%d / 4" % count
		central_counter.add_theme_color_override(
			"font_color",
			COLOR_ACTIVE if relay_open else COLOR_LOCKED
		)


func _set_gate_open(gate: StaticBody2D, is_open: bool) -> void:
	if gate == null or not is_instance_valid(gate):
		return
	var collision := gate.get_node_or_null("Collision") as CollisionShape2D
	if collision != null:
		collision.set_deferred("disabled", is_open)
	var visual := gate.get_node_or_null("Visual") as CanvasItem
	if visual != null:
		visual.visible = not is_open


func _set_relay_ladder_enabled(enabled: bool) -> void:
	if central_descent_ladder == null:
		return
	if not is_instance_valid(central_descent_ladder):
		return
	if enabled:
		if not central_descent_ladder.is_in_group(&"ladder_area"):
			central_descent_ladder.add_to_group(&"ladder_area")
	else:
		if central_descent_ladder.is_in_group(&"ladder_area"):
			central_descent_ladder.remove_from_group(&"ladder_area")


func _refresh_sync_prompts() -> void:
	if player == null:
		return
	var count := _get_sync_count()
	for sync_id in SYNC_IDS:
		var prompt := sync_prompt_labels.get(sync_id) as Label
		var marker := sync_markers.get(sync_id) as Node2D
		if prompt == null or marker == null:
			continue

		if active_syncs.has(sync_id):
			prompt.text = "SYNCHRONIZED"
			prompt.add_theme_color_override("font_color", COLOR_ACTIVE)
			prompt.visible = true
			continue

		var distance := player.global_position.distance_to(marker.global_position)
		if sync_id in [&"C", &"D"] and count < STAGE_TWO_REQUIRED:
			prompt.text = "LOCKED • NEED 2/4"
			prompt.add_theme_color_override("font_color", COLOR_LOCKED)
			prompt.visible = distance <= LOCKED_HINT_DISTANCE
			continue

		prompt.text = "F / Y • ACTIVATE"
		prompt.add_theme_color_override("font_color", COLOR_AVAILABLE)
		prompt.visible = sync_id == nearby_sync_id


func _publish_hud_state() -> void:
	if level == null:
		return
	var count := _get_sync_count()
	level.set_meta(&"m5_sync_count", count)
	level.set_meta(&"m5_stage_two_open", count >= STAGE_TWO_REQUIRED)
	level.set_meta(&"m5_relay_open", count >= RELAY_REQUIRED)
	level.set_meta(&"m5_save_feedback", save_feedback_text)
	level.set_meta(&"m5_checkpoint_id", String(active_checkpoint_id))


func _get_sync_count() -> int:
	var count := 0
	for sync_id in SYNC_IDS:
		if active_syncs.has(sync_id):
			count += 1
	return count


func _suppress_shared_gamepad_reload() -> void:
	if player == null:
		return
	if not player.has_method("get_weapon_controller"):
		return
	var weapon = player.call("get_weapon_controller")
	if weapon == null:
		return
	if weapon.has_method("suppress_next_reload_input"):
		weapon.call("suppress_next_reload_input")
