class_name DamagePacket
extends RefCounted

enum DamageType {
	KINETIC,
	IMPULSE,
	THERMAL,
	EXPLOSIVE,
	ENERGY,
	HAZARD,
}

enum Faction {
	PLAYER,
	ENEMY,
	NEUTRAL,
}

var amount: float = 0.0
var damage_type: DamageType = DamageType.KINETIC
var stagger: float = 0.0
var source: Node
var source_id: StringName = &"unknown"
var direction: Vector2 = Vector2.RIGHT
var knockback: Vector2 = Vector2.ZERO
var weakpoint_multiplier: float = 1.0
var ignores_invulnerability: bool = false
var is_heavy: bool = false
var owner_faction: Faction = Faction.NEUTRAL
var hit_position: Vector2 = Vector2.ZERO


static func create(
	p_amount: float,
	p_damage_type: DamageType,
	p_stagger: float,
	p_source: Node,
	p_direction: Vector2,
	p_source_id: StringName = &"unknown",
	p_owner_faction: Faction = Faction.NEUTRAL
) -> DamagePacket:
	var packet := DamagePacket.new()
	packet.amount = maxf(p_amount, 0.0)
	packet.damage_type = p_damage_type
	packet.stagger = maxf(p_stagger, 0.0)
	packet.source = p_source
	packet.source_id = p_source_id
	packet.direction = p_direction.normalized() if not p_direction.is_zero_approx() else Vector2.RIGHT
	packet.owner_faction = p_owner_faction
	return packet
