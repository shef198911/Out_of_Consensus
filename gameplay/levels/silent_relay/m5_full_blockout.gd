class_name SilentRelayM502Blockout
extends Node2D

const LADDER_SCENE := preload("res://gameplay/traversal/ladder_area.tscn")
const LEDGE_ANCHOR_SCENE := preload("res://gameplay/traversal/ledge_anchor.tscn")

const ROUTE_SPAWN := Vector2(-5120.0, 612.0)
const WORLD_LAYER := 1
const ROUTE_LEFT := -5500.0
const ROUTE_RIGHT := 4550.0
const ROUTE_TOP := -120.0
const ROUTE_BOTTOM := 1900.0

const COLOR_LANDING := Color(0.15, 0.28, 0.36, 1.0)
const COLOR_HUB := Color(0.17, 0.24, 0.38, 1.0)
const COLOR_A := Color(0.15, 0.34, 0.39, 1.0)
const COLOR_B := Color(0.24, 0.23, 0.39, 1.0)
const COLOR_C := Color(0.30, 0.23, 0.42, 1.0)
const COLOR_D := Color(0.19, 0.30, 0.42, 1.0)
const COLOR_CHAMBER := Color(0.22, 0.20, 0.34, 1.0)
const COLOR_TOP := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_PURPLE := Color(0.60, 0.42, 1.0, 1.0)
const COLOR_LOCKED := Color(1.0, 0.67, 0.26, 1.0)


func _ready() -> void:
	name = "M502FullBlockout"
	_build_route()


func get_spawn_position() -> Vector2:
	return to_global(ROUTE_SPAWN)


func get_route_bounds() -> Rect2:
	return Rect2(
		to_global(Vector2(ROUTE_LEFT, ROUTE_TOP)),
		Vector2(ROUTE_RIGHT - ROUTE_LEFT, ROUTE_BOTTOM - ROUTE_TOP)
	)


func _build_route() -> void:
	_build_landing_pad()
	_build_central_hub()
	_build_branch_a()
	_build_branch_b()
	_build_branch_c()
	_build_branch_d()
	_build_return_shortcut()
	_build_relay_chamber()
	_build_safety_floor()
	_build_section_markers()


func _build_landing_pad() -> void:
	_add_block(
		"LandingPadFloor",
		Vector2(-4400.0, 700.0),
		Vector2(2200.0, 100.0),
		COLOR_LANDING
	)
	_add_block(
		"LandingApproach01",
		Vector2(-3150.0, 700.0),
		Vector2(440.0, 100.0),
		COLOR_LANDING,
		true,
		true
	)
	_add_block(
		"LandingApproach02",
		Vector2(-2550.0, 700.0),
		Vector2(520.0, 100.0),
		COLOR_LANDING,
		true,
		true
	)
	_add_block(
		"LandingApproach03",
		Vector2(-1870.0, 700.0),
		Vector2(620.0, 100.0),
		COLOR_LANDING,
		true,
		true
	)
	_add_block(
		"LandingApproach04",
		Vector2(-1190.0, 700.0),
		Vector2(560.0, 100.0),
		COLOR_LANDING,
		true,
		true
	)

	_add_block(
		"LandingUpperDeck01",
		Vector2(-4300.0, 470.0),
		Vector2(520.0, 34.0),
		COLOR_LANDING,
		true,
		true
	)
	_add_block(
		"LandingUpperDeck02",
		Vector2(-3570.0, 390.0),
		Vector2(500.0, 34.0),
		COLOR_LANDING,
		true,
		true
	)
	_add_block(
		"LandingUpperDeck03",
		Vector2(-2860.0, 470.0),
		Vector2(500.0, 34.0),
		COLOR_LANDING,
		true,
		true
	)


func _build_central_hub() -> void:
	_add_block(
		"CentralHubFloor",
		Vector2(0.0, 700.0),
		Vector2(1900.0, 100.0),
		COLOR_HUB
	)
	_add_block(
		"CentralHubLeftTower",
		Vector2(-930.0, 470.0),
		Vector2(180.0, 460.0),
		COLOR_HUB,
		true,
		false
	)
	_add_block(
		"CentralHubRightTower",
		Vector2(930.0, 470.0),
		Vector2(180.0, 460.0),
		COLOR_HUB,
		false,
		true
	)
	_add_block(
		"CentralHubUpperBridge",
		Vector2(0.0, 250.0),
		Vector2(1680.0, 44.0),
		COLOR_HUB,
		true,
		true
	)
	_add_block(
		"CentralHubLowerBridge",
		Vector2(0.0, 1050.0),
		Vector2(1680.0, 44.0),
		COLOR_HUB,
		true,
		true
	)

	_add_ladder("HubToA", Vector2(-760.0, 450.0), 400.0)
	_add_ladder("HubToB", Vector2(-260.0, 850.0), 400.0)
	_add_ladder("ServiceLiftToC", Vector2(760.0, 450.0), 400.0)
	_add_ladder("HubToD", Vector2(260.0, 850.0), 400.0)
	_add_ladder("CentralLockDescent", Vector2(0.0, 1285.0), 470.0)

	_add_gate_visual(
		"CentralLockGate",
		Vector2(0.0, 620.0),
		Vector2(300.0, 170.0),
		"0 / 4"
	)


func _build_branch_a() -> void:
	var segments := [
		[-1300.0, 520.0],
		[-1940.0, 520.0],
		[-2580.0, 520.0],
		[-3220.0, 520.0],
		[-3860.0, 520.0],
	]
	for index in segments.size():
		var segment = segments[index]
		_add_block(
			"AntennaA_%02d" % index,
			Vector2(float(segment[0]), 250.0 - (40.0 if index % 2 == 1 else 0.0)),
			Vector2(float(segment[1]), 44.0),
			COLOR_A,
			true,
			true
		)

	_add_block(
		"AntennaHighDeck",
		Vector2(-2700.0, 40.0),
		Vector2(760.0, 40.0),
		COLOR_A,
		true,
		true
	)
	_add_ladder("AntennaHighLadder", Vector2(-2700.0, 135.0), 190.0)
	_add_ladder("AntennaReturnLadder", Vector2(-4100.0, 450.0), 400.0)
	_add_sync_marker("SyncA", Vector2(-4100.0, 170.0), "SYNC A")


func _build_branch_b() -> void:
	var segments := [
		[-1300.0, 500.0],
		[-1920.0, 500.0],
		[-2540.0, 500.0],
		[-3160.0, 500.0],
		[-3780.0, 600.0],
	]
	for index in segments.size():
		var segment = segments[index]
		_add_block(
			"DrainB_%02d" % index,
			Vector2(float(segment[0]), 1100.0 + (34.0 if index % 2 == 1 else 0.0)),
			Vector2(float(segment[1]), 70.0),
			COLOR_B,
			true,
			true
		)

	_add_block(
		"DrainLowTunnel",
		Vector2(-2650.0, 1290.0),
		Vector2(1250.0, 60.0),
		COLOR_B,
		true,
		true
	)
	_add_ladder("DrainTunnelLadder01", Vector2(-3150.0, 1195.0), 190.0)
	_add_ladder("DrainReturnLadder", Vector2(-4100.0, 850.0), 400.0)
	_add_sync_marker("SyncB", Vector2(-4100.0, 1010.0), "SYNC B")


func _build_branch_c() -> void:
	var segments := [
		[1300.0, 500.0],
		[1920.0, 500.0],
		[2540.0, 500.0],
		[3160.0, 500.0],
		[3780.0, 600.0],
	]
	for index in segments.size():
		var segment = segments[index]
		_add_block(
			"PowerC_%02d" % index,
			Vector2(float(segment[0]), 250.0 - (55.0 if index in [1, 3] else 0.0)),
			Vector2(float(segment[1]), 44.0),
			COLOR_C,
			true,
			true
		)

	_add_block(
		"PowerPuzzleDeck",
		Vector2(2700.0, 30.0),
		Vector2(980.0, 40.0),
		COLOR_C,
		true,
		true
	)
	_add_ladder("PowerPuzzleLadder", Vector2(2700.0, 130.0), 200.0)
	_add_ladder("PowerReturnLadder", Vector2(4100.0, 450.0), 400.0)
	_add_sync_marker("SyncC", Vector2(4100.0, 170.0), "SYNC C")


func _build_branch_d() -> void:
	var segments := [
		[1300.0, 500.0],
		[1920.0, 500.0],
		[2540.0, 500.0],
		[3160.0, 500.0],
		[3780.0, 600.0],
	]
	for index in segments.size():
		var segment = segments[index]
		_add_block(
			"SignalD_%02d" % index,
			Vector2(float(segment[0]), 1100.0 + (45.0 if index in [1, 3] else 0.0)),
			Vector2(float(segment[1]), 70.0),
			COLOR_D,
			true,
			true
		)

	_add_block(
		"SignalCombatDeck",
		Vector2(2700.0, 1310.0),
		Vector2(1100.0, 60.0),
		COLOR_D,
		true,
		true
	)
	_add_ladder("SignalCombatLadder", Vector2(3200.0, 1205.0), 210.0)
	_add_ladder("SignalReturnLadder", Vector2(4100.0, 850.0), 400.0)
	_add_sync_marker("SyncD", Vector2(4100.0, 1010.0), "SYNC D")


func _build_return_shortcut() -> void:
	var shortcut_segments := [
		[1300.0, 520.0],
		[1940.0, 520.0],
		[2580.0, 520.0],
		[3220.0, 520.0],
		[3860.0, 520.0],
	]
	for index in shortcut_segments.size():
		var segment = shortcut_segments[index]
		_add_block(
			"Shortcut_%02d" % index,
			Vector2(float(segment[0]), 700.0),
			Vector2(float(segment[1]), 100.0),
			COLOR_HUB
		)

	_add_sign(
		"ShortcutSign",
		Vector2(3250.0, 580.0),
		"SHORTCUT → CENTRAL LOCK",
		COLOR_TOP
	)


func _build_relay_chamber() -> void:
	_add_block(
		"RelayChamberFloor",
		Vector2(0.0, 1600.0),
		Vector2(1800.0, 100.0),
		COLOR_CHAMBER
	)
	_add_block(
		"RelayChamberLeftWall",
		Vector2(-900.0, 1400.0),
		Vector2(100.0, 500.0),
		COLOR_CHAMBER
	)
	_add_block(
		"RelayChamberRightWall",
		Vector2(900.0, 1400.0),
		Vector2(100.0, 500.0),
		COLOR_CHAMBER
	)
	_add_block(
		"RelayCorePedestal",
		Vector2(0.0, 1480.0),
		Vector2(300.0, 140.0),
		COLOR_CHAMBER,
		true,
		true
	)
	_add_sync_marker("RelayCore", Vector2(0.0, 1370.0), "RELAY CORE")


func _build_safety_floor() -> void:
	_add_block(
		"SafetyFloor",
		Vector2(-500.0, 1900.0),
		Vector2(11200.0, 90.0),
		Color(0.075, 0.10, 0.16, 1.0)
	)
	_add_block(
		"LeftBoundary",
		Vector2(-5550.0, 1000.0),
		Vector2(100.0, 1800.0),
		Color(0.075, 0.10, 0.16, 1.0)
	)
	_add_block(
		"RightBoundary",
		Vector2(4600.0, 1000.0),
		Vector2(100.0, 1800.0),
		Color(0.075, 0.10, 0.16, 1.0)
	)


func _build_section_markers() -> void:
	_add_sign("LandingTitle", Vector2(-4700.0, 520.0), "LANDING PAD", COLOR_TOP)
	_add_sign("LandingDirection", Vector2(-3900.0, 565.0), "CENTRAL LOCK  →", COLOR_LOCKED)
	_add_sign("CentralTitle", Vector2(0.0, 470.0), "RELAY YARD / CENTRAL LOCK", COLOR_TOP)
	_add_sign("UpperDirections", Vector2(0.0, 330.0), "←  A: ANTENNA     C: POWER  →", COLOR_TOP)
	_add_sign("LowerDirections", Vector2(0.0, 930.0), "←  B: DRAIN       D: SIGNAL →", COLOR_PURPLE)
	_add_sign("ChamberDirection", Vector2(0.0, 1165.0), "↓  RELAY CHAMBER", COLOR_LOCKED)
	_add_sign("ATitle", Vector2(-2500.0, 130.0), "A — ANTENNA WING", COLOR_TOP)
	_add_sign("BTitle", Vector2(-2500.0, 980.0), "B — DRAIN NETWORK", COLOR_PURPLE)
	_add_sign("CTitle", Vector2(2500.0, 130.0), "C — POWER WORKSHOP", COLOR_PURPLE)
	_add_sign("DTitle", Vector2(2500.0, 980.0), "D — SIGNAL SPINE", COLOR_TOP)
	_add_sign("StageOne", Vector2(-650.0, 395.0), "ACCESS STAGE 1", COLOR_TOP)
	_add_sign("StageTwo", Vector2(650.0, 395.0), "ACCESS STAGE 2 / TEST BYPASS", COLOR_LOCKED)
	_add_sign("ChamberTitle", Vector2(0.0, 1450.0), "RELAY CHAMBER", COLOR_PURPLE)


func _add_block(
	node_name: String,
	center: Vector2,
	size: Vector2,
	body_color: Color,
	add_left_ledge: bool = false,
	add_right_ledge: bool = false
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	add_child(body)

	var rectangle := RectangleShape2D.new()
	rectangle.size = size

	var collision := CollisionShape2D.new()
	collision.name = "Collision"
	collision.shape = rectangle
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5),
		Vector2(-size.x * 0.5, size.y * 0.5),
	])
	visual.color = body_color
	body.add_child(visual)

	var top_line := Line2D.new()
	top_line.name = "TopEdge"
	top_line.points = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
	])
	top_line.width = 4.0
	top_line.default_color = COLOR_TOP
	body.add_child(top_line)

	if add_left_ledge:
		_add_ledge_anchor(
			body,
			"LeftLedge",
			Vector2(-size.x * 0.5, -size.y * 0.5),
			-1
		)
	if add_right_ledge:
		_add_ledge_anchor(
			body,
			"RightLedge",
			Vector2(size.x * 0.5, -size.y * 0.5),
			1
		)

	return body


func _add_ledge_anchor(
	parent_body: StaticBody2D,
	node_name: String,
	local_position: Vector2,
	hang_side: int
) -> void:
	var anchor := LEDGE_ANCHOR_SCENE.instantiate() as LedgeAnchor
	if anchor == null:
		return
	anchor.name = node_name
	anchor.position = local_position
	anchor.hang_side = hang_side
	parent_body.add_child(anchor)


func _add_ladder(node_name: String, center: Vector2, height: float) -> void:
	var ladder := LADDER_SCENE.instantiate() as LadderArea
	if ladder == null:
		return
	ladder.name = node_name
	ladder.position = center
	ladder.ladder_height = height
	ladder.ladder_width = 34.0
	add_child(ladder)


func _add_sign(
	node_name: String,
	center: Vector2,
	text_value: String,
	text_color: Color
) -> void:
	var label := Label.new()
	label.name = node_name
	label.position = center - Vector2(260.0, 28.0)
	label.size = Vector2(520.0, 56.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = text_value
	label.z_index = 9
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", text_color)
	add_child(label)


func _add_sync_marker(node_name: String, center: Vector2, text_value: String) -> void:
	var marker := Node2D.new()
	marker.name = node_name
	marker.position = center
	marker.z_index = 8
	add_child(marker)

	var outer := Polygon2D.new()
	outer.polygon = PackedVector2Array([
		Vector2(0.0, -34.0),
		Vector2(25.0, -12.0),
		Vector2(20.0, 24.0),
		Vector2(0.0, 36.0),
		Vector2(-20.0, 24.0),
		Vector2(-25.0, -12.0),
	])
	outer.color = COLOR_TOP
	marker.add_child(outer)

	var inner := Polygon2D.new()
	inner.polygon = PackedVector2Array([
		Vector2(0.0, -23.0),
		Vector2(14.0, -8.0),
		Vector2(10.0, 18.0),
		Vector2(0.0, 25.0),
		Vector2(-10.0, 18.0),
		Vector2(-14.0, -8.0),
	])
	inner.color = COLOR_PURPLE
	marker.add_child(inner)

	_add_sign(node_name + "Label", center + Vector2(0.0, -68.0), text_value, COLOR_TOP)


func _add_gate_visual(
	node_name: String,
	center: Vector2,
	size: Vector2,
	counter_text: String
) -> void:
	var gate := Node2D.new()
	gate.name = node_name
	gate.position = center
	gate.z_index = 7
	add_child(gate)

	var left_pillar := Polygon2D.new()
	left_pillar.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(-size.x * 0.35, -size.y * 0.5),
		Vector2(-size.x * 0.35, size.y * 0.5),
		Vector2(-size.x * 0.5, size.y * 0.5),
	])
	left_pillar.color = COLOR_LOCKED
	gate.add_child(left_pillar)

	var right_pillar := Polygon2D.new()
	right_pillar.polygon = PackedVector2Array([
		Vector2(size.x * 0.35, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5),
		Vector2(size.x * 0.35, size.y * 0.5),
	])
	right_pillar.color = COLOR_LOCKED
	gate.add_child(right_pillar)

	var top_bar := Polygon2D.new()
	top_bar.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.35),
		Vector2(-size.x * 0.5, -size.y * 0.35),
	])
	top_bar.color = COLOR_LOCKED
	gate.add_child(top_bar)

	var counter := Label.new()
	counter.position = Vector2(-90.0, -24.0)
	counter.size = Vector2(180.0, 48.0)
	counter.text = counter_text
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter.add_theme_font_size_override("font_size", 20)
	counter.add_theme_color_override("font_color", COLOR_LOCKED)
	gate.add_child(counter)
