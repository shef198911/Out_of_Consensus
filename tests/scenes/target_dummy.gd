class_name TargetDummy
extends StaticBody2D

signal damaged(current_health: float, maximum_health: float)
signal disabled
signal restored

@export var maximum_health: float = 72.0
@export var restore_delay: float = 1.25

var current_health: float = 0.0
var restore_timer: float = 0.0
var flash_timer: float = 0.0
var is_disabled: bool = false

@onready var body_visual: Polygon2D = %BodyVisual
@onready var core_visual: Polygon2D = %CoreVisual
@onready var health_label: Label = %HealthLabel

func _ready() -> void:
    restore_now()

func _process(delta: float) -> void:
    flash_timer = maxf(flash_timer - delta, 0.0)
    if not is_disabled:
        body_visual.modulate = (
            Color(1.45, 1.45, 1.45, 1.0)
            if flash_timer > 0.0
            else Color.WHITE
        )

    if not is_disabled:
        return

    restore_timer = maxf(restore_timer - delta, 0.0)
    health_label.text = "DOWN %.1f" % restore_timer
    if restore_timer <= 0.0:
        restore_now()

func receive_damage(packet: DamagePacket) -> void:
    if is_disabled:
        return

    current_health = maxf(current_health - packet.amount, 0.0)
    flash_timer = 0.08
    _refresh_label()
    damaged.emit(current_health, maximum_health)

    if current_health <= 0.0:
        is_disabled = true
        restore_timer = restore_delay
        collision_layer = 0
        body_visual.modulate = Color(0.35, 0.35, 0.45, 1.0)
        core_visual.modulate = Color(0.22, 0.24, 0.30, 1.0)
        disabled.emit()

func restore_now() -> void:
    current_health = maximum_health
    restore_timer = 0.0
    flash_timer = 0.0
    is_disabled = false
    collision_layer = 4
    body_visual.modulate = Color.WHITE
    core_visual.modulate = Color.WHITE
    _refresh_label()
    restored.emit()

func _refresh_label() -> void:
    health_label.text = "%d / %d" % [
        roundi(current_health),
        roundi(maximum_health),
    ]
