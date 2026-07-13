extends Area2D

const ENEMY_COLLISION_LAYER := 4
const CONTACT_DAMAGE := 10.0
const CONTACT_COOLDOWN := 0.85
const CONTACT_KNOCKBACK_HORIZONTAL := 220.0
const CONTACT_KNOCKBACK_VERTICAL := -110.0

var player: PlayerController
var cooldown_by_body_id: Dictionary = {}


func _ready() -> void:
	player = get_parent() as PlayerController
	if player == null:
		set_physics_process(false)
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	if player == null or player.is_dead:
		return

	var active_ids: Dictionary = {}
	for body in get_overlapping_bodies():
		if not _is_enemy_body(body):
			continue

		var body_id := body.get_instance_id()
		active_ids[body_id] = true
		var remaining := maxf(float(cooldown_by_body_id.get(body_id, 0.0)) - delta, 0.0)
		cooldown_by_body_id[body_id] = remaining

		if remaining <= 0.0:
			_apply_contact_damage(body)

	for body_id in cooldown_by_body_id.keys():
		if not active_ids.has(body_id):
			cooldown_by_body_id.erase(body_id)


func _on_body_entered(body: Node) -> void:
	if not _is_enemy_body(body):
		return
	_apply_contact_damage(body)


func _on_body_exited(body: Node) -> void:
	if body == null:
		return
	cooldown_by_body_id.erase(body.get_instance_id())


func _is_enemy_body(body: Node) -> bool:
	if body == null or body == player:
		return false
	if not (body is CollisionObject2D):
		return false

	var collision_object := body as CollisionObject2D
	return (collision_object.collision_layer & ENEMY_COLLISION_LAYER) != 0


func _apply_contact_damage(enemy_body: Node) -> void:
	if player == null or player.is_dead or not (enemy_body is Node2D):
		return

	var enemy := enemy_body as Node2D
	var horizontal_delta := player.global_position.x - enemy.global_position.x
	var push_direction := signf(horizontal_delta)

	if is_zero_approx(push_direction):
		push_direction = -player.facing_direction
	if is_zero_approx(push_direction):
		push_direction = 1.0

	var packet := DamagePacket.create(
		CONTACT_DAMAGE,
		DamagePacket.DamageType.IMPULSE,
		0.0,
		enemy,
		Vector2(push_direction, 0.0),
		&"enemy_contact",
		DamagePacket.Faction.ENEMY
	)
	packet.knockback = Vector2(
		push_direction * CONTACT_KNOCKBACK_HORIZONTAL,
		CONTACT_KNOCKBACK_VERTICAL
	)
	packet.hit_position = player.global_position

	player.receive_damage(packet)
	cooldown_by_body_id[enemy.get_instance_id()] = CONTACT_COOLDOWN
