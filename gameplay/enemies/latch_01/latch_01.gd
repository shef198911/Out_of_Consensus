class_name Latch01
extends CharacterBody2D

signal defeated(enemy: Latch01)
signal alert_started(enemy: Latch01)

enum State {
	DORMANT,
	PATROL,
	SUSPICIOUS,
	ALERT,
	COMBAT,
	WINDUP,
	BURST,
	SEARCH,
	RETURN,
	STAGGER,
	DEAD,
}

const PROJECTILE_SCENE := preload("res://gameplay/enemies/latch_01/latch_projectile.tscn")
const GRAVITY := 1800.0
const IMPACT_DECAY_DELAY := 1.20
const IMPACT_DECAY_RATE := 20.0
const STAGGER_DURATION := 0.50
const ALERT_DELAY := 0.18
const LOST_TARGET_DURATION := 1.40
const AWARENESS_GRACE_DURATION := 0.45
const NOISE_ALERT_DELAY := 0.30
const NOISE_MEMORY_DURATION := 2.10
const SEARCH_DURATION := 3.60
const SEARCH_TURN_INTERVAL := 0.70
const SEARCH_HALF_WIDTH := 90.0
const INVESTIGATION_REACHED_DISTANCE := 24.0
const RETURN_REACHED_DISTANCE := 18.0
const LOW_COVER_LAYER := 1 << 12
const LOW_COVER_SAMPLE_OFFSETS: Array[Vector2] = [
	Vector2(-8.0, 8.0),
	Vector2(0.0, 8.0),
	Vector2(8.0, 8.0),
	Vector2(0.0, 18.0),
]
const BLOCKED_NOISE_DISTANCE_FACTOR := 0.55
const DAMAGE_DIRECTION_ESTIMATE_DISTANCE := 220.0
const VISOR_IDLE_COLOR := Color(0.31, 0.91, 0.85, 1.0)
const VISOR_INVESTIGATE_COLOR := Color(1.0, 0.86, 0.30, 1.0)
const VISOR_ALERT_COLOR := Color(1.0, 0.67, 0.24, 1.0)
const VISOR_ATTACK_COLOR := Color(1.0, 0.30, 0.22, 1.0)
const BODY_NORMAL_COLOR := Color(0.28, 0.31, 0.39, 1.0)
const BODY_HIT_COLOR := Color(0.96, 0.89, 0.70, 1.0)
const BODY_DISABLED_COLOR := Color(0.12, 0.13, 0.17, 1.0)
const DEATH_BLINK_DURATION := 1.00
const DEATH_BLINK_INTERVAL := 0.10
const LATCH_ASSET_ROOT := "res://gameplay/enemies/latch_01/assets_v005"
const LATCH_VISUAL_OFFSET := Vector2(0.0, -8.0)
const LATCH_PROJECTILE_SPAWN := Vector2(46.0, -13.0)

@export var maximum_health: float = 60.0
@export var impact_threshold: float = 34.0
@export var patrol_speed: float = 82.0
@export var patrol_half_width: float = 125.0
@export var vision_range: float = 430.0
@export var vision_half_angle_degrees: float = 52.5
@export var proximity_range: float = 118.0
@export var hearing_range: float = 560.0
@export var burst_windup: float = 0.55
@export var burst_interval: float = 0.13
@export var attack_cooldown_duration: float = 1.55
@export var starts_facing_direction: float = 1.0

var state: State = State.DORMANT
var target: PlayerController
var projectile_container: Node2D
var home_position: Vector2
var patrol_direction: float = 1.0
var facing_direction: float = 1.0
var combat_active: bool = false
var is_defeated: bool = false
var alerted: bool = false
var investigating_noise: bool = false
var last_seen_position: Vector2 = Vector2.ZERO
var search_anchor_position: Vector2 = Vector2.ZERO
var search_direction: float = 1.0
var awareness_grace_timer: float = 0.0
var alert_timer: float = 0.0
var lost_target_timer: float = 0.0
var search_timer: float = 0.0
var search_turn_timer: float = 0.0
var windup_timer: float = 0.0
var burst_timer: float = 0.0
var burst_shots_remaining: int = 0
var attack_cooldown: float = 0.0
var stagger_timer: float = 0.0
var stagger_resume_state: int = State.PATROL
var impact_amount: float = 0.0
var impact_decay_delay: float = 0.0
var damage_flash_timer: float = 0.0
var death_sequence_active: bool = false
var death_sequence_timer: float = 0.0
var death_blink_timer: float = 0.0
var latch_sprite: AnimatedSprite2D
var latch_hidden_visuals: Array[CanvasItem] = []
var latch_detection_mode: StringName = &""
var latch_transition_active := false

@onready var body_visual: Polygon2D = %BodyVisual
@onready var visor: Polygon2D = %Visor
@onready var visual_root: Node2D = %VisualRoot
@onready var body_collision: CollisionShape2D = %BodyCollision
@onready var hurtbox: HurtboxComponent = %Hurtbox
@onready var health_component: HealthComponent = %HealthComponent
@onready var muzzle: Marker2D = %Muzzle
@onready var health_label: Label = %HealthLabel


func _ready() -> void:
	add_to_group(&"combat_noise_listener")
	home_position = global_position
	last_seen_position = home_position
	search_anchor_position = home_position
	facing_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	patrol_direction = facing_direction
	search_direction = facing_direction
	health_component.maximum_health = maximum_health
	health_component.restore_full()
	health_component.damage_received.connect(_on_damage_received)
	health_component.health_changed.connect(_on_health_changed)
	health_component.died.connect(_on_died)
	_install_latch_sprite()
	set_combat_active(false)
	_refresh_visuals()
	_refresh_health_label()


func _physics_process(delta: float) -> void:
	if not combat_active or is_defeated:
		return

	_update_timers(delta)
	_apply_gravity(delta)

	if not _has_valid_target():
		_update_without_valid_target(delta)
		move_and_slide()
		_refresh_visuals()
		return

	var can_see_target := _can_see_target()
	var can_detect_by_proximity := _can_detect_target_by_proximity()
	if can_detect_by_proximity and not can_see_target:
		_face_target()
		can_see_target = _can_see_target()
	var has_target_contact := can_see_target or can_detect_by_proximity

	if has_target_contact:
		_remember_target_position()
		if (
			awareness_grace_timer <= 0.0
			and state not in [
				State.ALERT,
				State.COMBAT,
				State.WINDUP,
				State.BURST,
				State.STAGGER,
			]
		):
			_begin_alert()

	match state:
		State.PATROL:
			_update_patrol()
		State.SUSPICIOUS:
			_update_suspicious(delta)
		State.ALERT:
			_update_alert(delta, has_target_contact)
		State.COMBAT:
			_update_combat(delta, has_target_contact)
		State.WINDUP:
			_update_windup(has_target_contact)
		State.BURST:
			_update_burst(has_target_contact)
		State.SEARCH:
			_update_search(delta)
		State.RETURN:
			_update_return()
		State.STAGGER:
			_update_stagger(delta)
		State.DORMANT, State.DEAD:
			velocity.x = 0.0

	move_and_slide()
	_refresh_visuals()


func _process(delta: float) -> void:
	if is_defeated:
		body_visual.color = BODY_DISABLED_COLOR
		if death_sequence_active:
			_update_death_sequence(delta)
		return
	if damage_flash_timer > 0.0:
		damage_flash_timer = maxf(damage_flash_timer - delta, 0.0)
		body_visual.color = BODY_HIT_COLOR if damage_flash_timer > 0.0 else BODY_NORMAL_COLOR


func configure(p_target: PlayerController, p_projectile_container: Node2D) -> void:
	target = p_target
	projectile_container = p_projectile_container


func set_combat_active(value: bool) -> void:
	combat_active = value and not is_defeated
	body_collision.set_deferred("disabled", not combat_active)
	hurtbox.set_hurtbox_enabled(combat_active)

	if combat_active:
		visible = true
		alerted = false
		investigating_noise = false
		state = State.PATROL
		awareness_grace_timer = AWARENESS_GRACE_DURATION
		patrol_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
		facing_direction = patrol_direction
		search_direction = patrol_direction
	else:
		velocity = Vector2.ZERO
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
	patrol_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	facing_direction = patrol_direction
	search_direction = patrol_direction
	last_seen_position = home_position
	search_anchor_position = home_position
	awareness_grace_timer = 0.0
	alert_timer = 0.0
	lost_target_timer = 0.0
	search_timer = 0.0
	search_turn_timer = 0.0
	windup_timer = 0.0
	burst_timer = 0.0
	burst_shots_remaining = 0
	attack_cooldown = 0.0
	stagger_timer = 0.0
	stagger_resume_state = State.PATROL
	impact_amount = 0.0
	impact_decay_delay = 0.0
	damage_flash_timer = 0.0
	death_sequence_active = false
	death_sequence_timer = 0.0
	death_blink_timer = 0.0
	visible = true
	visual_root.visible = true
	health_label.visible = true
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
	death_sequence_timer = 0.0
	death_blink_timer = 0.0
	visual_root.visible = false
	health_label.visible = false
	visible = false
	body_collision.set_deferred("disabled", true)
	hurtbox.set_hurtbox_enabled(false)


func receive_damage(packet: DamagePacket) -> bool:
	if not combat_active or is_defeated:
		return false
	return health_component.apply_damage(packet)


func _update_timers(delta: float) -> void:
	awareness_grace_timer = maxf(awareness_grace_timer - delta, 0.0)
	alert_timer = maxf(alert_timer - delta, 0.0)
	windup_timer = maxf(windup_timer - delta, 0.0)
	burst_timer = maxf(burst_timer - delta, 0.0)
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	stagger_timer = maxf(stagger_timer - delta, 0.0)

	if impact_decay_delay > 0.0:
		impact_decay_delay = maxf(impact_decay_delay - delta, 0.0)
	elif impact_amount > 0.0:
		impact_amount = maxf(impact_amount - IMPACT_DECAY_RATE * delta, 0.0)


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		velocity.y = 0.0
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)


func _update_without_valid_target(delta: float) -> void:
	if state in [
		State.SUSPICIOUS,
		State.ALERT,
		State.COMBAT,
		State.WINDUP,
		State.BURST,
		State.SEARCH,
	]:
		_begin_return()

	if state == State.RETURN:
		_update_return()
	elif state == State.STAGGER:
		_update_stagger(delta)
	else:
		velocity.x = 0.0


func _update_patrol() -> void:
	if is_on_wall():
		patrol_direction *= -1.0

	var left_limit := home_position.x - patrol_half_width
	var right_limit := home_position.x + patrol_half_width

	if global_position.x <= left_limit:
		patrol_direction = 1.0
	elif global_position.x >= right_limit:
		patrol_direction = -1.0

	facing_direction = patrol_direction
	velocity.x = patrol_direction * patrol_speed


func _update_suspicious(delta: float) -> void:
	investigating_noise = true
	lost_target_timer = maxf(lost_target_timer - delta, 0.0)

	if alert_timer > 0.0:
		velocity.x = 0.0
		_face_position(last_seen_position)
		return

	var investigation_delta := last_seen_position.x - global_position.x
	if (
		absf(investigation_delta) <= INVESTIGATION_REACHED_DISTANCE
		or lost_target_timer <= 0.0
	):
		_begin_search(last_seen_position)
		return

	_face_position(last_seen_position)
	velocity.x = facing_direction * patrol_speed * 0.78


func _update_alert(delta: float, has_target_contact: bool) -> void:
	velocity.x = 0.0

	if has_target_contact:
		_remember_target_position()
		lost_target_timer = LOST_TARGET_DURATION
		_face_target()
	else:
		lost_target_timer = maxf(lost_target_timer - delta, 0.0)
		_face_position(last_seen_position)

	if alert_timer > 0.0:
		return

	if has_target_contact:
		_begin_combat()
	else:
		_begin_search(last_seen_position)


func _update_combat(delta: float, has_target_contact: bool) -> void:
	investigating_noise = false

	if has_target_contact:
		_remember_target_position()
		lost_target_timer = LOST_TARGET_DURATION
	else:
		lost_target_timer = maxf(lost_target_timer - delta, 0.0)
		if lost_target_timer <= 0.0:
			_begin_search(last_seen_position)
			return

	if has_target_contact:
		velocity.x = 0.0
		_face_target()
		if attack_cooldown <= 0.0:
			_begin_windup()
		return

	var seek_delta := last_seen_position.x - global_position.x
	if absf(seek_delta) > INVESTIGATION_REACHED_DISTANCE:
		_face_position(last_seen_position)
		velocity.x = facing_direction * patrol_speed
	else:
		velocity.x = 0.0
		_face_position(last_seen_position)


func _update_windup(has_target_contact: bool) -> void:
	velocity.x = 0.0

	if has_target_contact:
		_remember_target_position()

	_face_position(_get_attack_aim_position(has_target_contact))

	if windup_timer <= 0.0:
		state = State.BURST
		burst_shots_remaining = 3
		burst_timer = 0.0


func _update_burst(has_target_contact: bool) -> void:
	velocity.x = 0.0

	if has_target_contact:
		_remember_target_position()

	var aim_position := _get_attack_aim_position(has_target_contact)
	_face_position(aim_position)

	if burst_shots_remaining > 0 and burst_timer <= 0.0:
		_fire_projectile_at(aim_position)
		burst_shots_remaining -= 1
		burst_timer = burst_interval

	if burst_shots_remaining <= 0 and burst_timer <= 0.0:
		state = State.COMBAT
		attack_cooldown = attack_cooldown_duration


func _update_search(delta: float) -> void:
	investigating_noise = true
	search_timer = maxf(search_timer - delta, 0.0)

	if search_timer <= 0.0:
		_begin_return()
		return

	var anchor_delta := search_anchor_position.x - global_position.x
	if absf(anchor_delta) > INVESTIGATION_REACHED_DISTANCE:
		_face_position(search_anchor_position)
		velocity.x = facing_direction * patrol_speed * 0.72
		return

	search_turn_timer = maxf(search_turn_timer - delta, 0.0)
	if search_turn_timer <= 0.0 or is_on_wall():
		search_direction *= -1.0
		search_turn_timer = SEARCH_TURN_INTERVAL

	var left_limit := search_anchor_position.x - SEARCH_HALF_WIDTH
	var right_limit := search_anchor_position.x + SEARCH_HALF_WIDTH

	if global_position.x <= left_limit:
		search_direction = 1.0
	elif global_position.x >= right_limit:
		search_direction = -1.0

	facing_direction = search_direction
	velocity.x = search_direction * patrol_speed * 0.55


func _update_return() -> void:
	investigating_noise = false
	var home_delta := home_position.x - global_position.x

	if absf(home_delta) <= RETURN_REACHED_DISTANCE:
		global_position.x = home_position.x
		_finish_return_to_patrol()
		return

	_face_position(home_position)
	velocity.x = facing_direction * patrol_speed * 0.85


func _update_stagger(_delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, patrol_speed * 0.16)

	if stagger_timer > 0.0:
		return

	state = stagger_resume_state as State

	if state == State.ALERT and alert_timer <= 0.0:
		alert_timer = ALERT_DELAY
	elif state == State.WINDUP or state == State.BURST:
		state = State.COMBAT


func _begin_alert() -> void:
	var was_alerted := alerted
	alerted = true
	investigating_noise = false
	state = State.ALERT
	alert_timer = ALERT_DELAY
	lost_target_timer = LOST_TARGET_DURATION
	velocity.x = 0.0
	_remember_target_position()
	_face_target()

	if not was_alerted:
		alert_started.emit(self)


func _begin_combat() -> void:
	alerted = true
	investigating_noise = false
	state = State.COMBAT
	lost_target_timer = LOST_TARGET_DURATION
	velocity.x = 0.0


func _begin_windup() -> void:
	state = State.WINDUP
	windup_timer = burst_windup
	velocity.x = 0.0
	_face_target()


func _begin_suspicious(investigation_position: Vector2) -> void:
	var was_alerted := alerted
	alerted = true
	investigating_noise = true
	state = State.SUSPICIOUS
	alert_timer = NOISE_ALERT_DELAY
	last_seen_position = investigation_position
	lost_target_timer = NOISE_MEMORY_DURATION
	velocity.x = 0.0
	_face_position(last_seen_position)

	if not was_alerted:
		alert_started.emit(self)


func _begin_search(anchor_position: Vector2) -> void:
	alerted = true
	investigating_noise = true
	state = State.SEARCH
	search_anchor_position = anchor_position
	search_timer = SEARCH_DURATION
	search_turn_timer = 0.0
	search_direction = facing_direction if not is_zero_approx(facing_direction) else 1.0
	velocity.x = 0.0


func _begin_return() -> void:
	alerted = true
	investigating_noise = false
	state = State.RETURN
	velocity.x = 0.0


func _finish_return_to_patrol() -> void:
	alerted = false
	investigating_noise = false
	state = State.PATROL
	last_seen_position = home_position
	search_anchor_position = home_position
	lost_target_timer = 0.0
	search_timer = 0.0
	search_turn_timer = 0.0
	patrol_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	facing_direction = patrol_direction
	velocity.x = patrol_direction * patrol_speed


func _remember_target_position() -> void:
	if not _has_valid_target():
		return
	last_seen_position = target.global_position


func _get_attack_aim_position(has_target_contact: bool) -> Vector2:
	if has_target_contact and _has_valid_target():
		return target.global_position + Vector2(0.0, -8.0)
	return last_seen_position + Vector2(0.0, -8.0)


func _fire_projectile_at(world_position: Vector2) -> void:
	if projectile_container == null or not is_instance_valid(projectile_container):
		return

	_face_position(world_position)
	_sync_attack_facing(world_position)
	_refresh_visuals()

	var projectile := PROJECTILE_SCENE.instantiate() as LatchProjectile
	if projectile == null:
		return

	projectile_container.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.setup((world_position - muzzle.global_position).normalized(), self)


func _can_see_target() -> bool:
	if not _has_valid_target():
		return false
	if _is_target_concealed_by_low_cover():
		return false

	var to_target := target.global_position - global_position
	if to_target.length() > vision_range:
		return false

	var forward := Vector2(facing_direction, 0.0)
	var minimum_dot := cos(deg_to_rad(vision_half_angle_degrees))
	if forward.dot(to_target.normalized()) < minimum_dot:
		return false

	return _has_line_of_sight()


func _can_detect_target_by_proximity() -> bool:
	if not _has_valid_target():
		return false
	if _is_target_concealed_by_low_cover():
		return false
	if global_position.distance_to(target.global_position) > proximity_range:
		return false
	return _has_line_of_sight()


func _is_target_concealed_by_low_cover() -> bool:
	if not _has_valid_target() or not target.is_crouching:
		return false

	if target.is_in_low_cover():
		return true

	var point_query := PhysicsPointQueryParameters2D.new()
	point_query.collision_mask = LOW_COVER_LAYER
	point_query.collide_with_bodies = true
	point_query.collide_with_areas = false

	for sample_offset in LOW_COVER_SAMPLE_OFFSETS:
		point_query.position = target.global_position + sample_offset
		if not get_world_2d().direct_space_state.intersect_point(point_query, 4).is_empty():
			return true

	return false


func _has_valid_target() -> bool:
	return target != null and is_instance_valid(target) and not target.is_dead


func _has_line_of_sight() -> bool:
	return _has_clear_path_to_position(target.global_position + Vector2(0.0, -8.0))


func _has_clear_path_to_position(world_position: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		muzzle.global_position,
		world_position,
		(1 << 0) | (1 << 12)
	)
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
		if is_node_ready():
			visual_root.scale.x = facing_direction


func receive_combat_noise(
	noise_position: Vector2,
	noise_radius: float,
	source: Node
) -> void:
	if not combat_active or is_defeated or not _has_valid_target():
		return
	if source != target:
		return

	var effective_radius := minf(maxf(noise_radius, 0.0), hearing_range)
	if global_position.distance_to(noise_position) > effective_radius:
		return

	var has_target_contact := _can_see_target() or _can_detect_target_by_proximity()
	if has_target_contact:
		if state not in [
			State.ALERT,
			State.COMBAT,
			State.WINDUP,
			State.BURST,
			State.STAGGER,
		]:
			_begin_alert()
		return

	if state in [State.WINDUP, State.BURST, State.STAGGER]:
		return

	_begin_suspicious(_get_perceived_noise_position(noise_position))


func _get_perceived_noise_position(noise_position: Vector2) -> Vector2:
	if _has_clear_path_to_position(noise_position):
		return noise_position

	var to_noise := noise_position - global_position
	if to_noise.is_zero_approx():
		return global_position

	var estimated_distance := clampf(
		to_noise.length() * BLOCKED_NOISE_DISTANCE_FACTOR,
		80.0,
		hearing_range * 0.65
	)
	return global_position + to_noise.normalized() * estimated_distance


func _get_damage_direction_estimate(packet: DamagePacket) -> Vector2:
	if packet.source is Node2D:
		var source_position := (packet.source as Node2D).global_position
		if _has_clear_path_to_position(source_position):
			return source_position

	var source_direction := -packet.direction
	if source_direction.is_zero_approx():
		source_direction = Vector2(-facing_direction, 0.0)

	return global_position + source_direction.normalized() * DAMAGE_DIRECTION_ESTIMATE_DISTANCE


func _get_stagger_resume_state() -> int:
	if state in [State.WINDUP, State.BURST]:
		return State.COMBAT
	if state in [State.DORMANT, State.DEAD]:
		return State.PATROL
	return state


func _on_damage_received(packet: DamagePacket, _final_amount: float) -> void:
	if is_defeated:
		return

	damage_flash_timer = 0.10
	body_visual.color = BODY_HIT_COLOR
	impact_amount += packet.stagger
	impact_decay_delay = IMPACT_DECAY_DELAY

	var has_target_contact := _can_see_target() or _can_detect_target_by_proximity()
	if has_target_contact:
		_remember_target_position()
		if state not in [
			State.ALERT,
			State.COMBAT,
			State.WINDUP,
			State.BURST,
			State.STAGGER,
		]:
			_begin_alert()
		else:
			alerted = true
			investigating_noise = false
			lost_target_timer = LOST_TARGET_DURATION
	else:
		_begin_suspicious(_get_damage_direction_estimate(packet))

	if impact_amount >= impact_threshold and health_component.current_health > 0.0:
		impact_amount = 0.0
		stagger_resume_state = _get_stagger_resume_state()
		state = State.STAGGER
		stagger_timer = STAGGER_DURATION
		windup_timer = 0.0
		burst_shots_remaining = 0
		velocity.x = 0.0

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
	body_visual.color = BODY_DISABLED_COLOR
	visor.color = Color(0.20, 0.20, 0.22, 1.0)
	health_label.visible = false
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


func _install_latch_sprite() -> void:
	latch_hidden_visuals.clear()
	for node_name in [&"LeftLeg", &"RightLeg", &"BodyVisual", &"Visor", &"Core"]:
		var visual := visual_root.get_node_or_null(NodePath(node_name)) as CanvasItem
		if visual != null:
			visual.visible = false
			latch_hidden_visuals.append(visual)

	latch_sprite = AnimatedSprite2D.new()
	latch_sprite.name = "LatchV005AnimatedSprite"
	latch_sprite.sprite_frames = _build_latch_sprite_frames()
	latch_sprite.centered = true
	latch_sprite.offset = LATCH_VISUAL_OFFSET
	latch_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	latch_sprite.z_index = 4
	visual_root.add_child(latch_sprite)
	latch_sprite.animation_finished.connect(_on_latch_animation_finished)

	muzzle.position = LATCH_PROJECTILE_SPAWN
	_play_latch_animation(&"idle", true)


func _build_latch_sprite_frames() -> SpriteFrames:
	var result := SpriteFrames.new()
	if result.has_animation(&"default"):
		result.remove_animation(&"default")

	var animation_root := "%s/animations" % LATCH_ASSET_ROOT
	var directory := DirAccess.open(animation_root)
	if directory == null:
		return result

	directory.list_dir_begin()
	var folder_name := directory.get_next()
	while not folder_name.is_empty():
		if directory.current_is_dir() and not folder_name.begins_with("."):
			_add_latch_animation(result, StringName(folder_name), "%s/%s" % [animation_root, folder_name])
		folder_name = directory.get_next()
	directory.list_dir_end()
	return result


func _add_latch_animation(frames: SpriteFrames, animation_name: StringName, folder_path: String) -> void:
	var folder := DirAccess.open(folder_path)
	if folder == null:
		return

	var files: PackedStringArray = []
	folder.list_dir_begin()
	var file_name := folder.get_next()
	while not file_name.is_empty():
		if not folder.current_is_dir() and file_name.ends_with(".png"):
			files.append(file_name)
		file_name = folder.get_next()
	folder.list_dir_end()
	files.sort()

	if files.is_empty():
		return

	frames.add_animation(animation_name)
	frames.set_animation_loop(animation_name, _is_latch_loop(animation_name))
	frames.set_animation_speed(animation_name, _get_latch_fps(animation_name))
	for frame_name in files:
		var resource_path := "%s/%s" % [folder_path, frame_name]
		var texture: Texture2D
		var image := Image.new()
		if image.load(ProjectSettings.globalize_path(resource_path)) == OK:
			texture = ImageTexture.create_from_image(image)
		if texture != null:
			frames.add_frame(animation_name, texture)


func _is_latch_loop(animation_name: StringName) -> bool:
	var text := String(animation_name)
	return (
		text.ends_with("_idle")
		or text == "idle"
		or text == "patrol"
		or text == "heard_idle"
		or text == "heard_idle_cannon_ready"
		or text == "heard_patrol"
		or text == "not_detected_idle"
		or text == "not_detected_patrol"
		or text == "disabled_idle"
	)


func _get_latch_fps(animation_name: StringName) -> float:
	var text := String(animation_name)
	if text.contains("patrol"):
		return 8.0
	if text.contains("fire") or text.contains("attack_full"):
		return 12.0
	if text.contains("cannon") or text.contains("alert"):
		return 10.0
	if text.contains("hurt") or text.contains("death"):
		return 9.0
	return 6.0


func _refresh_latch_sprite() -> void:
	if latch_sprite == null or latch_sprite.sprite_frames == null:
		return

	for visual in latch_hidden_visuals:
		if visual != null and is_instance_valid(visual):
			visual.visible = false

	var next_mode := _get_latch_detection_mode()
	if next_mode != latch_detection_mode:
		latch_detection_mode = next_mode
		match next_mode:
			&"suspicious":
				if _play_latch_transition(&"heard_cannon_deploy"):
					return
			&"hidden":
				if _play_latch_transition(&"not_detected_cannon_retract"):
					return
			&"attack":
				if _play_latch_transition(&"alert_cannon_aim"):
					return

	if latch_transition_active:
		return

	_play_latch_animation(_get_latch_loop_animation())


func _get_latch_detection_mode() -> StringName:
	match state:
		State.DEAD:
			return &"dead"
		State.WINDUP, State.BURST, State.COMBAT, State.ALERT:
			return &"attack"
		State.SUSPICIOUS, State.SEARCH:
			return &"suspicious"
		State.STAGGER:
			return &"attack" if alerted else &"hidden"
		_:
			return &"hidden"


func _get_latch_loop_animation() -> StringName:
	match state:
		State.DEAD:
			return &"disabled_idle"
		State.STAGGER:
			return &"hurt_heavy" if alerted else &"hurt_light"
		State.WINDUP:
			return &"cannon_laser_lock"
		State.BURST:
			return &"cannon_fire"
		State.COMBAT:
			return &"alert_cannon_aim"
		State.ALERT:
			return &"alert_detected"
		State.SUSPICIOUS, State.SEARCH:
			return &"heard_patrol" if absf(velocity.x) > 4.0 else &"heard_idle_cannon_ready"
		State.PATROL, State.RETURN:
			return &"not_detected_patrol" if absf(velocity.x) > 4.0 else &"not_detected_idle"
		_:
			return &"idle"


func _play_latch_transition(animation_name: StringName) -> bool:
	if not _play_latch_animation(animation_name, true):
		return false
	latch_transition_active = true
	return true


func _play_latch_animation(animation_name: StringName, restart: bool = false) -> bool:
	if latch_sprite == null or latch_sprite.sprite_frames == null:
		return false
	if not latch_sprite.sprite_frames.has_animation(animation_name):
		return false
	if latch_sprite.animation != animation_name:
		latch_sprite.play(animation_name)
	elif restart:
		latch_sprite.stop()
		latch_sprite.play(animation_name)
	return true


func _on_latch_animation_finished() -> void:
	latch_transition_active = false
	_refresh_latch_sprite()


func _refresh_visuals() -> void:
	if not is_node_ready():
		return

	if state in [State.ALERT, State.COMBAT, State.WINDUP, State.BURST] and _has_valid_target():
		_sync_attack_facing(target.global_position)

	visual_root.scale.x = facing_direction

	match state:
		State.DEAD:
			visor.color = Color(0.20, 0.20, 0.22, 1.0)
		State.WINDUP, State.BURST, State.COMBAT:
			visor.color = VISOR_ATTACK_COLOR
		State.ALERT:
			visor.color = VISOR_ALERT_COLOR
		State.SUSPICIOUS, State.SEARCH:
			visor.color = VISOR_INVESTIGATE_COLOR
		State.STAGGER:
			visor.color = VISOR_ALERT_COLOR if alerted else VISOR_IDLE_COLOR
		_:
			visor.color = VISOR_IDLE_COLOR

	_refresh_latch_sprite()


func _sync_attack_facing(world_position: Vector2) -> void:
	var horizontal_delta := world_position.x - global_position.x
	if is_zero_approx(horizontal_delta):
		return
	facing_direction = signf(horizontal_delta)
	visual_root.scale.x = facing_direction
	muzzle.position = LATCH_PROJECTILE_SPAWN


func _refresh_health_label() -> void:
	if not is_node_ready():
		return

	if is_defeated:
		health_label.text = "LATCH-01\nDISABLED"
	else:
		health_label.text = "LATCH-01\nHP %02d / %02d" % [
			roundi(health_component.current_health),
			roundi(health_component.maximum_health),
		]
