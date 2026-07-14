class_name Pin3
extends CharacterBody2D

signal defeated(enemy: Pin3)
signal alert_started(enemy: Pin3)
signal group_alert_received(source_enemy: Node2D)

enum State {
	DORMANT,
	PATROL,
	SUSPICIOUS,
	ALERT,
	COMBAT,
	WINDUP,
	BURST,
	RELOCATE,
	SEARCH,
	RETURN,
	STAGGER,
	DEAD,
}

const PROJECTILE_SCENE := preload("res://gameplay/enemies/pin_3/pin_projectile.tscn")
const GRAVITY := 1800.0
const ALERT_DELAY := 0.22
const AWARENESS_GRACE_DURATION := 0.55
const LOST_TARGET_DURATION := 1.50
const SUSPICIOUS_DURATION := 2.20
const SEARCH_DURATION := 3.20
const SEARCH_TURN_INTERVAL := 0.70
const STAGGER_DURATION := 0.45
const IMPACT_DECAY_DELAY := 1.10
const IMPACT_DECAY_RATE := 18.0
const GROUP_ALERT_RADIUS := 380.0
const GROUP_ALERT_ESTIMATE_DISTANCE := 180.0
const GROUP_ALERT_COOLDOWN := 1.25
const LEDGE_PROBE_FORWARD := 30.0
const LEDGE_PROBE_START_Y := 14.0
const LEDGE_PROBE_DEPTH := 86.0
const DEATH_BLINK_DURATION := 0.55
const DEATH_BLINK_INTERVAL := 0.08

const BODY_NORMAL_COLOR := Color(0.24, 0.28, 0.40, 1.0)
const BODY_HIT_COLOR := Color(1.0, 0.90, 0.68, 1.0)
const BODY_DISABLED_COLOR := Color(0.11, 0.12, 0.17, 1.0)
const CORE_IDLE_COLOR := Color(0.37, 0.92, 0.87, 1.0)
const CORE_SUSPICIOUS_COLOR := Color(1.0, 0.84, 0.28, 1.0)
const CORE_ALERT_COLOR := Color(1.0, 0.51, 0.18, 1.0)
const CORE_ATTACK_COLOR := Color(1.0, 0.24, 0.52, 1.0)

@export var maximum_health: float = 45.0
@export var impact_threshold: float = 25.0
@export var movement_speed: float = 94.0
@export var patrol_half_width: float = 130.0
@export var vision_range: float = 560.0
@export var vision_half_angle_degrees: float = 62.0
@export var proximity_range: float = 135.0
@export var hearing_range: float = 590.0
@export var preferred_distance: float = 330.0
@export var retreat_distance: float = 165.0
@export var burst_windup: float = 0.58
@export var burst_interval: float = 0.17
@export var attack_cooldown_duration: float = 1.55
@export var starts_facing_direction: float = -1.0

var state: State = State.DORMANT
var target: PlayerController
var projectile_container: Node2D
var home_position: Vector2
var facing_direction: float = -1.0
var patrol_direction: float = -1.0
var search_direction: float = -1.0
var combat_active: bool = false
var is_defeated: bool = false
var alerted: bool = false
var investigating_noise: bool = false
var last_known_position: Vector2 = Vector2.ZERO
var search_anchor_position: Vector2 = Vector2.ZERO
var relocate_target_x: float = 0.0
var awareness_grace_timer: float = 0.0
var alert_timer: float = 0.0
var lost_target_timer: float = 0.0
var suspicious_timer: float = 0.0
var search_timer: float = 0.0
var search_turn_timer: float = 0.0
var windup_timer: float = 0.0
var burst_timer: float = 0.0
var burst_shots_remaining: int = 0
var burst_shot_index: int = 0
var attack_cooldown: float = 0.0
var stagger_timer: float = 0.0
var impact_amount: float = 0.0
var impact_decay_delay: float = 0.0
var damage_flash_timer: float = 0.0
var group_alert_cooldown: float = 0.0
var death_sequence_active: bool = false
var death_sequence_timer: float = 0.0
var death_blink_timer: float = 0.0

@onready var visual_root: Node2D = %VisualRoot
@onready var body_visual: Polygon2D = %BodyVisual
@onready var core_visual: Polygon2D = %CoreVisual
@onready var aim_line: Line2D = %AimLine
@onready var body_collision: CollisionShape2D = %BodyCollision
@onready var hurtbox: HurtboxComponent = %Hurtbox
@onready var health_component: HealthComponent = %HealthComponent
@onready var muzzle: Marker2D = %Muzzle
@onready var health_label: Label = %HealthLabel


func _ready() -> void:
	add_to_group(&"combat_noise_listener")
	add_to_group(&"enemy_group_alert_receiver")
	home_position = global_position
	last_known_position = home_position
	search_anchor_position = home_position
	relocate_target_x = home_position.x
	facing_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	patrol_direction = facing_direction
	search_direction = facing_direction
	health_component.maximum_health = maximum_health
	health_component.restore_full()
	health_component.damage_received.connect(_on_damage_received)
	health_component.health_changed.connect(_on_health_changed)
	health_component.died.connect(_on_died)
	set_combat_active(false)
	_refresh_visuals()
	_refresh_health_label()


func configure(p_target: PlayerController, p_projectile_container: Node2D) -> void:
	target = p_target
	projectile_container = p_projectile_container


func set_combat_active(value: bool) -> void:
	combat_active = value and not is_defeated
	body_collision.set_deferred("disabled", not combat_active)
	hurtbox.set_hurtbox_enabled(combat_active)

	if combat_active:
		visible = true
		visual_root.visible = true
		health_label.visible = true
		alerted = false
		investigating_noise = false
		state = State.PATROL
		awareness_grace_timer = AWARENESS_GRACE_DURATION
		patrol_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
		facing_direction = patrol_direction
		search_direction = patrol_direction
	else:
		velocity = Vector2.ZERO
		aim_line.visible = false
		if not is_defeated:
			state = State.DORMANT

	_refresh_visuals()


func reset_enemy() -> void:
	is_defeated = false
	alerted = false
	investigating_noise = false
	state = State.DORMANT
	global_position = home_position
	velocity = Vector2.ZERO
	facing_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	patrol_direction = facing_direction
	search_direction = facing_direction
	last_known_position = home_position
	search_anchor_position = home_position
	relocate_target_x = home_position.x
	awareness_grace_timer = 0.0
	alert_timer = 0.0
	lost_target_timer = 0.0
	suspicious_timer = 0.0
	search_timer = 0.0
	search_turn_timer = 0.0
	windup_timer = 0.0
	burst_timer = 0.0
	burst_shots_remaining = 0
	burst_shot_index = 0
	attack_cooldown = 0.0
	stagger_timer = 0.0
	impact_amount = 0.0
	impact_decay_delay = 0.0
	damage_flash_timer = 0.0
	group_alert_cooldown = 0.0
	death_sequence_active = false
	death_sequence_timer = 0.0
	death_blink_timer = 0.0
	visible = true
	visual_root.visible = true
	health_label.visible = true
	aim_line.visible = false
	health_component.restore_full()
	body_visual.color = BODY_NORMAL_COLOR
	set_combat_active(false)
	_refresh_health_label()


func suppress_as_completed() -> void:
	is_defeated = true
	combat_active = false
	alerted = false
	investigating_noise = false
	state = State.DEAD
	velocity = Vector2.ZERO
	death_sequence_active = false
	visual_root.visible = false
	health_label.visible = false
	aim_line.visible = false
	visible = false
	body_collision.set_deferred("disabled", true)
	hurtbox.set_hurtbox_enabled(false)


func receive_damage(packet: DamagePacket) -> bool:
	if not combat_active or is_defeated:
		return false
	return health_component.apply_damage(packet)


func _physics_process(delta: float) -> void:
	if not combat_active or is_defeated:
		return

	_update_timers(delta)
	_apply_gravity(delta)

	if not _has_valid_target():
		velocity.x = 0.0
		move_and_slide()
		_refresh_visuals()
		return

	var can_see_target := _can_see_target()
	var can_detect_by_proximity := _can_detect_target_by_proximity()
	var has_target_contact := can_see_target or can_detect_by_proximity

	if has_target_contact:
		last_known_position = target.global_position
		lost_target_timer = LOST_TARGET_DURATION
		if awareness_grace_timer <= 0.0 and not alerted:
			_begin_alert()

	match state:
		State.PATROL:
			_update_patrol()
		State.SUSPICIOUS:
			_update_suspicious(delta, has_target_contact)
		State.ALERT:
			_update_alert(delta, has_target_contact)
		State.COMBAT:
			_update_combat(delta, has_target_contact)
		State.WINDUP:
			_update_windup(has_target_contact)
		State.BURST:
			_update_burst(has_target_contact)
		State.RELOCATE:
			_update_relocate(has_target_contact)
		State.SEARCH:
			_update_search(delta, has_target_contact)
		State.RETURN:
			_update_return()
		State.STAGGER:
			_update_stagger()
		State.DORMANT, State.DEAD:
			velocity.x = 0.0

	move_and_slide()
	_refresh_visuals()


func _process(delta: float) -> void:
	if is_defeated:
		if death_sequence_active:
			_update_death_sequence(delta)
		return

	if damage_flash_timer > 0.0:
		damage_flash_timer = maxf(damage_flash_timer - delta, 0.0)
		body_visual.color = BODY_HIT_COLOR if damage_flash_timer > 0.0 else BODY_NORMAL_COLOR

	if state == State.WINDUP and _has_valid_target():
		_update_aim_line()
	else:
		aim_line.visible = false


func _update_timers(delta: float) -> void:
	awareness_grace_timer = maxf(awareness_grace_timer - delta, 0.0)
	alert_timer = maxf(alert_timer - delta, 0.0)
	lost_target_timer = maxf(lost_target_timer - delta, 0.0)
	suspicious_timer = maxf(suspicious_timer - delta, 0.0)
	search_timer = maxf(search_timer - delta, 0.0)
	search_turn_timer = maxf(search_turn_timer - delta, 0.0)
	windup_timer = maxf(windup_timer - delta, 0.0)
	burst_timer = maxf(burst_timer - delta, 0.0)
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	stagger_timer = maxf(stagger_timer - delta, 0.0)
	group_alert_cooldown = maxf(group_alert_cooldown - delta, 0.0)

	if impact_decay_delay > 0.0:
		impact_decay_delay = maxf(impact_decay_delay - delta, 0.0)
	elif impact_amount > 0.0:
		impact_amount = maxf(impact_amount - IMPACT_DECAY_RATE * delta, 0.0)


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		velocity.y = 0.0
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)


func _update_patrol() -> void:
	if is_on_wall() or _would_walk_off_ledge(patrol_direction * movement_speed):
		patrol_direction *= -1.0

	var left_limit := home_position.x - patrol_half_width
	var right_limit := home_position.x + patrol_half_width
	if global_position.x <= left_limit:
		patrol_direction = 1.0
	elif global_position.x >= right_limit:
		patrol_direction = -1.0

	facing_direction = patrol_direction
	velocity.x = patrol_direction * movement_speed * 0.58


func _update_suspicious(_delta: float, has_target_contact: bool) -> void:
	if has_target_contact:
		_begin_alert()
		return

	var horizontal_delta := last_known_position.x - global_position.x
	if absf(horizontal_delta) > 24.0:
		_face_position(last_known_position)
		velocity.x = facing_direction * movement_speed * 0.62
		if _would_walk_off_ledge(velocity.x):
			velocity.x = 0.0
	else:
		velocity.x = 0.0

	if suspicious_timer <= 0.0:
		_begin_search(last_known_position)


func _update_alert(_delta: float, has_target_contact: bool) -> void:
	velocity.x = 0.0
	if has_target_contact:
		last_known_position = target.global_position
		_face_target()
	else:
		_face_position(last_known_position)

	if alert_timer > 0.0:
		return
	if has_target_contact:
		state = State.COMBAT
	else:
		_begin_search(last_known_position)


func _update_combat(_delta: float, has_target_contact: bool) -> void:
	if has_target_contact:
		last_known_position = target.global_position
		lost_target_timer = LOST_TARGET_DURATION
	else:
		if lost_target_timer <= 0.0:
			_begin_search(last_known_position)
			return

	var target_position := target.global_position if has_target_contact else last_known_position
	var horizontal_distance := absf(target_position.x - global_position.x)
	_face_position(target_position)

	if horizontal_distance < retreat_distance:
		var away_direction := -signf(target_position.x - global_position.x)
		if is_zero_approx(away_direction):
			away_direction = -facing_direction
		velocity.x = away_direction * movement_speed
		if _would_walk_off_ledge(velocity.x):
			velocity.x = 0.0
		return

	velocity.x = 0.0
	if has_target_contact and attack_cooldown <= 0.0:
		_begin_windup()


func _update_windup(has_target_contact: bool) -> void:
	velocity.x = 0.0
	if has_target_contact:
		last_known_position = target.global_position
	_face_position(_get_attack_aim_position(has_target_contact))
	if windup_timer <= 0.0:
		state = State.BURST
		burst_shots_remaining = 3
		burst_shot_index = 0
		burst_timer = 0.0


func _update_burst(has_target_contact: bool) -> void:
	velocity.x = 0.0
	if has_target_contact:
		last_known_position = target.global_position

	var aim_position := _get_attack_aim_position(has_target_contact)
	_face_position(aim_position)

	if burst_shots_remaining > 0 and burst_timer <= 0.0:
		_fire_projectile_at(aim_position, burst_shot_index)
		burst_shots_remaining -= 1
		burst_shot_index += 1
		burst_timer = burst_interval

	if burst_shots_remaining <= 0 and burst_timer <= 0.0:
		attack_cooldown = attack_cooldown_duration
		_choose_relocation_target()
		state = State.RELOCATE


func _update_relocate(has_target_contact: bool) -> void:
	if has_target_contact:
		last_known_position = target.global_position
		lost_target_timer = LOST_TARGET_DURATION
	elif lost_target_timer <= 0.0:
		_begin_search(last_known_position)
		return

	var horizontal_delta := relocate_target_x - global_position.x
	if absf(horizontal_delta) <= 14.0:
		global_position.x = relocate_target_x
		velocity.x = 0.0
		state = State.COMBAT
		return

	facing_direction = signf(horizontal_delta)
	if is_zero_approx(facing_direction):
		facing_direction = patrol_direction
	velocity.x = facing_direction * movement_speed * 0.88
	if is_on_wall() or _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0
		relocate_target_x = global_position.x
		state = State.COMBAT


func _update_search(_delta: float, has_target_contact: bool) -> void:
	if has_target_contact:
		_begin_alert()
		return
	if search_timer <= 0.0:
		state = State.RETURN
		return

	var anchor_delta := search_anchor_position.x - global_position.x
	if absf(anchor_delta) > 28.0:
		_face_position(search_anchor_position)
		velocity.x = facing_direction * movement_speed * 0.58
		if _would_walk_off_ledge(velocity.x):
			velocity.x = 0.0
		return

	if search_turn_timer <= 0.0 or is_on_wall():
		search_direction *= -1.0
		search_turn_timer = SEARCH_TURN_INTERVAL

	var left_limit := search_anchor_position.x - 75.0
	var right_limit := search_anchor_position.x + 75.0
	if global_position.x <= left_limit:
		search_direction = 1.0
	elif global_position.x >= right_limit:
		search_direction = -1.0

	facing_direction = search_direction
	velocity.x = search_direction * movement_speed * 0.45
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0
		search_direction *= -1.0


func _update_return() -> void:
	var home_delta := home_position.x - global_position.x
	if absf(home_delta) <= 16.0:
		global_position.x = home_position.x
		alerted = false
		investigating_noise = false
		state = State.PATROL
		patrol_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
		velocity.x = patrol_direction * movement_speed * 0.58
		return

	_face_position(home_position)
	velocity.x = facing_direction * movement_speed * 0.72
	if _would_walk_off_ledge(velocity.x):
		velocity.x = 0.0


func _update_stagger() -> void:
	velocity.x = move_toward(velocity.x, 0.0, movement_speed * 0.18)
	if stagger_timer <= 0.0:
		state = State.COMBAT if alerted else State.PATROL


func _begin_alert() -> void:
	var was_alerted := alerted
	alerted = true
	investigating_noise = false
	state = State.ALERT
	alert_timer = ALERT_DELAY
	lost_target_timer = LOST_TARGET_DURATION
	velocity.x = 0.0
	if _has_valid_target():
		last_known_position = target.global_position
		_face_target()
	if not was_alerted:
		alert_started.emit(self)
		_broadcast_group_alert()


func _begin_suspicious(world_position: Vector2) -> void:
	var was_alerted := alerted
	alerted = true
	investigating_noise = true
	state = State.SUSPICIOUS
	suspicious_timer = SUSPICIOUS_DURATION
	last_known_position = world_position
	velocity.x = 0.0
	_face_position(world_position)
	if not was_alerted:
		alert_started.emit(self)


func _begin_search(world_position: Vector2) -> void:
	alerted = true
	investigating_noise = true
	state = State.SEARCH
	search_anchor_position = world_position
	search_timer = SEARCH_DURATION
	search_turn_timer = 0.0
	search_direction = facing_direction if not is_zero_approx(facing_direction) else 1.0
	velocity.x = 0.0


func _begin_windup() -> void:
	state = State.WINDUP
	windup_timer = burst_windup
	velocity.x = 0.0
	_face_target()
	aim_line.visible = true
	_update_aim_line()


func _choose_relocation_target() -> void:
	var direction := -facing_direction
	if _has_valid_target():
		direction = signf(global_position.x - target.global_position.x)
	if is_zero_approx(direction):
		direction = -patrol_direction

	var desired := global_position.x + direction * preferred_distance * 0.42
	relocate_target_x = clampf(
		desired, home_position.x - patrol_half_width, home_position.x + patrol_half_width
	)


func _get_attack_aim_position(has_target_contact: bool) -> Vector2:
	if has_target_contact and _has_valid_target():
		return target.global_position + Vector2(0.0, -8.0)
	return last_known_position + Vector2(0.0, -8.0)


func _fire_projectile_at(world_position: Vector2, shot_index: int) -> void:
	if projectile_container == null or not is_instance_valid(projectile_container):
		return
	var projectile := PROJECTILE_SCENE.instantiate() as PinProjectile
	if projectile == null:
		return
	projectile_container.add_child(projectile)
	projectile.global_position = muzzle.global_position
	var base_direction := (world_position - muzzle.global_position).normalized()
	var spread_degrees := float(shot_index - 1) * 4.5
	projectile.setup(base_direction.rotated(deg_to_rad(spread_degrees)), self)


func _update_aim_line() -> void:
	if not _has_valid_target():
		aim_line.visible = false
		return
	aim_line.points = PackedVector2Array(
		[
			to_local(muzzle.global_position),
			to_local(target.global_position + Vector2(0.0, -8.0)),
		]
	)


func _can_see_target() -> bool:
	if not _has_valid_target():
		return false
	var to_target := target.global_position - global_position
	if to_target.length() > vision_range:
		return false
	var forward := Vector2(facing_direction, 0.0)
	var minimum_dot := cos(deg_to_rad(vision_half_angle_degrees))
	if forward.dot(to_target.normalized()) < minimum_dot:
		return false
	return _has_clear_path_to_position(target.global_position + Vector2(0.0, -8.0))


func _can_detect_target_by_proximity() -> bool:
	if not _has_valid_target():
		return false
	if global_position.distance_to(target.global_position) > proximity_range:
		return false
	return _has_clear_path_to_position(target.global_position + Vector2(0.0, -8.0))


func _has_valid_target() -> bool:
	return target != null and is_instance_valid(target) and not target.is_dead


func _has_clear_path_to_position(world_position: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		muzzle.global_position, world_position, (1 << 0) | (1 << 12)
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _would_walk_off_ledge(horizontal_velocity: float) -> bool:
	if not is_on_floor() or is_zero_approx(horizontal_velocity):
		return false
	var direction := signf(horizontal_velocity)
	var ray_start := global_position + Vector2(direction * LEDGE_PROBE_FORWARD, LEDGE_PROBE_START_Y)
	var ray_end := ray_start + Vector2(0.0, LEDGE_PROBE_DEPTH)
	var query := PhysicsRayQueryParameters2D.create(ray_start, ray_end, 1 << 0)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _face_target() -> void:
	if _has_valid_target():
		_face_position(target.global_position)


func _face_position(world_position: Vector2) -> void:
	var horizontal_delta := world_position.x - global_position.x
	if not is_zero_approx(horizontal_delta):
		facing_direction = signf(horizontal_delta)


func receive_combat_noise(noise_position: Vector2, noise_radius: float, source: Node) -> void:
	if not combat_active or is_defeated or not _has_valid_target():
		return
	if source != target:
		return
	var effective_radius := minf(maxf(noise_radius, 0.0), hearing_range)
	if global_position.distance_to(noise_position) > effective_radius:
		return
	if _can_see_target() or _can_detect_target_by_proximity():
		if not alerted:
			_begin_alert()
		return
	_begin_suspicious(_get_perceived_noise_position(noise_position))


func receive_group_alert(source_enemy: Node2D, threat_direction: Vector2) -> void:
	if source_enemy == null or source_enemy == self or is_defeated:
		return
	if global_position.distance_to(source_enemy.global_position) > GROUP_ALERT_RADIUS:
		return
	if state in [State.ALERT, State.COMBAT, State.WINDUP, State.BURST, State.STAGGER, State.DEAD]:
		return
	if not combat_active:
		set_combat_active(true)

	var direction := threat_direction.normalized()
	if direction.is_zero_approx():
		direction = global_position.direction_to(source_enemy.global_position)
	if direction.is_zero_approx():
		direction = Vector2(facing_direction, 0.0)
	var estimated_position := global_position + direction * GROUP_ALERT_ESTIMATE_DISTANCE
	_begin_suspicious(estimated_position)
	group_alert_received.emit(source_enemy)


func _broadcast_group_alert() -> void:
	if group_alert_cooldown > 0.0:
		return
	var direction := last_known_position - global_position
	if direction.is_zero_approx() and _has_valid_target():
		direction = target.global_position - global_position
	if direction.is_zero_approx():
		direction = Vector2(facing_direction, 0.0)
	direction = direction.normalized()

	for candidate in get_tree().get_nodes_in_group(&"enemy_group_alert_receiver"):
		if candidate == self or not (candidate is Node2D):
			continue
		var receiver := candidate as Node2D
		if global_position.distance_to(receiver.global_position) > GROUP_ALERT_RADIUS:
			continue
		if receiver.has_method(&"receive_group_alert"):
			receiver.call(&"receive_group_alert", self, direction)
	group_alert_cooldown = GROUP_ALERT_COOLDOWN


func _get_perceived_noise_position(noise_position: Vector2) -> Vector2:
	if _has_clear_path_to_position(noise_position):
		return noise_position
	var to_noise := noise_position - global_position
	if to_noise.is_zero_approx():
		return global_position
	var perceived_distance := minf(to_noise.length() * 0.55, hearing_range * 0.62)
	return global_position + to_noise.normalized() * perceived_distance


func _get_damage_direction_estimate(packet: DamagePacket) -> Vector2:
	if packet.source is Node2D:
		var source_position := (packet.source as Node2D).global_position
		if _has_clear_path_to_position(source_position):
			return source_position
	var source_direction := -packet.direction
	if source_direction.is_zero_approx():
		source_direction = Vector2(-facing_direction, 0.0)
	return global_position + source_direction.normalized() * 230.0


func _on_damage_received(packet: DamagePacket, _final_amount: float) -> void:
	if is_defeated:
		return
	damage_flash_timer = 0.10
	body_visual.color = BODY_HIT_COLOR
	impact_amount += packet.stagger
	impact_decay_delay = IMPACT_DECAY_DELAY

	var has_target_contact := _can_see_target() or _can_detect_target_by_proximity()
	if has_target_contact:
		last_known_position = target.global_position
		if not alerted:
			_begin_alert()
	else:
		_begin_suspicious(_get_damage_direction_estimate(packet))

	if impact_amount >= impact_threshold and health_component.current_health > 0.0:
		impact_amount = 0.0
		state = State.STAGGER
		stagger_timer = STAGGER_DURATION
		windup_timer = 0.0
		burst_shots_remaining = 0
		velocity.x = 0.0
		aim_line.visible = false
	_refresh_health_label()


func _on_health_changed(_current_health: float, _maximum_health_value: float) -> void:
	_refresh_health_label()


func _on_died(_packet: DamagePacket) -> void:
	if is_defeated:
		return
	is_defeated = true
	combat_active = false
	alerted = false
	investigating_noise = false
	state = State.DEAD
	velocity = Vector2.ZERO
	body_collision.set_deferred("disabled", true)
	hurtbox.set_hurtbox_enabled(false)
	health_label.visible = false
	aim_line.visible = false
	body_visual.color = BODY_DISABLED_COLOR
	core_visual.color = Color(0.18, 0.18, 0.22, 1.0)
	visual_root.visible = true
	visible = true
	death_sequence_active = true
	death_sequence_timer = DEATH_BLINK_DURATION
	death_blink_timer = DEATH_BLINK_INTERVAL


func _update_death_sequence(delta: float) -> void:
	death_sequence_timer = maxf(death_sequence_timer - delta, 0.0)
	death_blink_timer = maxf(death_blink_timer - delta, 0.0)
	if death_sequence_timer <= 0.0:
		death_sequence_active = false
		visual_root.visible = false
		visible = false
		defeated.emit(self)
		return
	if death_blink_timer <= 0.0:
		visual_root.visible = not visual_root.visible
		death_blink_timer = DEATH_BLINK_INTERVAL


func _refresh_visuals() -> void:
	if not is_node_ready():
		return
	visual_root.scale.x = facing_direction
	match state:
		State.DEAD:
			core_visual.color = Color(0.18, 0.18, 0.22, 1.0)
		State.WINDUP, State.BURST:
			core_visual.color = CORE_ATTACK_COLOR
		State.ALERT, State.COMBAT, State.RELOCATE:
			core_visual.color = CORE_ALERT_COLOR
		State.SUSPICIOUS, State.SEARCH:
			core_visual.color = CORE_SUSPICIOUS_COLOR
		State.STAGGER:
			core_visual.color = CORE_ALERT_COLOR if alerted else CORE_IDLE_COLOR
		_:
			core_visual.color = CORE_IDLE_COLOR


func _refresh_health_label() -> void:
	if not is_node_ready():
		return
	if is_defeated:
		health_label.text = "PIN-3\nDISABLED"
	else:
		health_label.text = (
			"PIN-3\nHP %02d / %02d"
			% [
				roundi(health_component.current_health),
				roundi(health_component.maximum_health),
			]
		)
