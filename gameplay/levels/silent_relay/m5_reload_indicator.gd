extends Node2D

const BAR_WIDTH := 38.0
const BAR_HEIGHT := 5.0
const BORDER_SIZE := 1.0
const BACKGROUND_COLOR := Color(0.02, 0.03, 0.05, 0.92)
const BORDER_COLOR := Color(0.42, 0.48, 0.60, 0.95)
const FILL_COLOR := Color(0.37, 0.92, 0.87, 1.0)

var weapon: Node
var reload_progress := 0.0


func configure(p_weapon: Node) -> void:
	weapon = p_weapon


func _ready() -> void:
	name = "M5042ReloadIndicator"
	position = Vector2(0.0, -58.0)
	z_index = 120
	visible = false
	set_process(true)


func _process(_delta: float) -> void:
	if weapon == null or not is_instance_valid(weapon):
		visible = false
		return
	if not weapon.has_method(&"get_debug_snapshot"):
		visible = false
		return

	var snapshot := weapon.call(&"get_debug_snapshot") as Dictionary
	var reloading := bool(snapshot.get("reloading", false))
	var parent_node := get_parent()
	var player_dead := parent_node != null and bool(parent_node.get("is_dead"))
	visible = reloading and not player_dead
	if not visible:
		return

	reload_progress = clampf(float(snapshot.get("reload_progress", 0.0)), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var outer_rect := Rect2(
		Vector2(-BAR_WIDTH * 0.5, -BAR_HEIGHT * 0.5),
		Vector2(BAR_WIDTH, BAR_HEIGHT)
	)
	draw_rect(outer_rect, BACKGROUND_COLOR, true)
	draw_rect(outer_rect, BORDER_COLOR, false, BORDER_SIZE)

	var inner_width := maxf((BAR_WIDTH - BORDER_SIZE * 4.0) * reload_progress, 0.0)
	if inner_width <= 0.0:
		return
	var inner_rect := Rect2(
		Vector2(
			-BAR_WIDTH * 0.5 + BORDER_SIZE * 2.0,
			-BAR_HEIGHT * 0.5 + BORDER_SIZE * 2.0
		),
		Vector2(inner_width, maxf(BAR_HEIGHT - BORDER_SIZE * 4.0, 1.0))
	)
	draw_rect(inner_rect, FILL_COLOR, true)
