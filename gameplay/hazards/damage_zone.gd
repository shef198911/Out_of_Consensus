class_name DamageZone
extends Area2D

@export var damage_amount: float = 12.0
@export var damage_interval: float = 0.80
@export var source_id: StringName = &"test_damage_pad"
@export var knockback_strength: Vector2 = Vector2(170.0, -130.0)

var overlap_timers: Dictionary = {}


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _physics_process(delta: float) -> void:
	for hurtbox_variant in overlap_timers.keys():
		var hurtbox := hurtbox_variant as Area2D
		if not is_instance_valid(hurtbox):
			overlap_timers.erase(hurtbox_variant)
			continue

		var timer := maxf(float(overlap_timers[hurtbox_variant]) - delta, 0.0)
		overlap_timers[hurtbox_variant] = timer
		if timer <= 0.0:
			_apply_damage(hurtbox)
			overlap_timers[hurtbox_variant] = damage_interval


func _on_area_entered(area: Area2D) -> void:
	if not area.has_method("receive_damage"):
		return
	overlap_timers[area] = 0.0


func _on_area_exited(area: Area2D) -> void:
	overlap_timers.erase(area)


func _apply_damage(hurtbox: Area2D) -> void:
	var horizontal_sign := signf(hurtbox.global_position.x - global_position.x)
	if is_zero_approx(horizontal_sign):
		horizontal_sign = 1.0

	var packet := DamagePacket.create(
		damage_amount,
		DamagePacket.DamageType.HAZARD,
		0.0,
		self,
		Vector2(horizontal_sign, -0.25).normalized(),
		source_id,
		DamagePacket.Faction.NEUTRAL
	)
	packet.knockback = Vector2(knockback_strength.x * horizontal_sign, knockback_strength.y)
	packet.hit_position = hurtbox.global_position
	hurtbox.call("receive_damage", packet)
