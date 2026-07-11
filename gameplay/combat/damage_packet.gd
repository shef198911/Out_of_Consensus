class_name DamagePacket
extends RefCounted

enum DamageType {
    KINETIC,
    IMPULSE,
    THERMAL,
    EXPLOSIVE,
}

var amount: float = 0.0
var damage_type: DamageType = DamageType.KINETIC
var stagger: float = 0.0
var source: Node
var direction: Vector2 = Vector2.RIGHT

static func create(
    p_amount: float,
    p_damage_type: DamageType,
    p_stagger: float,
    p_source: Node,
    p_direction: Vector2
) -> DamagePacket:
    var packet := DamagePacket.new()
    packet.amount = p_amount
    packet.damage_type = p_damage_type
    packet.stagger = p_stagger
    packet.source = p_source
    packet.direction = p_direction.normalized()
    return packet
