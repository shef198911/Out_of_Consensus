class_name WeaponDefinition
extends Resource

@export_category("Identity")
@export var weapon_id: StringName = &"relay_9"
@export var display_name: String = "Relay-9"
@export var damage_type: DamagePacket.DamageType = DamagePacket.DamageType.KINETIC

@export_category("Damage")
@export var damage: float = 18.0
@export var stagger: float = 4.0
@export var weakpoint_multiplier: float = 1.5

@export_category("Fire")
@export var fire_rate: float = 4.0
@export var magazine_size: int = 12
@export var reload_time: float = 1.10
@export var projectile_speed: float = 1450.0
@export var projectile_range: float = 800.0
@export var ground_spread_degrees: float = 0.0
@export var air_spread_degrees: float = 1.5

@export_category("Aiming")
@export var minimum_aim_distance: float = 48.0
@export var mouse_crosshair_min_distance: float = 72.0
@export var gamepad_aim_deadzone: float = 0.20
@export var gamepad_response_curve: float = 0.85
@export var gamepad_aim_response: float = 42.0
@export var gamepad_crosshair_distance: float = 160.0
