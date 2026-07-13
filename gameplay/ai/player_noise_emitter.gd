extends Node

const RELAY_9_NOISE_RADIUS := 420.0
const VEKTOR_12_NOISE_RADIUS := 560.0
const HARD_LANDING_MIN_SPEED := 620.0
const HARD_LANDING_NOISE_RADIUS := 320.0

var player: PlayerController
var weapon_controller: WeaponController
var was_on_floor: bool = false
var previous_vertical_speed: float = 0.0


func _ready() -> void:
	player = get_parent() as PlayerController
	if player == null:
		set_physics_process(false)
		return

	was_on_floor = player.is_on_floor()
	previous_vertical_speed = player.velocity.y

	# PlayerNoiseEmitter is a child of Player. Its _ready() can run before
	# PlayerController's @onready WeaponController reference is initialized.
	# Resolve the already existing child node directly on the next frame.
	call_deferred("_connect_weapon_noise_signal")


func _connect_weapon_noise_signal() -> void:
	if player == null or not is_instance_valid(player):
		return

	weapon_controller = player.get_node_or_null("WeaponController") as WeaponController
	if weapon_controller == null:
		push_error("PlayerNoiseEmitter: WeaponController node was not found.")
		return

	if not weapon_controller.shot_fired.is_connected(_on_shot_fired):
		weapon_controller.shot_fired.connect(_on_shot_fired)


func _physics_process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	var on_floor := player.is_on_floor()
	if (
		not was_on_floor
		and on_floor
		and previous_vertical_speed >= HARD_LANDING_MIN_SPEED
		and not player.is_dead
	):
		_emit_noise(player.global_position, HARD_LANDING_NOISE_RADIUS)

	was_on_floor = on_floor
	previous_vertical_speed = player.velocity.y


func _on_shot_fired() -> void:
	if (
		player == null
		or weapon_controller == null
		or not is_instance_valid(weapon_controller)
		or player.is_dead
	):
		return

	var noise_radius := RELAY_9_NOISE_RADIUS
	if weapon_controller.get_active_weapon_id() == &"vektor_12":
		noise_radius = VEKTOR_12_NOISE_RADIUS

	_emit_noise(weapon_controller.global_position, noise_radius)


func _emit_noise(world_position: Vector2, noise_radius: float) -> void:
	get_tree().call_group(
		&"combat_noise_listener",
		&"receive_combat_noise",
		world_position,
		noise_radius,
		player
	)
