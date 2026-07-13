class_name LedgeAnchor
extends Node2D

@export_enum("LEFT:-1", "RIGHT:1") var hang_side: int = -1:
	set(value):
		hang_side = -1 if value < 0 else 1
		queue_redraw()

@export var enabled: bool = true
@export var allow_pull_up: bool = true
@export_range(12.0, 36.0, 1.0) var horizontal_hang_offset: float = 18.0
@export_range(18.0, 38.0, 1.0) var vertical_hang_offset: float = 25.0
@export_range(20.0, 40.0, 1.0) var stand_inside_offset: float = 27.0
@export_range(22.0, 34.0, 1.0) var stand_vertical_offset: float = 26.0


func _ready() -> void:
	add_to_group(&"ledge_anchor")
	queue_redraw()


func get_hang_side() -> float:
	return -1.0 if hang_side < 0 else 1.0


func get_approach_direction() -> float:
	return -get_hang_side()


func get_edge_position() -> Vector2:
	return global_position


func get_hang_position() -> Vector2:
	return global_position + Vector2(
		get_hang_side() * horizontal_hang_offset,
		vertical_hang_offset
	)


func get_stand_position() -> Vector2:
	return global_position + Vector2(
		-get_hang_side() * stand_inside_offset,
		-stand_vertical_offset
	)


func get_support_body() -> CollisionObject2D:
	var current := get_parent()
	while current != null:
		if current is CollisionObject2D:
			return current as CollisionObject2D
		current = current.get_parent()
	return null


func _draw() -> void:
	if not enabled:
		return

	var side := get_hang_side()
	var marker_color := Color(0.48, 1.0, 0.88, 0.95)
	var warning_color := Color(0.69, 0.48, 1.0, 0.95)

	draw_line(Vector2.ZERO, Vector2(side * 12.0, 0.0), marker_color, 3.0)
	draw_line(
		Vector2(side * 12.0, 0.0),
		Vector2(side * 12.0, 9.0),
		marker_color,
		3.0
	)
	draw_circle(Vector2(side * 12.0, 9.0), 3.0, warning_color)
