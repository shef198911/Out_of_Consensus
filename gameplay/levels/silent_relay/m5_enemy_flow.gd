extends Node
# gdlint: disable=max-returns

const LATCH_SCENE := preload("res://gameplay/enemies/latch_01/latch_01.tscn")
const KITE_SCENE := preload("res://gameplay/enemies/kite/kite.tscn")
const PIN_SCENE := preload("res://gameplay/enemies/pin_3/pin_3.tscn")

const ENCOUNTER_HYSTERESIS := 180.0
const ENCOUNTER_RELEASE_DISTANCE := 1150.0
const ACTIVE_LIMIT := 4
const FEEDBACK_DURATION := 2.20
const DEATH_RESPAWN_DELAY := 0.85
const COLLISION_LAYER_META := &"m504_saved_collision_layer"
const COLLISION_MASK_META := &"m504_saved_collision_mask"

var level: Node
var player: Node2D
var blockout: Node2D
var projectile_container: Node2D
var player_projectile_container: Node2D
var configured := false
var initialized := false

var encounters: Array = []
var all_enemies: Array[Node] = []
var active_encounter_index := -1
var feedback_text := ""
var feedback_timer := 0.0
var death_active := false
var death_timer := 0.0
var death_overlay: CanvasItem
var respawn_prompt: Label


func configure(p_level: Node, p_player: Node2D, p_blockout: Node2D) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	projectile_container = level.get_node_or_null("EnemyProjectiles") as Node2D
	player_projectile_container = level.get_node_or_null("Projectiles") as Node2D
	configured = true
	if is_node_ready():
		_initialize()


func _ready() -> void:
	process_physics_priority = -800
	if configured:
		_initialize()
	else:
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not initialized:
		return
	if player == null or not is_instance_valid(player):
		return

	# A defeated or hidden enemy must never leave a solid body behind.
	# This sweep is deliberately global: it covers every encounter and every
	# enemy type, including cases where a deferred CollisionShape2D update did
	# not finish before the enemy visual was hidden.
	_enforce_enemy_collision_safety()

	if _update_death_runtime(delta):
		_publish_hud_state()
		return

	feedback_timer = maxf(feedback_timer - delta, 0.0)
	if feedback_timer <= 0.0 and not feedback_text.is_empty():
		feedback_text = ""

	var desired_index := _find_nearest_encounter()
	if desired_index >= 0 and desired_index != active_encounter_index:
		# Route sections are non-overlapping. Switch as soon as Rin enters the
		# approach section so enemies are already visible before the next platform.
		_set_active_encounter(desired_index)

	_publish_hud_state()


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

	if projectile_container == null:
		projectile_container = Node2D.new()
		projectile_container.name = "EnemyProjectiles"
		level.add_child(projectile_container)
	if player_projectile_container == null:
		player_projectile_container = level.get_node_or_null("Projectiles") as Node2D

	death_overlay = level.get_node_or_null("UI/DeathOverlay") as CanvasItem
	respawn_prompt = level.get_node_or_null(
		"UI/DeathOverlay/DeathCenter/DeathPanel/RespawnPrompt"
	) as Label
	var death_callback := Callable(self, "_on_player_died")
	if player.has_signal(&"player_died") and not player.is_connected(
		&"player_died", death_callback
	):
		player.connect(&"player_died", death_callback)

	initialized = true
	_build_encounters()
	_spawn_all_enemies()
	_set_active_encounter(_find_nearest_encounter())
	_publish_hud_state()
	set_physics_process(true)


func _build_encounters() -> void:
	encounters = [
		{
			"id": &"LANDING",
			"label": "LANDING PAD",
			"center": Vector2(-4050.0, 610.0),
			"members": [],
		},
		{
			"id": &"CENTRAL",
			"label": "CENTRAL LOCK",
			"center": Vector2(-350.0, 610.0),
			"members": [],
		},
		{
			"id": &"ANTENNA",
			"label": "A • ANTENNA",
			"center": Vector2(-2700.0, 190.0),
			"members": [],
		},
		{
			"id": &"DRAIN",
			"label": "B • DRAIN",
			"center": Vector2(-2700.0, 1035.0),
			"members": [],
		},
		{
			"id": &"POWER",
			"label": "C • POWER",
			"center": Vector2(2700.0, 190.0),
			"members": [],
		},
		{
			"id": &"SIGNAL",
			"label": "D • SIGNAL",
			"center": Vector2(2700.0, 1035.0),
			"members": [],
		},
		{
			"id": &"SHORTCUT",
			"label": "RETURN SHORTCUT",
			"center": Vector2(2450.0, 610.0),
			"members": [],
		},
		{
			"id": &"RELAY",
			"label": "RELAY CHAMBER",
			"center": Vector2(-300.0, 1515.0),
			"members": [],
		},
	]


func _spawn_all_enemies() -> void:
	# 13 LATCH, 6 KITE and 6 PIN-3. Each route encounter contains at most four.
	_spawn_latch(0, "LandingLatch01", Vector2(-4300.0, 621.0), 120.0, 1.0)
	_spawn_latch(0, "LandingLatch02", Vector2(-3820.0, 621.0), 105.0, -1.0)

	_spawn_latch(1, "CentralLatch", Vector2(-650.0, 621.0), 105.0, 1.0)
	_spawn_kite(1, "CentralKite", Vector2(-400.0, 500.0), 210.0, 70.0, -1.0, true)
	_spawn_pin(1, "CentralPin", Vector2(-140.0, 623.0), 105.0, -1.0)

	_spawn_latch(2, "AntennaLatch01", Vector2(-2450.0, 199.0), 95.0, 1.0)
	_spawn_latch(2, "AntennaLatch02", Vector2(-3050.0, 159.0), 90.0, -1.0)
	_spawn_kite(2, "AntennaKite", Vector2(-2800.0, 95.0), 235.0, 65.0, 1.0, true)
	_spawn_pin(2, "AntennaPin", Vector2(-2650.0, 201.0), 95.0, -1.0)

	_spawn_latch(3, "DrainLatch01", Vector2(-2430.0, 1036.0), 95.0, 1.0)
	_spawn_latch(3, "DrainLatch02", Vector2(-3050.0, 1070.0), 90.0, -1.0)
	_spawn_kite(3, "DrainKite", Vector2(-2800.0, 915.0), 235.0, 70.0, 1.0, true)
	_spawn_pin(3, "DrainPin", Vector2(-2650.0, 1038.0), 95.0, -1.0)

	_spawn_latch(4, "PowerLatch01", Vector2(2430.0, 199.0), 95.0, -1.0)
	_spawn_latch(4, "PowerLatch02", Vector2(3050.0, 144.0), 90.0, 1.0)
	_spawn_kite(4, "PowerKite", Vector2(2800.0, 95.0), 235.0, 65.0, -1.0, true)
	_spawn_pin(4, "PowerPin", Vector2(2650.0, 201.0), 95.0, 1.0)

	_spawn_latch(5, "SignalLatch01", Vector2(2430.0, 1036.0), 95.0, -1.0)
	_spawn_latch(5, "SignalLatch02", Vector2(3050.0, 1081.0), 90.0, 1.0)
	_spawn_kite(5, "SignalKite", Vector2(2800.0, 915.0), 235.0, 70.0, -1.0, true)
	_spawn_pin(5, "SignalPin", Vector2(2650.0, 1038.0), 95.0, 1.0)

	_spawn_latch(6, "ShortcutLatch", Vector2(2180.0, 621.0), 110.0, 1.0)
	_spawn_kite(6, "ShortcutKite", Vector2(2440.0, 500.0), 220.0, 70.0, -1.0, true)
	_spawn_pin(6, "ShortcutPin", Vector2(2690.0, 623.0), 105.0, -1.0)

	_spawn_latch(7, "RelayLatch", Vector2(-430.0, 1521.0), 125.0, 1.0)


func _spawn_latch(
	encounter_index: int,
	node_name: String,
	local_position: Vector2,
	patrol_width: float,
	facing: float
) -> void:
	var enemy := LATCH_SCENE.instantiate() as Node2D
	if enemy == null:
		push_error("M5.0.4 could not instantiate LATCH")
		return
	enemy.name = node_name
	enemy.position = local_position
	enemy.set("patrol_half_width", patrol_width)
	enemy.set("starts_facing_direction", facing)
	_register_enemy(encounter_index, enemy)


func _spawn_kite(
	encounter_index: int,
	node_name: String,
	local_position: Vector2,
	horizontal_width: float,
	vertical_height: float,
	facing: float,
	alarm_enabled: bool
) -> void:
	var enemy := KITE_SCENE.instantiate() as Node2D
	if enemy == null:
		push_error("M5.0.4 could not instantiate KITE")
		return
	enemy.name = node_name
	enemy.position = local_position
	enemy.set("horizontal_roam_half_width", horizontal_width)
	enemy.set("vertical_roam_half_height", vertical_height)
	enemy.set("starts_facing_direction", facing)
	enemy.set("alarm_enabled", alarm_enabled)
	_register_enemy(encounter_index, enemy)


func _spawn_pin(
	encounter_index: int,
	node_name: String,
	local_position: Vector2,
	patrol_width: float,
	facing: float
) -> void:
	var enemy := PIN_SCENE.instantiate() as Node2D
	if enemy == null:
		push_error("M5.0.4 could not instantiate PIN-3")
		return
	enemy.name = node_name
	enemy.position = local_position
	enemy.set("patrol_half_width", patrol_width)
	enemy.set("starts_facing_direction", facing)
	_register_enemy(encounter_index, enemy)


func _register_enemy(encounter_index: int, enemy: Node2D) -> void:
	if encounter_index < 0 or encounter_index >= encounters.size():
		enemy.queue_free()
		return

	blockout.add_child(enemy)
	all_enemies.append(enemy)
	(encounters[encounter_index]["members"] as Array).append(enemy)

	if enemy.has_method(&"configure"):
		enemy.call(&"configure", player, projectile_container)
	_cache_enemy_collision_profile(enemy)
	_set_enemy_runtime_active(enemy, false)

	if enemy.has_signal(&"defeated"):
		enemy.connect(&"defeated", _on_enemy_defeated)
	if enemy.has_signal(&"alarm_requested"):
		enemy.connect(&"alarm_requested", _on_kite_alarm_requested)
	if enemy.has_signal(&"group_alert_received"):
		enemy.connect(
			&"group_alert_received", Callable(self, "_on_group_alert_received").bind(enemy)
		)


func _find_nearest_encounter() -> int:
	if player == null or encounters.is_empty() or blockout == null:
		return -1

	# The old nearest-center selection activated branch enemies too late.
	# Use the actual route layout instead: entering a ladder or the first
	# approach platform activates the whole contact before enemies enter view.
	var local_position := blockout.to_local(player.global_position)
	var route_index := _find_route_encounter(local_position)
	if route_index >= 0:
		return route_index

	# Defensive fallback for positions outside the authored greybox.
	var best_index := -1
	var best_distance := INF
	for index in encounters.size():
		var center := blockout.to_global(encounters[index]["center"] as Vector2)
		var distance := player.global_position.distance_to(center)
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index


func _find_route_encounter(local_position: Vector2) -> int:
	# Relay Chamber starts before Rin reaches the chamber floor, so its LATCH is
	# already present while descending the central ladder.
	if local_position.y >= 1120.0 and absf(local_position.x) < 950.0:
		return 7

	# Left side: Antenna above, Landing Pad in the middle, Drain below.
	# The horizontal threshold includes the approach ladders and first platforms.
	if local_position.x <= -950.0:
		if local_position.y <= 380.0:
			return 2
		if local_position.y >= 850.0:
			return 3
		return 0

	# Right side: Power above, Shortcut in the middle, Signal below.
	if local_position.x >= 950.0:
		if local_position.y <= 380.0:
			return 4
		if local_position.y >= 850.0:
			return 5
		return 6

	# Everything inside the two towers belongs to Central Lock.
	return 1


func _should_switch_to(desired_index: int) -> bool:
	if active_encounter_index < 0 or active_encounter_index >= encounters.size():
		return true
	var current_center := blockout.to_global(
		encounters[active_encounter_index]["center"] as Vector2
	)
	var desired_center := blockout.to_global(encounters[desired_index]["center"] as Vector2)
	var current_distance := player.global_position.distance_to(current_center)
	var desired_distance := player.global_position.distance_to(desired_center)
	return (
		current_distance >= ENCOUNTER_RELEASE_DISTANCE
		or desired_distance + ENCOUNTER_HYSTERESIS < current_distance
	)


func _set_active_encounter(index: int) -> void:
	if index < 0 or index >= encounters.size():
		return
	active_encounter_index = index
	_clear_enemy_projectiles()

	for encounter_index in encounters.size():
		var is_current := encounter_index == active_encounter_index
		var members := encounters[encounter_index]["members"] as Array
		for enemy_variant in members:
			var enemy := enemy_variant as Node2D
			if enemy == null or not is_instance_valid(enemy):
				continue
			var defeated := bool(enemy.get("is_defeated"))
			if is_current and not defeated:
				_set_enemy_runtime_active(enemy, true)
			else:
				_set_enemy_runtime_active(enemy, false)

	feedback_text = "OPEN CONTACT • %s" % String(encounters[index]["label"])
	feedback_timer = 1.25
	_publish_hud_state()


func _cache_enemy_collision_profile(enemy: Node2D) -> void:
	for collision_object in _get_enemy_collision_objects(enemy):
		if not collision_object.has_meta(COLLISION_LAYER_META):
			collision_object.set_meta(
				COLLISION_LAYER_META, collision_object.collision_layer
			)
		if not collision_object.has_meta(COLLISION_MASK_META):
			collision_object.set_meta(
				COLLISION_MASK_META, collision_object.collision_mask
			)


func _get_enemy_collision_objects(enemy: Node2D) -> Array[CollisionObject2D]:
	var result: Array[CollisionObject2D] = []
	if enemy is CollisionObject2D:
		result.append(enemy as CollisionObject2D)
	for candidate in enemy.find_children("*", "CollisionObject2D", true, false):
		if candidate is CollisionObject2D:
			result.append(candidate as CollisionObject2D)
	return result


func _set_enemy_runtime_active(enemy: Node2D, enabled: bool) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return

	if enabled:
		enemy.process_mode = Node.PROCESS_MODE_INHERIT
		for collision_object in _get_enemy_collision_objects(enemy):
			collision_object.collision_layer = int(
				collision_object.get_meta(COLLISION_LAYER_META, 0)
			)
			collision_object.collision_mask = int(
				collision_object.get_meta(COLLISION_MASK_META, 0)
			)
		if not enemy.is_in_group(&"enemy_group_alert_receiver"):
			enemy.add_to_group(&"enemy_group_alert_receiver")
		enemy.visible = true
		if enemy.has_method(&"set_combat_active"):
			enemy.call(&"set_combat_active", true)
		return

	if enemy.has_method(&"set_combat_active"):
		enemy.call(&"set_combat_active", false)
	if enemy.is_in_group(&"enemy_group_alert_receiver"):
		enemy.remove_from_group(&"enemy_group_alert_receiver")
	for collision_object in _get_enemy_collision_objects(enemy):
		collision_object.collision_layer = 0
		collision_object.collision_mask = 0
	enemy.visible = false
	enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _on_player_died(_packet = null) -> void:
	_begin_death_runtime()


func _begin_death_runtime() -> void:
	if death_active:
		return
	death_active = true
	death_timer = DEATH_RESPAWN_DELAY
	_clear_enemy_projectiles()
	_clear_player_projectiles()
	for enemy in all_enemies:
		if enemy is Node2D:
			_set_enemy_runtime_active(enemy as Node2D, false)
	if level != null:
		level.set_process_unhandled_input(false)
		level.set_meta(&"m5_death_active", true)
	if death_overlay != null:
		death_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
		death_overlay.visible = true
	if respawn_prompt != null:
		respawn_prompt.visible = false
		respawn_prompt.text = _get_death_prompt_text()


func _update_death_runtime(delta: float) -> bool:
	if not death_active:
		if player != null and bool(player.get("is_dead")):
			_begin_death_runtime()
		else:
			return false

	death_timer = maxf(death_timer - delta, 0.0)
	if respawn_prompt != null:
		respawn_prompt.text = _get_death_prompt_text()
		respawn_prompt.visible = death_timer <= 0.0
	if death_timer > 0.0:
		return true

	if (
		Input.is_action_just_pressed(&"jump")
		or Input.is_action_just_pressed(&"ui_accept")
		or Input.is_action_just_pressed(&"fire")
	):
		_respawn_from_death()
		return true

	if (
		Input.is_action_just_pressed(&"ui_cancel")
		or Input.is_action_just_pressed(&"pause")
	):
		_return_to_menu_from_death()
		return true

	return true


func _get_death_prompt_text() -> String:
	if LocalizationManager.get_language() == &"ru":
		return "SPACE / A / ОГОНЬ: ВОЗРОДИТЬСЯ   •   ESC / B: ГЛАВНОЕ МЕНЮ"
	return "SPACE / A / FIRE: RESPAWN   •   ESC / B: MAIN MENU"


func _get_checkpoint_respawn_position() -> Vector2:
	if level != null and level.has_meta(&"m5_checkpoint_global_position"):
		var checkpoint_variant = level.get_meta(
			&"m5_checkpoint_global_position"
		)
		if checkpoint_variant is Vector2:
			return checkpoint_variant as Vector2

	if blockout != null and blockout.has_method(&"get_spawn_position"):
		var spawn_variant = blockout.call(&"get_spawn_position")
		if spawn_variant is Vector2:
			return spawn_variant as Vector2

	return player.global_position


func _respawn_from_death() -> void:
	if player == null or not is_instance_valid(player):
		return

	_clear_enemy_projectiles()
	_clear_player_projectiles()
	for enemy in all_enemies:
		if not (enemy is Node2D) or not is_instance_valid(enemy):
			continue
		var enemy_2d := enemy as Node2D
		enemy_2d.process_mode = Node.PROCESS_MODE_INHERIT
		for collision_object in _get_enemy_collision_objects(enemy_2d):
			collision_object.collision_layer = int(
				collision_object.get_meta(COLLISION_LAYER_META, 0)
			)
			collision_object.collision_mask = int(
				collision_object.get_meta(COLLISION_MASK_META, 0)
			)
		if enemy_2d.has_method(&"reset_enemy"):
			enemy_2d.call(&"reset_enemy")
		_set_enemy_runtime_active(enemy_2d, false)

	var spawn_position := _get_checkpoint_respawn_position()

	if player.has_method(&"respawn_at"):
		player.call(&"respawn_at", spawn_position)
	elif player.has_method(&"reset_to"):
		player.call(&"reset_to", spawn_position)
	else:
		player.global_position = spawn_position
		player.set("is_dead", false)

	death_active = false
	death_timer = 0.0
	active_encounter_index = -1
	if death_overlay != null:
		death_overlay.visible = false
	if respawn_prompt != null:
		respawn_prompt.visible = false
	if level != null:
		level.set("awaiting_respawn", false)
		level.set("death_prompt_timer", 0.0)
		level.set_process_unhandled_input(true)
		level.set_meta(&"m5_death_active", false)

	_set_active_encounter(_find_nearest_encounter())
	feedback_text = "ROUTE RESTORED"
	feedback_timer = FEEDBACK_DURATION
	_publish_hud_state()


func _return_to_menu_from_death() -> void:
	death_active = false
	get_tree().paused = false
	if level != null:
		level.set("awaiting_respawn", false)
		level.set_process_unhandled_input(true)
		level.set_meta(&"m5_death_active", false)
	SceneRouter.call_deferred("show_main_menu")


func _on_enemy_defeated(enemy: Node) -> void:
	# Enemy scripts hide their visuals after the death sequence, but the M5
	# encounter controller owns the final collision state. Deactivate the whole
	# enemy tree here so an invisible corpse can never remain as a wall.
	if enemy is Node2D and is_instance_valid(enemy):
		_set_enemy_runtime_active(enemy as Node2D, false)

	feedback_text = "HOSTILE DISABLED"
	feedback_timer = FEEDBACK_DURATION
	_publish_hud_state()


func _enforce_enemy_collision_safety() -> void:
	for encounter_index in encounters.size():
		var encounter_is_active := encounter_index == active_encounter_index
		var members := encounters[encounter_index]["members"] as Array
		for enemy_variant in members:
			var enemy := enemy_variant as Node2D
			if enemy == null or not is_instance_valid(enemy):
				continue

			var defeated := bool(enemy.get("is_defeated"))
			var should_have_collision := (
				encounter_is_active
				and not defeated
				and enemy.visible
				and enemy.process_mode != Node.PROCESS_MODE_DISABLED
			)
			if should_have_collision:
				continue

			for collision_object in _get_enemy_collision_objects(enemy):
				collision_object.collision_layer = 0
				collision_object.collision_mask = 0


func _on_kite_alarm_requested(source_enemy: Node) -> void:
	if source_enemy == null or active_encounter_index < 0:
		return
	if not _is_enemy_in_active_encounter(source_enemy):
		return

	var source_2d := source_enemy as Node2D
	if source_2d == null:
		return
	var threat_direction := Vector2.ZERO
	var remembered = source_enemy.get("last_seen_position")
	if remembered is Vector2:
		threat_direction = (remembered as Vector2) - source_2d.global_position
	if threat_direction.is_zero_approx():
		threat_direction = player.global_position - source_2d.global_position

	var receivers := 0
	for enemy_variant in encounters[active_encounter_index]["members"] as Array:
		var receiver := enemy_variant as Node2D
		if receiver == null or receiver == source_2d or not is_instance_valid(receiver):
			continue
		if not receiver.visible or bool(receiver.get("is_defeated")):
			continue
		if source_2d.global_position.distance_to(receiver.global_position) > 380.0:
			continue
		if receiver.has_method(&"receive_group_alert"):
			receiver.call(&"receive_group_alert", source_2d, threat_direction)
			receivers += 1

	feedback_text = "GROUP ALERT • KITE → %d" % receivers
	feedback_timer = FEEDBACK_DURATION
	_publish_hud_state()


func _on_group_alert_received(source_enemy: Node2D, receiver: Node2D) -> void:
	if source_enemy == null or receiver == null:
		return
	feedback_text = (
		"GROUP ALERT • %s → %s"
		% [
			String(source_enemy.name),
			String(receiver.name),
		]
	)
	feedback_timer = FEEDBACK_DURATION
	_publish_hud_state()


func _is_enemy_in_active_encounter(enemy: Node) -> bool:
	if active_encounter_index < 0 or active_encounter_index >= encounters.size():
		return false
	return enemy in (encounters[active_encounter_index]["members"] as Array)


func _clear_enemy_projectiles() -> void:
	if projectile_container == null or not is_instance_valid(projectile_container):
		return
	for child in projectile_container.get_children():
		child.queue_free()


func _clear_player_projectiles() -> void:
	if (
		player_projectile_container == null
		or not is_instance_valid(player_projectile_container)
	):
		return
	for child in player_projectile_container.get_children():
		child.queue_free()


func _get_active_enemy_count() -> int:
	if active_encounter_index < 0 or active_encounter_index >= encounters.size():
		return 0
	var count := 0
	for enemy_variant in encounters[active_encounter_index]["members"] as Array:
		var enemy := enemy_variant as Node2D
		if (
			enemy != null
			and is_instance_valid(enemy)
			and enemy.visible
			and not bool(enemy.get("is_defeated"))
			and bool(enemy.get("combat_active"))
		):
			count += 1
	return mini(count, ACTIVE_LIMIT)


func _publish_hud_state() -> void:
	if level == null:
		return
	var encounter_label := "NONE"
	if active_encounter_index >= 0 and active_encounter_index < encounters.size():
		encounter_label = String(encounters[active_encounter_index]["label"])
	level.set_meta(&"m5_enemy_active_count", _get_active_enemy_count())
	level.set_meta(&"m5_enemy_encounter", encounter_label)
	level.set_meta(&"m5_enemy_feedback", feedback_text)
	level.set_meta(&"m5_enemy_totals", "LATCH 13 • PIN-3 6 • KITE 6")
	level.set_meta(&"m5_death_active", death_active)
