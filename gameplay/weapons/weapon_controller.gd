class_name WeaponController
extends Node2D
# gdlint: disable=max-public-methods

signal ammo_changed(current: int, maximum: int)
signal reserve_ammo_changed(current: int, maximum: int)
signal reload_state_changed(is_reloading: bool)
signal shot_fired
signal weapon_changed(active_slot: int, weapon_id: StringName)
signal weapon_unlocked(weapon_id: StringName)

const SLOT_COUNT := 2
const PRIMARY_SLOT := 0
const SECONDARY_SLOT := 1
const WEAPON_SWITCH_LOCK := 0.18
const WEAPON_SWITCH_COOLDOWN := 0.20
const GAMEPAD_CLASSIC_VERTICAL_DEADZONE := 0.35
const GAMEPAD_ALTERNATE_AXIS_DEADZONE := 0.22
const GAMEPAD_RIGHT_X_AXIS := 2
const GAMEPAD_RIGHT_Y_AXIS := 3
const GAMEPAD_LEFT_Y_AXIS := 1
const GAMEPAD_RELOAD_BUTTON := 3
const GAMEPAD_VERTICAL_AXIS_CANDIDATES := [4, 5]

@export var definition: WeaponDefinition = preload("res://data/weapons/relay_9.tres")
@export var secondary_definition: WeaponDefinition = preload("res://data/weapons/vektor_12.tres")
@export var projectile_scene: PackedScene = preload(
	"res://gameplay/weapons/relay_projectile.tscn"
)

var magazine_ammo: int = 0
var reserve_ammo: int = -1
var fire_cooldown: float = 0.0
var reload_timer: float = 0.0
var muzzle_flash_timer: float = 0.0
var switch_lock_timer: float = 0.0
var switch_cooldown_timer: float = 0.0
var is_reloading: bool = false
var aim_direction: Vector2 = Vector2.RIGHT
var last_gamepad_aim: Vector2 = Vector2.RIGHT
var gamepad_rest_direction: Vector2 = Vector2.RIGHT
var gamepad_aim_mode: StringName = &"rest"
var aim_input_strength: float = 0.0
var mouse_aim_distance: float = 0.0
var aim_source: StringName = &"mouse"
var last_status: String = "READY"
var combat_enabled: bool = true
var suppress_reload_input_once: bool = false
var reload_input_was_pressed: bool = false
var active_slot: int = PRIMARY_SLOT
var sustained_fire_time: float = 0.0
var trigger_held_for_movement: bool = false
var gamepad_axis_baselines: Dictionary = {}
var confirmed_vertical_axis_by_device: Dictionary = {}

var slot_definitions: Array[WeaponDefinition] = []
var slot_states: Array[Dictionary] = []
var persistent_unlocked_ids: Array[StringName] = [&"relay_9"]

@onready var player: PlayerController = get_parent() as PlayerController
@onready var aim_pivot: Node2D = %AimPivot
@onready var muzzle: Marker2D = %Muzzle
@onready var muzzle_flash: Polygon2D = %MuzzleFlash
@onready var weapon_line: Line2D = %WeaponLine
@onready var weapon_core: Polygon2D = %WeaponCore


func _ready() -> void:
	_capture_gamepad_axis_baselines()
	_initialize_slots()
	muzzle_flash.visible = false
	_load_active_slot(PRIMARY_SLOT, false)


func _process(delta: float) -> void:
	_update_aim(delta)


func _physics_process(delta: float) -> void:
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	muzzle_flash_timer = maxf(muzzle_flash_timer - delta, 0.0)
	switch_lock_timer = maxf(switch_lock_timer - delta, 0.0)
	switch_cooldown_timer = maxf(switch_cooldown_timer - delta, 0.0)
	muzzle_flash.visible = combat_enabled and muzzle_flash_timer > 0.0

	if not combat_enabled:
		trigger_held_for_movement = false
		return

	_update_reload(delta)
	_update_sustained_spread(delta)
	_read_weapon_input()
	suppress_reload_input_once = false


func _initialize_slots() -> void:
	slot_definitions.clear()
	slot_states.clear()
	slot_definitions.append(definition)
	slot_definitions.append(secondary_definition)
	for slot_index in range(SLOT_COUNT):
		var slot_definition := slot_definitions[slot_index]
		var unlocked := slot_index == PRIMARY_SLOT
		slot_states.append(
			{
				"weapon_id": String(slot_definition.weapon_id),
				"unlocked": unlocked,
				"magazine_ammo": slot_definition.magazine_size,
				"reserve_ammo": slot_definition.get_initial_reserve(),
			}
		)


func configure_unlocked_weapons(unlocked_ids: Array[StringName]) -> void:
	persistent_unlocked_ids = [&"relay_9"]
	for weapon_id in unlocked_ids:
		if weapon_id not in persistent_unlocked_ids:
			persistent_unlocked_ids.append(weapon_id)
	for slot_index in range(slot_states.size()):
		var weapon_id := slot_definitions[slot_index].weapon_id
		if weapon_id in persistent_unlocked_ids:
			slot_states[slot_index]["unlocked"] = true
	if not is_slot_unlocked(active_slot):
		_load_active_slot(PRIMARY_SLOT, false)
	else:
		_emit_active_state()


func unlock_weapon(weapon_id: StringName, equip_after_unlock: bool = true) -> bool:
	var slot_index := _find_slot_by_weapon_id(weapon_id)
	if slot_index < 0:
		return false
	var was_unlocked := is_slot_unlocked(slot_index)
	slot_states[slot_index]["unlocked"] = true
	if weapon_id not in persistent_unlocked_ids:
		persistent_unlocked_ids.append(weapon_id)
	if not was_unlocked:
		weapon_unlocked.emit(weapon_id)
	if equip_after_unlock:
		_switch_to_slot(slot_index, true)
	else:
		_emit_active_state()
	return not was_unlocked


func is_weapon_unlocked(weapon_id: StringName) -> bool:
	var slot_index := _find_slot_by_weapon_id(weapon_id)
	return slot_index >= 0 and is_slot_unlocked(slot_index)


func is_slot_unlocked(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= slot_states.size():
		return false
	return bool(slot_states[slot_index].get("unlocked", false))


func get_active_definition() -> WeaponDefinition:
	return definition


func get_active_weapon_id() -> StringName:
	return definition.weapon_id


func get_active_slot() -> int:
	return active_slot


func get_active_reserve_ammo() -> int:
	return reserve_ammo


func get_active_reserve_maximum() -> int:
	return definition.maximum_reserve_ammo


func get_slot_snapshot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= slot_states.size():
		return {}
	if slot_index == active_slot:
		_store_active_slot_state()
	var state := slot_states[slot_index]
	var slot_definition := slot_definitions[slot_index]
	return {
		"slot": slot_index,
		"weapon_id": String(slot_definition.weapon_id),
		"display_name": slot_definition.display_name,
		"unlocked": bool(state.get("unlocked", false)),
		"magazine_ammo": int(state.get("magazine_ammo", slot_definition.magazine_size)),
		"magazine_size": slot_definition.magazine_size,
		"reserve_ammo": int(state.get("reserve_ammo", slot_definition.get_initial_reserve())),
		"reserve_maximum": slot_definition.maximum_reserve_ammo,
		"infinite_reserve": slot_definition.uses_infinite_reserve(),
		"active": slot_index == active_slot,
	}


func capture_weapon_state() -> Dictionary:
	_store_active_slot_state()
	var slots: Array[Dictionary] = []
	for slot_index in range(slot_states.size()):
		var state := slot_states[slot_index]
		var slot_definition := slot_definitions[slot_index]
		slots.append(
			{
				"weapon_id": String(slot_definition.weapon_id),
				"unlocked": bool(state.get("unlocked", false)),
				"magazine_ammo": int(
					state.get("magazine_ammo", slot_definition.magazine_size)
				),
				"reserve_ammo": int(
					state.get("reserve_ammo", slot_definition.get_initial_reserve())
				),
			}
		)
	return {
		"version": 2,
		"active_slot": active_slot,
		"active_weapon_id": String(definition.weapon_id),
		"slots": slots,
	}


func restore_weapon_state(snapshot: Dictionary) -> void:
	_reset_slot_ammo_to_defaults()
	for slot_index in range(slot_states.size()):
		var weapon_id := slot_definitions[slot_index].weapon_id
		slot_states[slot_index]["unlocked"] = (
			slot_index == PRIMARY_SLOT or weapon_id in persistent_unlocked_ids
		)

	var slots_variant = snapshot.get("slots", [])
	if slots_variant is Array:
		for saved_variant in slots_variant as Array:
			if not (saved_variant is Dictionary):
				continue
			var saved := saved_variant as Dictionary
			var saved_weapon_id := StringName(String(saved.get("weapon_id", "")))
			var slot_index := _find_slot_by_weapon_id(saved_weapon_id)
			if slot_index < 0:
				continue
			var slot_definition := slot_definitions[slot_index]
			var persistent_unlock := saved_weapon_id in persistent_unlocked_ids
			slot_states[slot_index]["unlocked"] = (
				bool(saved.get("unlocked", false)) or persistent_unlock or slot_index == PRIMARY_SLOT
			)
			slot_states[slot_index]["magazine_ammo"] = clampi(
				int(saved.get("magazine_ammo", slot_definition.magazine_size)),
				0,
				slot_definition.magazine_size
			)
			var saved_reserve := int(
				saved.get("reserve_ammo", slot_definition.get_initial_reserve())
			)
			slot_states[slot_index]["reserve_ammo"] = (
				-1
				if slot_definition.uses_infinite_reserve()
				else clampi(saved_reserve, 0, slot_definition.maximum_reserve_ammo)
			)
	else:
		_restore_legacy_weapon_snapshot(snapshot)

	var requested_slot := int(snapshot.get("active_slot", PRIMARY_SLOT))
	var requested_weapon_id := StringName(String(snapshot.get("active_weapon_id", "")))
	if requested_weapon_id.is_empty():
		requested_weapon_id = StringName(String(snapshot.get("weapon_id", "")))
	if not requested_weapon_id.is_empty():
		var weapon_slot := _find_slot_by_weapon_id(requested_weapon_id)
		if weapon_slot >= 0:
			requested_slot = weapon_slot
	if not is_slot_unlocked(requested_slot):
		requested_slot = PRIMARY_SLOT
	_load_active_slot(requested_slot, false)


func _restore_legacy_weapon_snapshot(snapshot: Dictionary) -> void:
	var weapon_id := StringName(String(snapshot.get("weapon_id", "relay_9")))
	var slot_index := _find_slot_by_weapon_id(weapon_id)
	if slot_index < 0:
		slot_index = PRIMARY_SLOT
	var slot_definition := slot_definitions[slot_index]
	slot_states[slot_index]["magazine_ammo"] = clampi(
		int(snapshot.get("magazine_ammo", slot_definition.magazine_size)),
		0,
		slot_definition.magazine_size
	)
	if slot_index != PRIMARY_SLOT:
		slot_states[slot_index]["unlocked"] = true


func _find_slot_by_weapon_id(weapon_id: StringName) -> int:
	for slot_index in range(slot_definitions.size()):
		if slot_definitions[slot_index].weapon_id == weapon_id:
			return slot_index
	return -1


func _update_aim(delta: float) -> void:
	var gamepad_vector := _read_gamepad_aim_vector()
	if (
		InputDeviceManager.active_device == &"gamepad"
		or gamepad_vector.length() > definition.gamepad_aim_deadzone
	):
		_update_gamepad_aim(delta, gamepad_vector)
	else:
		_update_mouse_aim()
	aim_pivot.rotation = aim_direction.angle()


func _update_mouse_aim() -> void:
	aim_source = &"mouse"
	var mouse_viewport_position := get_viewport().get_mouse_position()
	var weapon_viewport_position := get_global_transform_with_canvas().origin
	var mouse_offset := mouse_viewport_position - weapon_viewport_position
	mouse_aim_distance = mouse_offset.length()
	if mouse_aim_distance >= definition.minimum_aim_distance:
		aim_direction = mouse_offset.normalized()
		aim_input_strength = 1.0
	else:
		aim_input_strength = 0.0


func _read_gamepad_aim_vector() -> Vector2:
	var mapped_vector := Vector2(
		Input.get_action_raw_strength("aim_right")
			- Input.get_action_raw_strength("aim_left"),
		Input.get_action_raw_strength("aim_down")
			- Input.get_action_raw_strength("aim_up")
	)
	var strongest_vector := mapped_vector

	for device_id in Input.get_connected_joypads():
		_ensure_gamepad_axis_baseline(device_id)
		var right_x := Input.get_joy_axis(device_id, GAMEPAD_RIGHT_X_AXIS)
		var right_y := _read_device_vertical_aim(device_id, right_x)
		var device_vector := Vector2(right_x, right_y)
		if device_vector.length_squared() > strongest_vector.length_squared():
			strongest_vector = device_vector

	if strongest_vector.length() > definition.gamepad_aim_deadzone:
		return strongest_vector.limit_length(1.0)

	return _read_classic_gamepad_aim_vector()


func _capture_gamepad_axis_baselines() -> void:
	for device_id in Input.get_connected_joypads():
		_ensure_gamepad_axis_baseline(device_id)


func _ensure_gamepad_axis_baseline(device_id: int) -> void:
	for axis_index in GAMEPAD_VERTICAL_AXIS_CANDIDATES:
		var axis_key := "%d:%d" % [device_id, axis_index]
		if gamepad_axis_baselines.has(axis_key):
			continue
		var current_value := Input.get_joy_axis(device_id, axis_index)
		var inferred_baseline := 0.0
		if current_value <= -0.75:
			inferred_baseline = -1.0
		elif current_value >= 0.75:
			inferred_baseline = 1.0
		gamepad_axis_baselines[axis_key] = inferred_baseline


func _read_axis_delta(device_id: int, axis_index: int) -> float:
	var axis_key := "%d:%d" % [device_id, axis_index]
	var current_value := Input.get_joy_axis(device_id, axis_index)
	var baseline := float(gamepad_axis_baselines.get(axis_key, 0.0))
	return clampf(current_value - baseline, -1.0, 1.0)


func _read_device_vertical_aim(device_id: int, right_x: float) -> float:
	var standard_y := Input.get_joy_axis(device_id, GAMEPAD_RIGHT_Y_AXIS)
	if absf(standard_y) > GAMEPAD_ALTERNATE_AXIS_DEADZONE:
		confirmed_vertical_axis_by_device[device_id] = GAMEPAD_RIGHT_Y_AXIS
		return standard_y

	var confirmed_axis := int(
		confirmed_vertical_axis_by_device.get(device_id, GAMEPAD_RIGHT_Y_AXIS)
	)
	if confirmed_axis != GAMEPAD_RIGHT_Y_AXIS:
		var confirmed_value := _read_axis_delta(device_id, confirmed_axis)
		if absf(confirmed_value) > GAMEPAD_ALTERNATE_AXIS_DEADZONE:
			return confirmed_value

	var strongest_value := 0.0
	var strongest_axis := -1
	for axis_index in GAMEPAD_VERTICAL_AXIS_CANDIDATES:
		var candidate_value := _read_axis_delta(device_id, axis_index)
		if absf(candidate_value) <= GAMEPAD_ALTERNATE_AXIS_DEADZONE:
			continue
		if (
			(
				candidate_value < 0.0
				or confirmed_axis == axis_index
				or absf(right_x) > definition.gamepad_aim_deadzone
			)
			and absf(candidate_value) > absf(strongest_value)
		):
			strongest_value = candidate_value
			strongest_axis = axis_index

	if strongest_axis >= 0:
		confirmed_vertical_axis_by_device[device_id] = strongest_axis
	return strongest_value


func _read_classic_gamepad_aim_vector() -> Vector2:
	var horizontal := (
		Input.get_action_raw_strength("move_right")
			- Input.get_action_raw_strength("move_left")
	)
	var vertical := 0.0
	for device_id in Input.get_connected_joypads():
		var left_y := Input.get_joy_axis(device_id, GAMEPAD_LEFT_Y_AXIS)
		if absf(left_y) > absf(vertical):
			vertical = left_y
		if Input.is_joy_button_pressed(device_id, 11):
			vertical = -1.0
		elif Input.is_joy_button_pressed(device_id, 12):
			vertical = 1.0

	if vertical < -GAMEPAD_CLASSIC_VERTICAL_DEADZONE:
		return Vector2(horizontal, -1.0).normalized()
	if (
		vertical > GAMEPAD_CLASSIC_VERTICAL_DEADZONE
		and absf(horizontal) > definition.gamepad_aim_deadzone
	):
		return Vector2(horizontal, 1.0).normalized()
	return Vector2.ZERO


func _update_gamepad_aim(_delta: float, raw_stick: Vector2) -> void:
	aim_source = &"gamepad"
	mouse_aim_distance = 0.0
	var raw_length := minf(raw_stick.length(), 1.0)

	if raw_length > definition.gamepad_aim_deadzone:
		var remapped_strength := (
			(raw_length - definition.gamepad_aim_deadzone)
			/ maxf(1.0 - definition.gamepad_aim_deadzone, 0.001)
		)
		aim_input_strength = pow(
			clampf(remapped_strength, 0.0, 1.0), definition.gamepad_response_curve
		)
		var horizontal_amount := absf(raw_stick.x)
		var vertical_amount := absf(raw_stick.y)
		var sensitivity := SettingsManager.get_controller_aim_sensitivity()
		var sensitivity_alpha := clampf((sensitivity - 0.2) / 1.3, 0.0, 1.0)
		var diagonal_entry_ratio := lerpf(0.62, 0.28, sensitivity_alpha)
		var vertical_entry_ratio := 0.42

		if (
			horizontal_amount > 0.0
			and vertical_amount <= horizontal_amount * diagonal_entry_ratio
		):
			var horizontal_sign := signf(raw_stick.x)
			gamepad_rest_direction = Vector2(horizontal_sign, 0.0)
			aim_direction = gamepad_rest_direction
			gamepad_aim_mode = &"horizontal_snap"
		elif (
			vertical_amount > 0.0
			and horizontal_amount <= vertical_amount * vertical_entry_ratio
		):
			aim_direction = Vector2(0.0, signf(raw_stick.y))
			gamepad_aim_mode = &"vertical_snap"
		else:
			var horizontal_sign := signf(raw_stick.x)
			if horizontal_sign == 0.0:
				horizontal_sign = signf(gamepad_rest_direction.x)
			gamepad_rest_direction = Vector2(horizontal_sign, 0.0)
			aim_direction = Vector2(horizontal_sign, signf(raw_stick.y)).normalized()
			gamepad_aim_mode = &"diagonal_snap"
		last_gamepad_aim = aim_direction
	else:
		aim_input_strength = 0.0
		aim_direction = gamepad_rest_direction
		last_gamepad_aim = aim_direction
		gamepad_aim_mode = &"rest"


func align_rest_aim_to_direction(horizontal_direction: float) -> void:
	if InputDeviceManager.active_device != &"gamepad":
		return
	if aim_input_strength > 0.0 or is_zero_approx(horizontal_direction):
		return
	var horizontal_sign := signf(horizontal_direction)
	gamepad_rest_direction = Vector2(horizontal_sign, 0.0)
	aim_direction = gamepad_rest_direction
	last_gamepad_aim = aim_direction
	gamepad_aim_mode = &"movement_rest"


func _update_reload(delta: float) -> void:
	if not is_reloading:
		return
	reload_timer = maxf(reload_timer - delta, 0.0)
	if reload_timer > 0.0:
		return

	is_reloading = false
	var required_ammo := maxi(definition.magazine_size - magazine_ammo, 0)
	if definition.uses_infinite_reserve():
		magazine_ammo = definition.magazine_size
	else:
		var loaded_ammo := mini(required_ammo, reserve_ammo)
		magazine_ammo += loaded_ammo
		reserve_ammo -= loaded_ammo
	_store_active_slot_state()
	last_status = "READY" if magazine_ammo > 0 else "EMPTY"
	_emit_ammo_state()
	reload_state_changed.emit(false)


func _update_sustained_spread(delta: float) -> void:
	var can_sustain_fire := (
		definition.automatic_fire
		and Input.is_action_pressed(&"fire")
		and not is_reloading
		and switch_lock_timer <= 0.0
		and magazine_ammo > 0
	)
	trigger_held_for_movement = can_sustain_fire
	if can_sustain_fire and definition.sustained_spread_ramp_time > 0.0:
		sustained_fire_time = minf(
			sustained_fire_time + delta, definition.sustained_spread_ramp_time
		)
		return
	if sustained_fire_time <= 0.0:
		return
	if definition.spread_recovery_time <= 0.0:
		sustained_fire_time = 0.0
		return
	var recovery_rate := definition.sustained_spread_ramp_time / definition.spread_recovery_time
	sustained_fire_time = maxf(sustained_fire_time - delta * recovery_rate, 0.0)


func _read_weapon_input() -> void:
	if Input.is_action_just_pressed(&"switch_weapon"):
		switch_weapon()

	# Use an explicit rising edge instead of is_action_just_pressed().
	# Some DirectInput/generic pads lose the one-frame action edge while the
	# compatibility aim axes are polled, although the reload action remains held.
	var reload_input_pressed: bool = _is_reload_input_pressed()
	if reload_input_pressed and not reload_input_was_pressed:
		if suppress_reload_input_once:
			last_status = "CHECKPOINT"
		else:
			start_reload()
	reload_input_was_pressed = reload_input_pressed

	if definition.automatic_fire:
		if Input.is_action_pressed(&"fire"):
			try_fire()
	elif Input.is_action_just_pressed(&"fire"):
		try_fire()


func _is_reload_input_pressed() -> bool:
	if Input.is_action_pressed(&"reload"):
		return true
	for device_id in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device_id, GAMEPAD_RELOAD_BUTTON):
			return true
	return false


func switch_weapon() -> bool:
	if switch_cooldown_timer > 0.0:
		return false
	var target_slot := SECONDARY_SLOT if active_slot == PRIMARY_SLOT else PRIMARY_SLOT
	if not is_slot_unlocked(target_slot):
		last_status = "LOCKED"
		return false
	return _switch_to_slot(target_slot, false)


func _switch_to_slot(slot_index: int, force: bool) -> bool:
	if slot_index == active_slot and not force:
		return false
	if not is_slot_unlocked(slot_index):
		return false
	cancel_reload()
	_store_active_slot_state()
	_load_active_slot(slot_index, true)
	return true


func _load_active_slot(slot_index: int, apply_switch_lock: bool) -> void:
	active_slot = clampi(slot_index, 0, SLOT_COUNT - 1)
	definition = slot_definitions[active_slot]
	var state := slot_states[active_slot]
	magazine_ammo = clampi(
		int(state.get("magazine_ammo", definition.magazine_size)),
		0,
		definition.magazine_size
	)
	reserve_ammo = int(state.get("reserve_ammo", definition.get_initial_reserve()))
	if definition.uses_infinite_reserve():
		reserve_ammo = -1
	else:
		reserve_ammo = clampi(reserve_ammo, 0, definition.maximum_reserve_ammo)
	fire_cooldown = 0.0
	reload_timer = 0.0
	is_reloading = false
	sustained_fire_time = 0.0
	trigger_held_for_movement = false
	if apply_switch_lock:
		switch_lock_timer = WEAPON_SWITCH_LOCK
		switch_cooldown_timer = WEAPON_SWITCH_COOLDOWN
		last_status = "SWITCHING"
	else:
		switch_lock_timer = 0.0
		switch_cooldown_timer = 0.0
		last_status = "READY" if magazine_ammo > 0 else "EMPTY"
	_apply_weapon_visual()
	_emit_active_state()


func _store_active_slot_state() -> void:
	if active_slot < 0 or active_slot >= slot_states.size():
		return
	slot_states[active_slot]["magazine_ammo"] = magazine_ammo
	slot_states[active_slot]["reserve_ammo"] = reserve_ammo


func try_fire() -> bool:
	if not combat_enabled:
		last_status = "DISABLED"
		return false
	if switch_lock_timer > 0.0:
		last_status = "SWITCHING"
		return false
	if is_reloading:
		last_status = "RELOADING"
		return false
	if fire_cooldown > 0.0:
		return false
	if magazine_ammo <= 0:
		last_status = "EMPTY"
		start_reload()
		return false

	var shot_direction := aim_direction
	var spread_degrees := _get_current_spread_degrees()
	if spread_degrees > 0.0:
		shot_direction = shot_direction.rotated(
			deg_to_rad(randf_range(-spread_degrees, spread_degrees))
		)
	var projectile := projectile_scene.instantiate() as RelayProjectile
	var projectile_parent := get_tree().get_first_node_in_group("player_projectile_container")
	if projectile_parent == null:
		projectile_parent = player.get_parent() if player != null else get_tree().current_scene
	projectile_parent.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.setup(shot_direction, definition, player)

	magazine_ammo -= 1
	fire_cooldown = 1.0 / definition.fire_rate
	muzzle_flash_timer = 0.045 if definition.automatic_fire else 0.06
	last_status = "SHOT"
	_store_active_slot_state()
	_emit_ammo_state()
	shot_fired.emit()
	return true


func _get_current_spread_degrees() -> float:
	var base_spread := definition.ground_spread_degrees
	if player != null and not player.is_on_floor():
		base_spread = definition.air_spread_degrees
	if (
		definition.sustained_spread_max_degrees <= base_spread
		or definition.sustained_spread_ramp_time <= 0.0
	):
		return base_spread
	var spread_alpha := clampf(
		sustained_fire_time / definition.sustained_spread_ramp_time, 0.0, 1.0
	)
	return lerpf(base_spread, definition.sustained_spread_max_degrees, spread_alpha)


func start_reload() -> bool:
	if not combat_enabled:
		last_status = "DISABLED"
		return false
	if switch_lock_timer > 0.0 or is_reloading:
		return false
	if magazine_ammo >= definition.magazine_size:
		last_status = "FULL"
		return false
	if not definition.uses_infinite_reserve() and reserve_ammo <= 0:
		last_status = "NO_RESERVE"
		return false
	is_reloading = true
	reload_timer = definition.reload_time
	trigger_held_for_movement = false
	last_status = "RELOADING"
	reload_state_changed.emit(true)
	return true


func cancel_reload() -> void:
	if not is_reloading:
		return
	is_reloading = false
	reload_timer = 0.0
	last_status = "READY"
	reload_state_changed.emit(false)


func set_combat_enabled(enabled: bool) -> void:
	combat_enabled = enabled
	if combat_enabled:
		reload_input_was_pressed = _is_reload_input_pressed()
		last_status = "READY"
		return
	reload_input_was_pressed = false
	cancel_reload()
	fire_cooldown = 0.0
	muzzle_flash_timer = 0.0
	trigger_held_for_movement = false
	muzzle_flash.visible = false
	last_status = "DISABLED"


func suppress_next_reload_input() -> void:
	suppress_reload_input_once = true


func set_magazine_ammo(value: int) -> void:
	cancel_reload()
	magazine_ammo = clampi(value, 0, definition.magazine_size)
	fire_cooldown = 0.0
	last_status = "READY" if magazine_ammo > 0 else "EMPTY"
	_store_active_slot_state()
	_emit_ammo_state()


func set_reserve_ammo(value: int) -> void:
	if definition.uses_infinite_reserve():
		reserve_ammo = -1
	else:
		reserve_ammo = clampi(value, 0, definition.maximum_reserve_ammo)
	_store_active_slot_state()
	_emit_ammo_state()


func reset_weapon_state() -> void:
	var unlocked_states: Array[bool] = []
	for state in slot_states:
		unlocked_states.append(bool(state.get("unlocked", false)))
	_reset_slot_ammo_to_defaults()
	for slot_index in range(mini(unlocked_states.size(), slot_states.size())):
		slot_states[slot_index]["unlocked"] = unlocked_states[slot_index]
	for slot_index in range(slot_states.size()):
		if slot_definitions[slot_index].weapon_id in persistent_unlocked_ids:
			slot_states[slot_index]["unlocked"] = true
	aim_direction = Vector2.RIGHT
	last_gamepad_aim = Vector2.RIGHT
	gamepad_rest_direction = Vector2.RIGHT
	gamepad_aim_mode = &"rest"
	aim_input_strength = 0.0
	mouse_aim_distance = 0.0
	aim_source = &"mouse"
	combat_enabled = true
	suppress_reload_input_once = false
	reload_input_was_pressed = _is_reload_input_pressed()
	muzzle_flash.visible = false
	_load_active_slot(PRIMARY_SLOT, false)
	reload_state_changed.emit(false)


func _reset_slot_ammo_to_defaults() -> void:
	for slot_index in range(slot_states.size()):
		var slot_definition := slot_definitions[slot_index]
		slot_states[slot_index]["magazine_ammo"] = slot_definition.magazine_size
		slot_states[slot_index]["reserve_ammo"] = slot_definition.get_initial_reserve()


func get_movement_speed_multiplier() -> float:
	if not trigger_held_for_movement or not combat_enabled:
		return 1.0
	return definition.movement_multiplier_while_firing


func _apply_weapon_visual() -> void:
	if weapon_line == null or weapon_core == null or muzzle == null or muzzle_flash == null:
		return
	weapon_line.points = PackedVector2Array(
		[Vector2(5.0, 0.0), Vector2(definition.weapon_length, 0.0)]
	)
	weapon_line.width = definition.weapon_width
	weapon_line.default_color = definition.weapon_color
	var body_end := definition.weapon_length + 3.0
	weapon_core.polygon = PackedVector2Array(
		[
			Vector2(7.0, -3.0),
			Vector2(definition.weapon_length, -3.0),
			Vector2(body_end, 0.0),
			Vector2(definition.weapon_length, 3.0),
			Vector2(7.0, 3.0),
		]
	)
	weapon_core.color = definition.weapon_color.darkened(0.08)
	muzzle.position = Vector2(definition.weapon_length + 5.0, 0.0)
	muzzle_flash.color = definition.muzzle_flash_color


func _emit_ammo_state() -> void:
	ammo_changed.emit(magazine_ammo, definition.magazine_size)
	reserve_ammo_changed.emit(reserve_ammo, definition.maximum_reserve_ammo)


func _emit_active_state() -> void:
	_emit_ammo_state()
	weapon_changed.emit(active_slot, definition.weapon_id)


func get_debug_snapshot() -> Dictionary:
	var reload_progress := 0.0
	if is_reloading and definition.reload_time > 0.0:
		reload_progress = 1.0 - (reload_timer / definition.reload_time)
	return {
		"weapon": definition.display_name,
		"weapon_id": String(definition.weapon_id),
		"active_slot": active_slot,
		"ammo": magazine_ammo,
		"magazine": definition.magazine_size,
		"reserve": reserve_ammo,
		"reserve_maximum": definition.maximum_reserve_ammo,
		"reloading": is_reloading,
		"reload_progress": clampf(reload_progress, 0.0, 1.0),
		"cooldown": fire_cooldown,
		"switch_lock": switch_lock_timer,
		"aim_x": aim_direction.x,
		"aim_y": aim_direction.y,
		"aim_source": String(aim_source),
		"aim_strength": aim_input_strength,
		"aim_sensitivity": SettingsManager.get_controller_aim_sensitivity(),
		"aim_mode": String(gamepad_aim_mode),
		"mouse_distance": mouse_aim_distance,
		"spread": _get_current_spread_degrees(),
		"status": last_status,
		"combat_enabled": combat_enabled,
	}
