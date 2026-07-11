class_name HurtboxComponent
extends Area2D

@export var health_component_path: NodePath = NodePath("../HealthComponent")

var health_component: HealthComponent


func _ready() -> void:
	health_component = get_node_or_null(health_component_path) as HealthComponent
	if health_component == null:
		push_error("HurtboxComponent could not find HealthComponent at %s" % health_component_path)


func receive_damage(packet: DamagePacket) -> bool:
	if health_component == null:
		return false
	return health_component.apply_damage(packet)


func set_hurtbox_enabled(enabled: bool) -> void:
	set_deferred("monitorable", enabled)
	set_deferred("monitoring", enabled)
