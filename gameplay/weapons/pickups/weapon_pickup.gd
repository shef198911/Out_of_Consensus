class_name WeaponPickup
extends Area2D

signal collected(pickup: WeaponPickup, weapon_id: StringName)

@export var weapon_id: StringName = &"vektor_12"
@export var display_name: String = "Vektor-12"

var is_available: bool = false
var is_collected: bool = false

@onready var pickup_label: Label = %PickupLabel
@onready var glow: Polygon2D = %Glow


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	pickup_label.text = display_name.to_upper()
	set_available(false)


func _process(delta: float) -> void:
	if not is_available or is_collected:
		return
	rotation = sin(Time.get_ticks_msec() * 0.0025) * 0.04
	glow.rotation -= delta * 0.75


func set_available(enabled: bool) -> void:
	is_available = enabled and not is_collected
	visible = is_available
	set_deferred("monitoring", is_available)
	if is_available:
		call_deferred("_collect_overlapping_player")


func mark_collected() -> void:
	if is_collected:
		return
	is_collected = true
	is_available = false
	visible = false
	set_deferred("monitoring", false)


func reset_pickup() -> void:
	is_collected = false
	set_available(false)


func _collect_overlapping_player() -> void:
	if not is_available or is_collected:
		return
	for body in get_overlapping_bodies():
		if body is PlayerController:
			_collect(body as PlayerController)
			return


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerController:
		_collect(body as PlayerController)


func _collect(_player: PlayerController) -> void:
	if not is_available or is_collected:
		return
	mark_collected()
	collected.emit(self, weapon_id)
