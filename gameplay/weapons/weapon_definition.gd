class_name WeaponDefinition
extends Resource

enum AmmoType {
	INFINITE,
	LIGHT,
	SHELLS,
	ENERGY,
	HEAVY,
	HEAT,
}

@export_category("Identity")
@export var weapon_id: StringName = &"relay_9"
@export var display_name: String = "Relay-9"
@export var damage_type: DamagePacket.DamageType = DamagePacket.DamageType.KINETIC

@export_category("Damage")
@export var damage: float = 18.0
@export var stagger: float = 4.0
@export var weakpoint_multiplier: float = 1.5

@export_category("Fire")
@export var automatic_fire: bool = false
@export var fire_rate: float = 4.0
@export var magazine_size: int = 12
@export var reload_time: float = 1.10
@export var projectile_speed: float = 1450.0
@export var projectile_range: float = 800.0
@export var ground_spread_degrees: float = 0.0
@export var air_spread_degrees: float = 1.5
@export var sustained_spread_max_degrees: float = 0.0
@export var sustained_spread_ramp_time: float = 0.0
@export var spread_recovery_time: float = 0.0
@export_range(0.1, 1.0, 0.01) var movement_multiplier_while_firing: float = 1.0

@export_category("Ammo")
@export var ammo_type: AmmoType = AmmoType.INFINITE
@export var starting_reserve_ammo: int = 0
@export var maximum_reserve_ammo: int = 0

@export_category("Aiming")
@export var minimum_aim_distance: float = 48.0
@export var gamepad_aim_deadzone: float = 0.20
@export var gamepad_response_curve: float = 0.85
@export var gamepad_aim_response: float = 42.0

@export_category("Blockout Visual")
@export var weapon_length: float = 24.0
@export var weapon_width: float = 4.0
@export var weapon_color: Color = Color(0.2863, 0.9216, 0.8588, 1.0)
@export var muzzle_flash_color: Color = Color(0.9686, 0.851, 0.349, 1.0)


func uses_infinite_reserve() -> bool:
	return ammo_type == AmmoType.INFINITE


func get_initial_reserve() -> int:
	if uses_infinite_reserve():
		return -1
	return clampi(starting_reserve_ammo, 0, maximum_reserve_ammo)
