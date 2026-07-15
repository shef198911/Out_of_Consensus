extends Node2D

enum WeaponPose {
	HOLSTERED,
	DRAWING,
	DRAWN,
	HOLSTERING,
}

const ASSET_ROOT := "res://gameplay/player/rin_v002/assets"
const VISUAL_SCALE := 1.0
const VISUAL_OFFSET := Vector2(0.0, -19.0)
const CROUCH_VISUAL_SCALE := Vector2(1.0, 1.0)
const CROUCH_VISUAL_OFFSET := VISUAL_OFFSET
const HOLSTER_DELAY := 10.0
const LADDER_INPUT_DEADZONE := 0.34

const WEAPON_RELAY := &"relay_9"
const WEAPON_VEKTOR := &"vektor_12"

var player: PlayerController
var weapon: WeaponController
var level: Node
var body_sprite: AnimatedSprite2D
var weapon_sprite: Sprite2D
var hidden_visuals: Array[CanvasItem] = []

var weapon_pose: int = WeaponPose.HOLSTERED
var displayed_weapon_id: StringName = WEAPON_RELAY
var queued_weapon_id: StringName = &""
var action_kind: StringName = &""
var action_chain: StringName = &""
var action_locked := false
var holster_timer := 0.0
var combat_context_active := false
var pending_fire_after_draw := false
var last_ladder_active := false
var last_ledge_active := false
var last_ledge_pulling := false
var last_movement_state := -1
var last_vertical_axis := 0.0
var reload_active := false


func _ready() -> void:
	player = get_parent().get_parent() as PlayerController
	if player == null:
		set_process(false)
		set_physics_process(false)
		return

	level = player.get_parent()
	weapon = player.get_node_or_null("WeaponController") as WeaponController

	body_sprite = AnimatedSprite2D.new()
	body_sprite.name = "RinV002AnimatedSprite"
	body_sprite.sprite_frames = _build_sprite_frames()
	body_sprite.position = VISUAL_OFFSET
	# Rin v003 source frames face right. VisualRoot owns horizontal mirroring.
	body_sprite.scale = Vector2(VISUAL_SCALE, VISUAL_SCALE)
	body_sprite.centered = true
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body_sprite.z_index = 6
	add_child(body_sprite)
	body_sprite.animation_finished.connect(_on_animation_finished)

	_install_weapon_sprite()
	_collect_and_hide_placeholder_visuals()
	_connect_signals()

	displayed_weapon_id = _get_active_weapon_id()
	if displayed_weapon_id.is_empty():
		displayed_weapon_id = WEAPON_RELAY
	_set_combat_enabled(false)
	_play(&"base_idle", true)

	last_ladder_active = bool(player.get("ladder_active"))
	last_ledge_active = bool(player.get("ledge_active"))
	last_ledge_pulling = bool(player.get("ledge_pulling_up"))
	last_movement_state = int(player.movement_state)
	process_priority = 1100
	process_physics_priority = -100


func _process(delta: float) -> void:
	if player == null or body_sprite == null:
		return

	_keep_placeholder_visuals_hidden()
	_update_combat_context(delta)
	_update_traversal_edges()
	_update_movement_edges()
	_update_visual_state()
	_update_weapon_overlay()


func _physics_process(_delta: float) -> void:
	# WeaponController fires later on the same physics tick. Keep its real muzzle
	# marker synchronized with the standalone Rin weapon model first.
	_update_runtime_muzzle()


func _connect_signals() -> void:
	if not player.movement_state_changed.is_connected(_on_movement_state_changed):
		player.movement_state_changed.connect(_on_movement_state_changed)
	if not player.player_damaged.is_connected(_on_player_damaged):
		player.player_damaged.connect(_on_player_damaged)
	if weapon == null:
		return
	if not weapon.shot_fired.is_connected(_on_shot_fired):
		weapon.shot_fired.connect(_on_shot_fired)
	if not weapon.reload_state_changed.is_connected(_on_reload_state_changed):
		weapon.reload_state_changed.connect(_on_reload_state_changed)
	if not weapon.weapon_changed.is_connected(_on_weapon_changed):
		weapon.weapon_changed.connect(_on_weapon_changed)


func _install_weapon_sprite() -> void:
	if weapon == null:
		return
	var aim_pivot := weapon.get_node_or_null("AimPivot") as Node2D
	if aim_pivot == null:
		return
	weapon_sprite = Sprite2D.new()
	weapon_sprite.name = "RinStandaloneWeapon"
	weapon_sprite.centered = true
	weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_sprite.z_index = 8
	aim_pivot.add_child(weapon_sprite)
	weapon_sprite.visible = false
	_apply_weapon_sprite_asset()


func _collect_and_hide_placeholder_visuals() -> void:
	hidden_visuals.clear()
	var visual_root := get_parent()
	for node_name in ["Body", "Core", "FaceMarker", "FootMarker"]:
		var visual := visual_root.get_node_or_null(node_name) as CanvasItem
		if visual != null:
			hidden_visuals.append(visual)

	for node_path in [
		"WeaponController/AimPivot/WeaponLine",
		"WeaponController/AimPivot/WeaponCore",
		"WeaponController/AimPivot/Muzzle/MuzzleFlash",
	]:
		var visual := player.get_node_or_null(node_path) as CanvasItem
		if visual != null:
			hidden_visuals.append(visual)
	_keep_placeholder_visuals_hidden()


func _keep_placeholder_visuals_hidden() -> void:
	for visual in hidden_visuals:
		if visual == null or not is_instance_valid(visual):
			continue
		var value := visual.self_modulate
		value.a = 0.0
		visual.self_modulate = value


func _update_combat_context(delta: float) -> void:
	var active_enemies := 0
	if level != null:
		active_enemies = int(level.get_meta(&"m5_enemy_active_count", 0))
	combat_context_active = active_enemies > 0

	if player.is_dead:
		holster_timer = 0.0
		_set_combat_enabled(false)
		return

	var traversal_active := bool(player.get("ladder_active")) or bool(player.get("ledge_active"))
	if traversal_active:
		holster_timer = 0.0
		_set_combat_enabled(false)
		return

	# Never let automatic draw/holster logic replace a hurt, landing, traversal,
	# reload or shot animation before that action has finished.
	if action_locked:
		if action_kind in [&"shoot", &"reload"] and weapon_pose == WeaponPose.DRAWN:
			_set_combat_enabled(true)
		if Input.is_action_pressed(&"fire"):
			holster_timer = 0.0
		return

	var wants_weapon := Input.is_action_pressed(&"fire") or Input.is_action_just_pressed(&"reload")
	if wants_weapon:
		_face_body_to_aim()
	if weapon_pose == WeaponPose.HOLSTERED:
		holster_timer = 0.0
		_set_combat_enabled(false)
		if wants_weapon:
			pending_fire_after_draw = Input.is_action_pressed(&"fire")
			_begin_draw(_get_active_weapon_id())
		return

	if weapon_pose in [WeaponPose.DRAWING, WeaponPose.HOLSTERING]:
		_set_combat_enabled(false)
		return

	if reload_active or wants_weapon:
		holster_timer = 0.0
	else:
		holster_timer += delta

	_set_combat_enabled(true)
	if holster_timer >= HOLSTER_DELAY:
		holster_timer = 0.0
		_begin_holster(false)


func _begin_draw(requested_weapon_id: StringName) -> void:
	if requested_weapon_id.is_empty():
		requested_weapon_id = WEAPON_RELAY
	displayed_weapon_id = requested_weapon_id
	queued_weapon_id = &""
	weapon_pose = WeaponPose.DRAWING
	_set_combat_enabled(false)
	var animation := &"draw_vektor12" if displayed_weapon_id == WEAPON_VEKTOR else &"draw_relay9"
	if _is_crouched_visual_state():
		animation = &"crouch_draw_vektor12" if displayed_weapon_id == WEAPON_VEKTOR else &"crouch_draw_relay9"
	_start_action(animation, &"weapon_draw")


func _begin_holster(for_switch: bool) -> void:
	if weapon_pose != WeaponPose.DRAWN:
		return
	weapon_pose = WeaponPose.HOLSTERING
	_set_combat_enabled(false)
	var animation := (
		&"holster_vektor12" if displayed_weapon_id == WEAPON_VEKTOR else &"holster_relay9"
	)
	if _is_crouched_visual_state():
		animation = (
			&"crouch_holster_vektor12" if displayed_weapon_id == WEAPON_VEKTOR else &"crouch_holster_relay9"
		)
	action_chain = &"switch_draw" if for_switch else &""
	_start_action(animation, &"weapon_holster")

func _on_weapon_changed(_active_slot: int, weapon_id: StringName) -> void:
	if weapon_id.is_empty():
		return
	if weapon_pose == WeaponPose.HOLSTERED:
		displayed_weapon_id = weapon_id
		_apply_weapon_sprite_asset()
		return
	if weapon_id == displayed_weapon_id:
		return
	queued_weapon_id = weapon_id
	if weapon_pose == WeaponPose.DRAWN and not action_locked:
		_begin_holster(true)


func _on_shot_fired() -> void:
	if player.is_dead or weapon_pose != WeaponPose.DRAWN:
		return
	if bool(player.get("ledge_active")) or bool(player.get("ladder_active")):
		return
	_face_body_to_aim()
	_update_runtime_muzzle()
	_set_combat_enabled(true)
	holster_timer = 0.0
	var suffix := _get_aim_suffix()
	var prefix := "vektor12" if displayed_weapon_id == WEAPON_VEKTOR else "relay9"
	if player.movement_state in [
		PlayerController.MovementState.CROUCH_IDLE,
		PlayerController.MovementState.CROUCH_MOVE,
	]:
		_start_action(StringName("crouch_shoot_%s_%s" % [prefix, suffix]), &"shoot")
		return
	_start_action(StringName("shoot_%s_%s" % [prefix, suffix]), &"shoot")


func _on_reload_state_changed(is_reloading: bool) -> void:
	reload_active = is_reloading
	if not is_reloading or weapon_pose != WeaponPose.DRAWN or player.is_dead:
		return
	var animation := &"reload_vektor12" if displayed_weapon_id == WEAPON_VEKTOR else &"reload_relay9"
	if _is_crouched_visual_state():
		animation = (
			&"crouch_reload_vektor12" if displayed_weapon_id == WEAPON_VEKTOR else &"crouch_reload_relay9"
		)
	_start_action(animation, &"reload")
	var definition := weapon.get_active_definition() if weapon != null else null
	if definition != null:
		body_sprite.speed_scale = 1.0 / maxf(float(definition.reload_time), 0.1)


func _on_movement_state_changed(previous_state: int, new_state: int) -> void:
	last_movement_state = previous_state
	if new_state == PlayerController.MovementState.HURT and not player.is_dead:
		if action_kind in [&"weapon_draw", &"weapon_holster"]:
			_resolve_interrupted_weapon_action()
		# player_damaged selects light/heavy/knockback. Keep this only as a
		# defensive fallback if the movement signal arrives without damage data.
		if action_kind != &"hurt":
			_start_action(&"hurt_light", &"hurt")
	elif new_state == PlayerController.MovementState.DEAD:
		_set_combat_enabled(false)
		weapon_pose = WeaponPose.HOLSTERED
		_start_action(&"death", &"death")


func _on_player_damaged(packet: DamagePacket, final_amount: float) -> void:
	if player == null or player.is_dead:
		return
	if action_kind in [&"weapon_draw", &"weapon_holster", &"reload", &"shoot"]:
		_resolve_interrupted_weapon_action()
	var animation := &"hurt_light"
	if not packet.knockback.is_zero_approx() and packet.knockback.length() >= 160.0:
		animation = &"knockback"
	elif packet.is_heavy or final_amount >= 28.0:
		animation = &"hurt_heavy"
	_start_action(animation, &"hurt")


func _sync_body_facing_to_aim() -> void:
	if weapon == null or weapon_pose != WeaponPose.DRAWN or player.is_dead:
		return
	# While running, locomotion remains the owner of Rin's body direction. This
	# prevents an aimed cursor behind her from making the run animation backpedal.
	if (
		not bool(player.get("ladder_active"))
		and absf(player.velocity.x) >= player.config.run_animation_threshold
	):
		return
	if float(weapon.get("aim_input_strength")) <= 0.05:
		return
	var direction := _get_aim_direction()
	if absf(direction.x) <= 0.05:
		return
	var facing := signf(direction.x)
	player.facing_direction = facing
	player.camera_look_direction = facing
	var visual_root := get_parent() as Node2D
	if visual_root != null:
		visual_root.scale.x = facing * absf(visual_root.scale.x)


func _resolve_interrupted_weapon_action() -> void:
	if action_kind == &"weapon_draw":
		weapon_pose = WeaponPose.HOLSTERED
		_set_combat_enabled(false)
	elif action_kind == &"weapon_holster":
		weapon_pose = WeaponPose.HOLSTERED
		_set_combat_enabled(false)
	action_kind = &""
	action_chain = &""
	action_locked = false
	body_sprite.speed_scale = 1.0


func _update_traversal_edges() -> void:
	var ladder_active := bool(player.get("ladder_active"))
	var ledge_active := bool(player.get("ledge_active"))
	var ledge_pulling := bool(player.get("ledge_pulling_up"))

	if ladder_active and not last_ladder_active:
		if action_kind in [&"weapon_draw", &"weapon_holster", &"reload", &"shoot"]:
			_resolve_interrupted_weapon_action()
		last_vertical_axis = _read_vertical_axis()
		action_chain = &""
		action_locked = false
	elif not ladder_active and last_ladder_active:
		action_locked = false
		action_chain = &""
		body_sprite.speed_scale = 1.0
		last_movement_state = -1
		if last_vertical_axis < -LADDER_INPUT_DEADZONE:
			action_chain = &"ladder_exit_top"
			_start_action(&"ladder_finish_back", &"ladder_finish")
		elif last_vertical_axis > LADDER_INPUT_DEADZONE:
			_start_action(&"ladder_center_exit_bottom", &"ladder_exit")

	if ledge_active and not last_ledge_active:
		if action_kind in [&"weapon_draw", &"weapon_holster", &"reload", &"shoot"]:
			_resolve_interrupted_weapon_action()
		_start_action(&"ledge_grab", &"ledge_grab")
	elif ledge_active and ledge_pulling and not last_ledge_pulling:
		_start_action(&"ledge_climb_up", &"ledge_climb")
	elif not ledge_active and last_ledge_active and not last_ledge_pulling:
		if player.velocity.y > 0.0:
			_start_action(&"ledge_drop", &"ledge_drop")

	last_ladder_active = ladder_active
	last_ledge_active = ledge_active
	last_ledge_pulling = ledge_pulling


func _update_movement_edges() -> void:
	if action_locked or player.is_dead:
		return
	var state := int(player.movement_state)
	if state == last_movement_state:
		return
	var previous_state := last_movement_state
	last_movement_state = state
	var previous_was_crouch := (
		previous_state
		in [
			PlayerController.MovementState.CROUCH_IDLE,
			PlayerController.MovementState.CROUCH_MOVE,
		]
	)
	var current_is_crouch := (
		state
		in [
			PlayerController.MovementState.CROUCH_IDLE,
			PlayerController.MovementState.CROUCH_MOVE,
		]
	)

	if current_is_crouch and not previous_was_crouch:
		_start_action(&"base_crouch_enter", &"crouch_enter")
		return
	if (
		previous_was_crouch
		and not current_is_crouch
		and (
			state
			in [
				PlayerController.MovementState.IDLE,
				PlayerController.MovementState.RUN,
			]
		)
	):
		_start_action(&"base_crouch_exit", &"crouch_exit")
		return

	match state:
		PlayerController.MovementState.JUMP_RISE:
			_start_action(&"base_jump_start", &"jump_start")
		PlayerController.MovementState.LAND:
			_start_action(&"base_land", &"land")


func _update_visual_state() -> void:
	if player.is_dead:
		if action_kind.is_empty() and body_sprite.animation != &"death_idle":
			_play(&"death_idle", true)
		return
	if action_locked:
		return

	if (
		weapon_pose == WeaponPose.DRAWN
		and not bool(player.get("ledge_active"))
		and not bool(player.get("ladder_active"))
	):
		_sync_body_facing_to_aim()

	if bool(player.get("ledge_active")):
		if bool(player.get("ledge_pulling_up")):
			_play(&"ledge_climb_up")
		else:
			_play(&"ledge_hang_idle")
		return

	if bool(player.get("ladder_active")):
		var vertical := _read_vertical_axis()
		last_vertical_axis = vertical
		if absf(vertical) < LADDER_INPUT_DEADZONE:
			_play(&"ladder_back_idle")
		elif vertical < 0.0:
			_play(&"ladder_climb_up_back")
		else:
			_play(&"ladder_climb_down_back")
		body_sprite.speed_scale = clampf(absf(vertical), 0.65, 1.0)
		return

	match player.movement_state:
		PlayerController.MovementState.RUN:
			_play(&"base_run")
		PlayerController.MovementState.CROUCH_MOVE:
			if weapon_pose == WeaponPose.DRAWN:
				_play_crouch_aim()
			else:
				_play(&"base_crouch_walk")
		PlayerController.MovementState.CROUCH_IDLE:
			if weapon_pose == WeaponPose.DRAWN:
				_play_crouch_aim()
			else:
				_play(&"base_crouch_idle")
		PlayerController.MovementState.JUMP_RISE:
			_play(&"base_jump_rise")
		PlayerController.MovementState.FALL:
			_play(&"base_fall_loop")
		PlayerController.MovementState.HURT:
			_play(&"hurt_light")
		_:
			if weapon_pose == WeaponPose.DRAWN:
				var prefix := "vektor12" if displayed_weapon_id == WEAPON_VEKTOR else "relay9"
				_play(StringName("aim_%s_%s" % [prefix, _get_aim_suffix()]))
			else:
				_play(&"base_idle")


func _play_crouch_aim() -> void:
	var prefix := "vektor12" if displayed_weapon_id == WEAPON_VEKTOR else "relay9"
	if player.movement_state == PlayerController.MovementState.CROUCH_MOVE:
		var walk_animation := StringName("crouch_walk_%s_forward_0" % prefix)
		if body_sprite.sprite_frames.has_animation(walk_animation):
			_play(walk_animation)
			return
	_play(StringName("crouch_aim_%s_%s" % [prefix, _get_aim_suffix()]))


func _update_weapon_overlay() -> void:
	if weapon_sprite == null:
		return
	# The current Rin v003/v004 body frames already contain weapon art for aim,
	# shoot, reload and transitions. A separate overlay currently creates the
	# floating/duplicated gun seen in-game, so keep it disabled until the fully
	# redrawn socket-based pack is installed.
	weapon_sprite.visible = false
	return
	var traversal := bool(player.get("ladder_active")) or bool(player.get("ledge_active"))
	var movement_base := (
		player.movement_state
		in [
			PlayerController.MovementState.RUN,
			PlayerController.MovementState.IDLE,
			PlayerController.MovementState.CROUCH_IDLE,
			PlayerController.MovementState.CROUCH_MOVE,
			PlayerController.MovementState.JUMP_RISE,
			PlayerController.MovementState.FALL,
			PlayerController.MovementState.LAND,
		]
	)
	var baked_action := (
		action_kind in [&"weapon_draw", &"weapon_holster", &"death", &"hurt"]
	)
	weapon_sprite.visible = (
		weapon_pose == WeaponPose.DRAWN
		and not player.is_dead
		and not baked_action
		and movement_base
		and not traversal
	)
	if weapon_sprite.visible:
		_apply_weapon_sprite_asset()
		var direction := _get_aim_direction()
		weapon_sprite.flip_v = direction.x < 0.0


func _apply_weapon_sprite_asset() -> void:
	if weapon_sprite == null:
		return
	if displayed_weapon_id == WEAPON_VEKTOR:
		weapon_sprite.texture = load("%s/weapons/vektor12/vektor12_world_left.png" % ASSET_ROOT)
		weapon_sprite.scale = Vector2(0.34, 0.34)
		# Asset metadata uses mirrored X coordinates. Converted grip is (62, 42).
		weapon_sprite.offset = Vector2(2.0, -10.0)
	else:
		weapon_sprite.texture = load("%s/weapons/relay9/relay9_world_left.png" % ASSET_ROOT)
		weapon_sprite.scale = Vector2(0.42, 0.42)
		# Converted grip is (47, 44).
		weapon_sprite.offset = Vector2(1.0, -12.0)


func _update_runtime_muzzle() -> void:
	if weapon == null:
		return
	var muzzle := weapon.get_node_or_null("AimPivot/Muzzle") as Marker2D
	if muzzle == null:
		return
	var muzzle_offset := Vector2.ZERO
	var crouched := player.movement_state in [
		PlayerController.MovementState.CROUCH_IDLE,
		PlayerController.MovementState.CROUCH_MOVE,
	]
	if displayed_weapon_id == WEAPON_VEKTOR:
		muzzle_offset = Vector2(44.0, 0.0) if crouched else Vector2(31.0, -29.0)
	else:
		muzzle_offset = Vector2(32.0, 0.0) if crouched else Vector2(22.0, -31.0)

	# The AimPivot rotates 180 degrees for left aim and the weapon sprite flips
	# vertically to stay upright. Mirror the marker's local Y the same way.
	if _get_aim_direction().x < 0.0:
		muzzle_offset.y = -muzzle_offset.y
	muzzle.position = muzzle_offset


func _get_aim_direction() -> Vector2:
	if weapon == null:
		return Vector2(float(player.facing_direction), 0.0)
	var value = weapon.get("aim_direction")
	if value is Vector2 and not (value as Vector2).is_zero_approx():
		return value as Vector2
	return Vector2(float(player.facing_direction), 0.0)


func _face_body_to_aim() -> void:
	var direction := _get_aim_direction()
	if absf(direction.x) <= 0.05:
		return
	var facing := signf(direction.x)
	player.facing_direction = facing
	player.camera_look_direction = facing
	var visual_root := get_parent() as Node2D
	if visual_root != null:
		visual_root.scale.x = facing * absf(visual_root.scale.x)


func _get_aim_suffix() -> String:
	var direction := _get_aim_direction()
	if direction.y >= 0.45:
		return "down_diag"
	if direction.y >= -0.18:
		return "forward_0"
	var degrees := rad_to_deg(atan2(-direction.y, maxf(absf(direction.x), 0.0001)))
	if degrees < 40.0:
		return "up_30"
	if degrees < 60.0:
		return "up_50"
	if degrees < 80.0:
		return "up_70"
	return "up_90"


func _read_vertical_axis() -> float:
	var axis := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		axis -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		axis += 1.0
	if not is_zero_approx(axis):
		return clampf(axis, -1.0, 1.0)

	for device_id in Input.get_connected_joypads():
		var joy_axis := Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)
		if Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_UP):
			joy_axis = -1.0
		elif Input.is_joy_button_pressed(device_id, JOY_BUTTON_DPAD_DOWN):
			joy_axis = 1.0
		if absf(joy_axis) > absf(axis):
			axis = joy_axis
	return clampf(axis, -1.0, 1.0)


func _get_active_weapon_id() -> StringName:
	if weapon != null and weapon.has_method(&"get_active_weapon_id"):
		return StringName(String(weapon.call(&"get_active_weapon_id")))
	return WEAPON_RELAY


func _set_combat_enabled(enabled: bool) -> void:
	if weapon != null:
		if weapon.is_node_ready() and weapon.has_method(&"set_combat_enabled"):
			weapon.call(&"set_combat_enabled", enabled)
		else:
			weapon.set("combat_enabled", enabled)


func _start_action(animation: StringName, kind: StringName) -> void:
	if body_sprite == null or not body_sprite.sprite_frames.has_animation(animation):
		return
	action_kind = kind
	action_locked = true
	body_sprite.speed_scale = 1.0
	_play(animation, true)


func _on_animation_finished() -> void:
	var finished_kind := action_kind
	action_kind = &""
	action_locked = false
	body_sprite.speed_scale = 1.0

	match finished_kind:
		&"weapon_draw":
			weapon_pose = WeaponPose.DRAWN
			_apply_weapon_sprite_asset()
			_set_combat_enabled(true)
			if pending_fire_after_draw and weapon != null:
				pending_fire_after_draw = false
				weapon.call_deferred(&"try_fire")
				return
			if not queued_weapon_id.is_empty() and queued_weapon_id != displayed_weapon_id:
				_begin_holster(true)
				return
		&"weapon_holster":
			weapon_pose = WeaponPose.HOLSTERED
			pending_fire_after_draw = false
			_set_combat_enabled(false)
			if (
				not queued_weapon_id.is_empty()
				and action_chain == &"switch_draw"
			):
				displayed_weapon_id = queued_weapon_id
				queued_weapon_id = &""
				action_chain = &""
				_begin_draw(displayed_weapon_id)
				return
		&"shoot":
			holster_timer = 0.0
		&"death":
			_play(&"death_idle", true)
			return
		&"ladder_enter":
			if action_chain == &"ladder_start" and bool(player.get("ladder_active")):
				action_chain = &""
				_start_action(&"ladder_start_back", &"ladder_start")
				return
		&"ladder_finish":
			if action_chain == &"ladder_exit_top":
				action_chain = &""
				_start_action(&"ladder_exit_top", &"ladder_exit")
				return

	if (
		weapon_pose == WeaponPose.DRAWN
		and not queued_weapon_id.is_empty()
		and queued_weapon_id != displayed_weapon_id
	):
		_begin_holster(true)
		return

	action_chain = &""
	_update_visual_state()


func _play(animation: StringName, restart: bool = false) -> void:
	if body_sprite == null or not body_sprite.sprite_frames.has_animation(animation):
		return
	if body_sprite.animation != animation:
		body_sprite.speed_scale = 1.0
		_apply_animation_transform(animation)
		body_sprite.play(animation)
	elif restart:
		_apply_animation_transform(animation)
		body_sprite.stop()
		body_sprite.play(animation)


func _is_crouched_visual_state() -> bool:
	return player != null and player.movement_state in [
		PlayerController.MovementState.CROUCH_IDLE,
		PlayerController.MovementState.CROUCH_MOVE,
	]


func _apply_animation_transform(animation: StringName) -> void:
	var animation_text := String(animation)
	if (
		animation_text.begins_with("base_crouch")
		or animation_text.begins_with("crouch_shoot")
		or animation_text.begins_with("crouch_aim")
		or animation_text.begins_with("crouch_walk")
		or animation_text.begins_with("crouch_draw")
		or animation_text.begins_with("crouch_holster")
		or animation_text.begins_with("crouch_reload")
	):
		body_sprite.position = CROUCH_VISUAL_OFFSET
		body_sprite.scale = CROUCH_VISUAL_SCALE
	else:
		body_sprite.position = VISUAL_OFFSET
		body_sprite.scale = Vector2(VISUAL_SCALE, VISUAL_SCALE)


func _build_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	_add(frames, &"base_idle", "animations/base/idle", 1, 1.0, true)
	_add(frames, &"base_run", "animations/base/run", 8, 12.0, true)
	_add(frames, &"base_jump_start", "animations/base/jump_start", 3, 10.0, false)
	_add(frames, &"base_jump_rise", "animations/base/jump_rise", 2, 8.0, true)
	_add(frames, &"base_fall_loop", "animations/base/fall_loop", 2, 8.0, true)
	_add(frames, &"base_land", "animations/base/land", 3, 10.0, false)
	_add(frames, &"base_crouch_enter", "animations/base/crouch_enter", 3, 10.0, false)
	_add(frames, &"base_crouch_idle", "animations/base/crouch_idle", 1, 1.0, true)
	_add(frames, &"base_crouch_walk", "animations/base/crouch_walk", 6, 10.0, true)
	_add(frames, &"base_crouch_exit", "animations/base/crouch_exit", 3, 10.0, false)

	_add(frames, &"hurt_light", "animations/combat/body/hurt_light", 1, 7.0, false)
	_add(frames, &"hurt_heavy", "animations/combat/body/hurt_heavy", 1, 7.0, false)
	_add(frames, &"knockback", "animations/combat/body/knockback", 2, 9.0, false)
	_add(frames, &"death", "animations/combat/body/death", 4, 7.0, false)
	_add(frames, &"death_idle", "animations/combat/body/death_idle", 1, 1.0, true)

	_add(frames, &"ladder_back_idle", "animations/traversal/ladder_back_idle", 1, 1.0, true)
	_add(frames, &"ladder_side_idle", "animations/traversal/ladder_back_idle", 1, 1.0, true)
	_add(frames, &"ladder_center_enter", "animations/traversal/ladder_center_enter", 3, 8.0, false)
	_add(frames, &"ladder_enter_side", "animations/traversal/ladder_center_enter", 3, 8.0, false)
	_add(
		frames, &"ladder_start_back", "animations/traversal/ladder_start_climb_back", 2, 8.0, false
	)
	_add(
		frames, &"ladder_start_side", "animations/traversal/ladder_start_climb_back", 2, 8.0, false
	)
	_add(frames, &"ladder_climb_up_back", "animations/traversal/ladder_climb_up_back", 8, 8.0, true)
	_add(
		frames,
		&"ladder_climb_down_back",
		"animations/traversal/ladder_climb_down_back",
		8,
		8.0,
		true
	)
	_add(frames, &"ladder_climb_up_side", "animations/traversal/ladder_climb_up_back", 8, 8.0, true)
	_add(frames, &"ladder_climb_down_side", "animations/traversal/ladder_climb_down_back", 8, 8.0, true)
	_add(
		frames,
		&"ladder_finish_back",
		"animations/traversal/ladder_finish_climb_back",
		4,
		8.0,
		false
	)
	_add(
		frames,
		&"ladder_finish_side",
		"animations/traversal/ladder_finish_climb_back",
		4,
		8.0,
		false
	)
	_add(frames, &"ladder_exit_top", "animations/traversal/ladder_exit_top", 3, 10.0, false)
	_add(
		frames,
		&"ladder_center_exit_bottom",
		"animations/traversal/ladder_center_exit_bottom",
		3,
		8.0,
		false
	)

	_add(frames, &"ledge_grab", "animations/traversal/ledge_grab", 5, 10.0, false)
	_add(frames, &"ledge_hang_idle", "animations/traversal/ledge_hang_idle", 1, 1.0, true)
	_add(frames, &"ledge_climb_up", "animations/traversal/ledge_climb_up", 5, 8.0, false)
	_add(frames, &"ledge_drop", "animations/traversal/ledge_drop", 4, 9.0, false)

	_add(
		frames,
		&"draw_relay9",
		"animations/weapon_transitions/draw_relay9_from_thigh",
		5,
		10.0,
		false
	)
	_add(
		frames,
		&"holster_relay9",
		"animations/weapon_transitions/holster_relay9_to_thigh",
		5,
		10.0,
		false
	)
	_add(
		frames,
		&"draw_vektor12",
		"animations/weapon_transitions/draw_vektor_from_back",
		4,
		10.0,
		false
	)
	_add(
		frames,
		&"holster_vektor12",
		"animations/weapon_transitions/holster_vektor_to_back",
		4,
		10.0,
		false
	)

	_add(
		frames,
		&"crouch_draw_relay9",
		"animations/weapon_transitions/crouch_draw_relay9",
		5,
		10.0,
		false
	)
	_add(
		frames,
		&"crouch_holster_relay9",
		"animations/weapon_transitions/crouch_holster_relay9",
		5,
		10.0,
		false
	)
	_add(
		frames,
		&"crouch_draw_vektor12",
		"animations/weapon_transitions/crouch_draw_vektor12",
		4,
		10.0,
		false
	)
	_add(
		frames,
		&"crouch_holster_vektor12",
		"animations/weapon_transitions/crouch_holster_vektor12",
		4,
		10.0,
		false
	)
	for weapon_name in ["relay9", "vektor12"]:
		for suffix in ["forward_0", "up_30", "up_50", "up_70", "up_90", "down_diag"]:
			_add(
				frames,
				StringName("aim_%s_%s" % [weapon_name, suffix]),
				"animations/aiming/%s/aim_%s" % [weapon_name, suffix],
				1,
				1.0,
				true
			)
			_add(
				frames,
				StringName("shoot_%s_%s" % [weapon_name, suffix]),
				"animations/combat/%s/shoot_%s" % [weapon_name, suffix],
				2,
				16.0,
				false
			)
			_add(
				frames,
				StringName("crouch_aim_%s_%s" % [weapon_name, suffix]),
				"animations/combat/%s/crouch_shoot_%s" % [weapon_name, suffix],
				1,
				1.0,
				true
			)
			_add(
				frames,
				StringName("crouch_shoot_%s_%s" % [weapon_name, suffix]),
				"animations/combat/%s/crouch_shoot_%s" % [weapon_name, suffix],
				3 if weapon_name == "vektor12" else 2,
				16.0,
				false
			)
			if suffix == "forward_0":
				_add(
					frames,
					StringName("crouch_walk_%s_%s" % [weapon_name, suffix]),
					"animations/combat/%s/crouch_walk_%s" % [weapon_name, suffix],
					4 if weapon_name == "vektor12" else 3,
					8.0,
					true
				)
		var reload_count := 5 if weapon_name == "relay9" else 4
		_add(
			frames,
			StringName("reload_%s" % weapon_name),
			"animations/combat/%s/reload" % weapon_name,
			reload_count,
			6.0,
			false
		)
		_add(
			frames,
			StringName("crouch_reload_%s" % weapon_name),
			"animations/combat/%s/crouch_reload" % weapon_name,
			3 if weapon_name == "relay9" else 4,
			6.0,
			false
		)
	return frames


func _add(
	frames: SpriteFrames,
	animation_name: StringName,
	relative_folder: String,
	frame_count: int,
	fps: float,
	looped: bool
) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looped)
	for index in range(frame_count):
		var path := "%s/%s/frame_%02d.png" % [ASSET_ROOT, relative_folder, index]
		var texture := load(path) as Texture2D
		if texture != null:
			frames.add_frame(animation_name, texture)
