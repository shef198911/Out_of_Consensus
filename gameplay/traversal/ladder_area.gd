class_name LadderArea
extends Area2D

const PLAYER_HALF_HEIGHT := 24.0
const ENTRY_PADDING := 28.0

@export_range(80.0, 800.0, 1.0) var ladder_height: float = 194.0:
	set(value):
		ladder_height = maxf(value, 80.0)
		if is_node_ready():
			_refresh_geometry()

@export_range(24.0, 96.0, 1.0) var ladder_width: float = 34.0:
	set(value):
		ladder_width = maxf(value, 24.0)
		if is_node_ready():
			_refresh_geometry()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group(&"ladder_area")
	_refresh_geometry()


func get_center_x() -> float:
	return global_position.x


func get_top_world_y() -> float:
	return global_position.y - ladder_height * 0.5


func get_bottom_world_y() -> float:
	return global_position.y + ladder_height * 0.5


func get_top_exit_y() -> float:
	return get_top_world_y() - PLAYER_HALF_HEIGHT


func get_bottom_exit_y() -> float:
	return get_bottom_world_y() - PLAYER_HALF_HEIGHT


func get_climb_min_y() -> float:
	return get_top_exit_y()


func get_climb_max_y() -> float:
	return get_bottom_exit_y()


func contains_player_position(world_position: Vector2, extra_padding: float = 0.0) -> bool:
	var horizontal_limit := ladder_width * 0.5 + ENTRY_PADDING + extra_padding
	var vertical_top := get_top_exit_y() - ENTRY_PADDING - extra_padding
	var vertical_bottom := get_bottom_exit_y() + ENTRY_PADDING + extra_padding
	return (
		absf(world_position.x - global_position.x) <= horizontal_limit
		and world_position.y >= vertical_top
		and world_position.y <= vertical_bottom
	)


func can_enter_from(world_position: Vector2, vertical_axis: float) -> bool:
	if not contains_player_position(world_position, 6.0):
		return false

	var near_top := world_position.y <= get_top_exit_y() + 18.0
	var near_bottom := world_position.y >= get_bottom_exit_y() - 18.0

	if near_top and vertical_axis < -0.25:
		return false
	if near_bottom and vertical_axis > 0.25:
		return false

	return true


func _refresh_geometry() -> void:
	if collision_shape == null:
		return

	var rectangle := collision_shape.shape as RectangleShape2D
	if rectangle == null:
		rectangle = RectangleShape2D.new()
		collision_shape.shape = rectangle

	rectangle.size = Vector2(
		ladder_width + ENTRY_PADDING * 2.0,
		ladder_height + ENTRY_PADDING * 2.0
	)
	queue_redraw()


func _draw() -> void:
	var half_height := ladder_height * 0.5
	var half_width := ladder_width * 0.5
	var rail_color := Color(0.34, 0.82, 0.96, 0.92)
	var rung_color := Color(0.58, 0.42, 1.0, 0.95)

	draw_line(
		Vector2(-half_width, -half_height),
		Vector2(-half_width, half_height),
		rail_color,
		4.0
	)
	draw_line(
		Vector2(half_width, -half_height),
		Vector2(half_width, half_height),
		rail_color,
		4.0
	)

	var rung_y := -half_height + 12.0
	while rung_y < half_height:
		draw_line(
			Vector2(-half_width, rung_y),
			Vector2(half_width, rung_y),
			rung_color,
			3.0
		)
		rung_y += 17.0
