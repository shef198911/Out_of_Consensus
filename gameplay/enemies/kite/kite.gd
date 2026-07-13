class_name KiteScout
extends CharacterBody2D

signal defeated(enemy: KiteScout)
signal alert_started(enemy: KiteScout)
signal alarm_requested(enemy: KiteScout)

enum State {
	DORMANT,
	HOVER,
	ALERT,
	WINDUP,
	RECOVER,
	RETREAT,
	STAGGER,
	DEAD,
}

const PROJECTILE_SCENE := preload("res://gameplay/enemies/kite/kite_projectile.tscn")
const IMPACT_DECAY_DELAY := 1.20
const IMPACT_DECAY_RATE := 20.0
const STAGGER_DURATION := 0.50
const ALERT_DELAY := 0.16
const AWARENESS_GRACE_DURATION := 0.65
const LOST_TARGET_DURATION := 1.40
const DEATH_FALL_DURATION := 0.35
const DEATH_FLASH_INTERVAL := 0.07
const BODY_NORMAL_COLOR := Color(0.22, 0.19, 0.37, 1.0)
const BODY_HIT_COLOR := Color(0.98, 0.90, 0.72, 1.0)
const SENSOR_IDLE_COLOR := Color(0.31, 0.91, 0.85, 1.0)
const SENSOR_ALERT_COLOR := Color(1.0, 0.67, 0.24, 1.0)
const SENSOR_ATTACK_COLOR := Color(1.0, 0.25, 0.58, 1.0)

@export var maximum_health: float = 35.0
@export var impact_threshold: float = 20.0
@export var movement_speed: float = 115.0
@export var vision_range: float = 500.0
@export var attack_windup: float = 0.48
@export var attack_cooldown_duration: float = 1.30
@export var horizontal_roam_half_width: float = 300.0
@export var vertical_roam_half_height: float = 90.0
@export var preferred_horizontal_distance: float = 285.0
@export var minimum_horizontal_gap: float = 105.0
@export var retreat_distance: float = 100.0
@export var starts_facing_direction: float = -1.0
@export var alarm_enabled: bool = false

var state: State = State.DORMANT
var target: PlayerController
var projectile_container: Node2D
var home_position: Vector2
var facing_direction: float = -1.0
var combat_active: bool = false
var is_defeated: bool = false
var alerted: bool = false
var retreat_performed: bool = false
var retreat_target: Vector2 = Vector2.ZERO
var last_seen_position: Vector2 = Vector2.ZERO
var awareness_grace_timer: float = 0.0
var alert_timer: float = 0.0
var lost_target_timer: float = 0.0
var windup_timer: float = 0.0
var attack_cooldown: float = 0.0
var stagger_timer: float = 0.0
var impact_amount: float = 0.0
var impact_decay_delay: float = 0.0
var damage_flash_timer: float = 0.0
var hover_time: float = 0.0
var death_sequence_active: bool = false
var death_sequence_timer: float = 0.0
var death_flash_timer: float = 0.0
var death_fall_speed: float = 40.0

@onready var visual_root: Node2D = %VisualRoot
@onready var body_visual: Polygon2D = %BodyVisual
@onready var sensor: Polygon2D = %Sensor
@onready var aim_line: Line2D = %AimLine
@onready var body_collision: CollisionShape2D = %BodyCollision
@onready var hurtbox: HurtboxComponent = %Hurtbox
@onready var health_component: HealthComponent = %HealthComponent
@onready var muzzle: Marker2D = %Muzzle
@onready var health_label: Label = %HealthLabel


func _ready() -> void:
	home_position = global_position
	facing_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	health_component.maximum_health = maximum_health
	health_component.restore_full()
	health_component.damage_received.connect(_on_damage_received)
	health_component.health_changed.connect(_on_health_changed)
	health_component.died.connect(_on_died)
	set_combat_active(false)
	_refresh_visuals()
	_refresh_health_label()


func _physics_process(delta: float) -> void:
	if not combat_active or is_defeated:
		return

	hover_time += delta
	_update_timers(delta)

	if state == State.STAGGER:
		velocity = velocity.move_toward(Vector2.ZERO, movement_speed * 8.0 * delta)
		move_and_slide()
		_clamp_to_roam_bounds()
		if stagger_timer <= 0.0:
			state = State.RECOVER if alerted else State.HOVER
		_refresh_visuals()
		return

	if target == null or not is_instance_valid(target) or target.is_dead:
		velocity = velocity.move_toward(Vector2.ZERO, movement_speed * 5.0 * delta)
		move_and_slide()
		_clamp_to_roam_bounds()
		return

	var can_see_target: bool = _can_see_target()
	if awareness_grace_timer <= 0.0 and not alerted and can_see_target:
		_begin_alert()

	if alerted:
		_update_alerted_behavior(delta, can_see_target)
	else:
		_update_idle_hover(delta)

	move_and_slide()
	_clamp_to_roam_bounds()
	_refresh_visuals()


func _process(delta: float) -> void:
	if is_defeated:
		if death_sequence_active:
			_update_death_sequence(delta)
		return

	if damage_flash_timer > 0.0:
		damage_flash_timer = maxf(damage_flash_timer - delta, 0.0)
		body_visual.color = BODY_HIT_COLOR if damage_flash_timer > 0.0 else BODY_NORMAL_COLOR

	if state == State.WINDUP and target != null and is_instance_valid(target):
		_update_aim_line()
	else:
		aim_line.visible = false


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
		state = State.HOVER
		awareness_grace_timer = AWARENESS_GRACE_DURATION
	else:
		velocity = Vector2.ZERO
		aim_line.visible = false
		if not is_defeated:
			state = State.DORMANT
	_refresh_visuals()


func reset_enemy() -> void:
	is_defeated = false
	alerted = false
	retreat_performed = false
	state = State.DORMANT
	global_position = home_position
	velocity = Vector2.ZERO
	facing_direction = 1.0 if starts_facing_direction >= 0.0 else -1.0
	retreat_target = home_position
	last_seen_position = home_position
	awareness_grace_timer = 0.0
	alert_timer = 0.0
	lost_target_timer = 0.0
	windup_timer = 0.0
	attack_cooldown = 0.0
	stagger_timer = 0.0
	impact_amount = 0.0
	impact_decay_delay = 0.0
	damage_flash_timer = 0.0
	hover_time = 0.0
	death_sequence_active = false
	death_sequence_timer = 0.0
	death_flash_timer = 0.0
	death_fall_speed = 40.0
	visible = true
	visual_root.visible = true
	visual_root.rotation = 0.0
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


func _update_timers(delta: float) -> void:
	awareness_grace_timer = maxf(awareness_grace_timer - delta, 0.0)
	alert_timer = maxf(alert_timer - delta, 0.0)
	windup_timer = maxf(windup_timer - delta, 0.0)
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	stagger_timer = maxf(stagger_timer - delta, 0.0)

	if impact_decay_delay > 0.0:
		impact_decay_delay = maxf(impact_decay_delay - delta, 0.0)
	elif impact_amount > 0.0:
		impact_amount = maxf(impact_amount - IMPACT_DECAY_RATE * delta, 0.0)


func _update_idle_hover(delta: float) -> void:
	state = State.HOVER
	var hover_target := home_position + Vector2(0.0, sin(hover_time * 2.6) * 8.0)
	velocity = global_position.direction_to(hover_target) * minf(
		movement_speed * 0.35, global_position.distance_to(hover_target) / maxf(delta, 0.001)
	)


func _update_alerted_behavior(delta: float, can_see_target: bool) -> void:
	if can_see_target:
		last_seen_position = target.global_position
		lost_target_timer = LOST_TARGET_DURATION
	else:
		lost_target_timer = maxf(lost_target_timer - delta, 0.0)
		if lost_target_timer <= 0.0 and state != State.WINDUP:
			alerted = false
			state = State.HOVER
			aim_line.visible = false
			return

	if state == State.ALERT:
		velocity = Vector2.ZERO
		_face_target()
		if alert_timer <= 0.0:
			state = State.RECOVER
		return

	if state == State.WINDUP:
		velocity = Vector2.ZERO
		_face_target()
		if windup_timer <= 0.0:
			_fire_projectile()
			state = State.RECOVER
			attack_cooldown = attack_cooldown_duration
			aim_line.visible = false
		return

	if state == State.RETREAT:
		var retreat_delta: Vector2 = retreat_target - global_position
		if retreat_delta.length() <= 8.0:
			velocity = Vector2.ZERO
			state = State.RECOVER
		else:
			velocity = retreat_delta.normalized() * movement_speed * 1.25
		return

	_update_combat_position(delta)
	if can_see_target and attack_cooldown <= 0.0:
		_begin_windup()


func _update_combat_position(delta: float) -> void:
	state = State.RECOVER
	var to_target: Vector2 = target.global_position - global_position
	var horizontal_distance: float = absf(to_target.x)
	var horizontal_direction: float = signf(to_target.x)
	if is_zero_approx(horizontal_direction):
		horizontal_direction = -facing_direction

	var desired_velocity_x: float = 0.0
	if horizontal_distance < minimum_horizontal_gap:
		desired_velocity_x = -horizontal_direction * movement_speed
	elif horizontal_distance < preferred_horizontal_distance - 45.0:
		desired_velocity_x = -horizontal_direction * movement_speed * 0.75
	elif horizontal_distance > preferred_horizontal_distance + 65.0:
		desired_velocity_x = horizontal_direction * movement_speed * 0.85

	var desired_y: float = clampf(
		target.global_position.y - 145.0,
		home_position.y - vertical_roam_half_height,
		home_position.y + vertical_roam_half_height
	)
	var desired_velocity_y: float = clampf(
		(desired_y - global_position.y) * 2.8,
		-movement_speed * 0.70,
		movement_speed * 0.70
	)
	velocity.x = move_toward(velocity.x, desired_velocity_x, movement_speed * 5.0 * delta)
	velocity.y = move_toward(velocity.y, desired_velocity_y, movement_speed * 5.0 * delta)
	_face_target()


func _begin_alert() -> void:
	alerted = true
	state = State.ALERT
	alert_timer = ALERT_DELAY
	last_seen_position = target.global_position
	lost_target_timer = LOST_TARGET_DURATION
	velocity = Vector2.ZERO
	_face_target()
	alert_started.emit(self)


func _begin_windup() -> void:
	state = State.WINDUP
	windup_timer = attack_windup
	velocity = Vector2.ZERO
	_face_target()
	aim_line.visible = true
	_update_aim_line()


func _fire_projectile() -> void:
	if projectile_container == null or not is_instance_valid(projectile_container):
		return
	if target == null or not is_instance_valid(target) or target.is_dead:
		return
	var projectile := PROJECTILE_SCENE.instantiate() as KiteProjectile
	if projectile == null:
		return
	projectile_container.add_child(projectile)
	projectile.global_position = muzzle.global_position
	var target_position: Vector2 = target.global_position + Vector2(0.0, -8.0)
	projectile.setup((target_position - muzzle.global_position).normalized(), self)


func _update_aim_line() -> void:
	if target == null or not is_instance_valid(target):
		aim_line.visible = false
		return
	aim_line.points = PackedVector2Array(
		[
			to_local(muzzle.global_position),
			to_local(target.global_position + Vector2(0.0, -8.0)),
		]
	)


func _can_see_target() -> bool:
	if target == null or not is_instance_valid(target) or target.is_dead:
		return false
	if global_position.distance_to(target.global_position) > vision_range:
		return false
	var query := PhysicsRayQueryParameters2D.create(
		muzzle.global_position,
		target.global_position + Vector2(0.0, -8.0),
		(1 << 0) | (1 << 12)
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _face_target() -> void:
	var horizontal_delta: float = target.global_position.x - global_position.x
	if not is_zero_approx(horizontal_delta):
		facing_direction = signf(horizontal_delta)


func _clamp_to_roam_bounds() -> void:
	global_position.x = clampf(
		global_position.x,
		home_position.x - horizontal_roam_half_width,
		home_position.x + horizontal_roam_half_width
	)
	global_position.y = clampf(
		global_position.y,
		home_position.y - vertical_roam_half_height,
		home_position.y + vertical_roam_half_height
	)


func _on_damage_received(packet: DamagePacket, _final_amount: float) -> void:
	if is_defeated:
		return
	damage_flash_timer = 0.10
	body_visual.color = BODY_HIT_COLOR
	impact_amount += packet.stagger
	impact_decay_delay = IMPACT_DECAY_DELAY
	if not alerted:
		_begin_alert()
	if (
		not retreat_performed
		and health_component.get_health_ratio() <= 0.50
		and health_component.current_health > 0.0
	):
		_begin_half_health_retreat()
	elif impact_amount >= impact_threshold and health_component.current_health > 0.0:
		impact_amount = 0.0
		state = State.STAGGER
		stagger_timer = STAGGER_DURATION
		windup_timer = 0.0
		velocity = Vector2.ZERO
		aim_line.visible = false
	_refresh_health_label()


func _begin_half_health_retreat() -> void:
	retreat_performed = true
	var away_direction: float = signf(global_position.x - target.global_position.x)
	if is_zero_approx(away_direction):
		away_direction = -facing_direction
	retreat_target = Vector2(
		clampf(
			global_position.x + away_direction * retreat_distance,
			home_position.x - horizontal_roam_half_width,
			home_position.x + horizontal_roam_half_width
		),
		clampf(
			global_position.y - 20.0,
			home_position.y - vertical_roam_half_height,
			home_position.y + vertical_roam_half_height
		)
	)
	state = State.RETREAT
	windup_timer = 0.0
	aim_line.visible = false


func _on_health_changed(_current_health: float, _maximum_health_value: float) -> void:
	_refresh_health_label()


func _on_died(_packet: DamagePacket) -> void:
	if is_defeated:
		return
	is_defeated = true
	combat_active = false
	alerted = false
	state = State.DEAD
	velocity = Vector2.ZERO
	body_collision.set_deferred("disabled", true)
	hurtbox.set_hurtbox_enabled(false)
	health_label.visible = false
	aim_line.visible = false
	visual_root.visible = true
	visible = true
	death_sequence_active = true
	death_sequence_timer = DEATH_FALL_DURATION
	death_flash_timer = DEATH_FLASH_INTERVAL
	death_fall_speed = 40.0


func _update_death_sequence(delta: float) -> void:
	death_sequence_timer = maxf(death_sequence_timer - delta, 0.0)
	death_flash_timer = maxf(death_flash_timer - delta, 0.0)
	death_fall_speed += 720.0 * delta
	global_position.y += death_fall_speed * delta
	visual_root.rotation += 5.5 * delta

	if death_sequence_timer <= 0.0:
		death_sequence_active = false
		visual_root.visible = false
		visible = false
		defeated.emit(self)
		return

	if death_flash_timer <= 0.0:
		visual_root.visible = not visual_root.visible
		death_flash_timer = DEATH_FLASH_INTERVAL


func _refresh_visuals() -> void:
	if not is_node_ready():
		return
	visual_root.scale.x = facing_direction
	if state == State.DEAD:
		sensor.color = Color(0.18, 0.18, 0.22, 1.0)
	elif state == State.WINDUP:
		sensor.color = SENSOR_ATTACK_COLOR
	elif alerted:
		sensor.color = SENSOR_ALERT_COLOR
	else:
		sensor.color = SENSOR_IDLE_COLOR


func _refresh_health_label() -> void:
	if not is_node_ready():
		return
	if is_defeated:
		health_label.text = "KITE\nDISABLED"
	else:
		health_label.text = "KITE\nHP %02d / %02d" % [
			roundi(health_component.current_health),
			roundi(health_component.maximum_health),
		]
