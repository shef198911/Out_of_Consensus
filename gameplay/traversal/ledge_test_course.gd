extends Node2D

@export var moving_distance: float = 62.0
@export var moving_speed: float = 1.10

var movement_time: float = 0.0
var moving_origin: Vector2

@onready var moving_platform: AnimatableBody2D = $MovingPlatform


func _ready() -> void:
	moving_origin = moving_platform.position


func _physics_process(delta: float) -> void:
	movement_time += delta
	moving_platform.position = moving_origin + Vector2(
		sin(movement_time * moving_speed) * moving_distance,
		sin(movement_time * moving_speed * 0.5) * 7.0
	)
