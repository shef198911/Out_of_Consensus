extends Node

const VEKTOR_WEAPON_ID := &"vektor_12"
const MISLEADING_OBJECTIVE_KEY := &"silent.objective_b_weapon"
const LADDER_AREA_SCENE := preload("res://gameplay/traversal/ladder_area.tscn")
const LEDGE_TEST_COURSE_SCENE := preload(
	"res://gameplay/traversal/ledge_test_course.tscn"
)
const M5_ROUTE_MAP_OVERLAY := preload(
	"res://gameplay/levels/silent_relay/m5_route_map_overlay.gd"
)
const M5_FULL_BLOCKOUT_SCENE := preload(
	"res://gameplay/levels/silent_relay/m5_full_blockout.tscn"
)
const M5_BLOCKOUT_HUD := preload(
	"res://gameplay/levels/silent_relay/m5_blockout_hud.gd"
)
const M5_BLOCKOUT_SESSION := preload(
	"res://gameplay/levels/silent_relay/m5_blockout_session.gd"
)

var level: Node
var player: PlayerController
var relay_yard_encounter: EncounterController
var objective_label: Label
var title_label: Label
var test_ladder_label: Label
var test_ledge_label: Label


func _ready() -> void:
	player = get_parent() as PlayerController
	level = get_parent().get_parent()
	if level == null:
		set_process(false)
		return

	call_deferred("_install_m5_route_map")
	call_deferred("_install_m5_full_blockout")

	relay_yard_encounter = level.get_node_or_null("RelayYardEncounter") as EncounterController
	objective_label = level.get_node_or_null("UI/TopPanel/ObjectiveLabel") as Label
	title_label = level.get_node_or_null("UI/TopPanel/TitleLabel") as Label
	if relay_yard_encounter == null or objective_label == null:
		set_process(false)
		return

	LocalizationManager.language_changed.connect(_on_language_changed)


func _process(_delta: float) -> void:
	_refresh_patch_title()

	if relay_yard_encounter.is_completed:
		return
	if ProgressionManager.is_weapon_unlocked(VEKTOR_WEAPON_ID):
		return
	if objective_label.text != LocalizationManager.text(MISLEADING_OBJECTIVE_KEY):
		return

	objective_label.text = _get_pre_defeat_objective_text()


func _install_silent_relay_test_ladder():
	await get_tree().process_frame

	if level == null or not is_instance_valid(level):
		return
	if level.name != "SilentRelay":
		return

	var world_geometry := level.get_node_or_null("WorldGeometry") as Node2D
	if world_geometry == null:
		return
	if world_geometry.get_node_or_null("M453TestLadder") != null:
		return

	var ladder := LADDER_AREA_SCENE.instantiate() as LadderArea
	if ladder == null:
		return

	ladder.name = "M453TestLadder"
	ladder.position = Vector2(1790.0, 523.0)
	ladder.ladder_height = 194.0
	ladder.ladder_width = 34.0
	world_geometry.add_child(ladder)

	test_ladder_label = Label.new()
	test_ladder_label.name = "M453LadderLabel"
	test_ladder_label.position = Vector2(1550.0, 315.0)
	test_ladder_label.size = Vector2(480.0, 72.0)
	test_ladder_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	test_ladder_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	test_ladder_label.add_theme_font_size_override("font_size", 11)
	test_ladder_label.add_theme_color_override(
		"font_color",
		Color(0.62, 0.96, 1.0, 1.0)
	)
	test_ladder_label.z_index = 8
	world_geometry.add_child(test_ladder_label)
	_refresh_test_ladder_label()


func _install_silent_relay_ledge_course():
	await get_tree().process_frame

	if level == null or not is_instance_valid(level):
		return
	if level.name != "SilentRelay":
		return

	var world_geometry := level.get_node_or_null("WorldGeometry") as Node2D
	if world_geometry == null:
		return
	if world_geometry.get_node_or_null("M454LedgeCourse") != null:
		return

	var course := LEDGE_TEST_COURSE_SCENE.instantiate() as Node2D
	if course == null:
		return

	course.name = "M454LedgeCourse"
	course.position = Vector2(2180.0, 500.0)
	world_geometry.add_child(course)

	test_ledge_label = Label.new()
	test_ledge_label.name = "M454LedgeLabel"
	test_ledge_label.position = Vector2(1980.0, 330.0)
	test_ledge_label.size = Vector2(760.0, 84.0)
	test_ledge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	test_ledge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	test_ledge_label.add_theme_font_size_override("font_size", 11)
	test_ledge_label.add_theme_color_override(
		"font_color",
		Color(0.62, 0.96, 1.0, 1.0)
	)
	test_ledge_label.z_index = 8
	world_geometry.add_child(test_ledge_label)
	_refresh_test_ledge_label()


func _install_m5_route_map() -> void:
	await get_tree().process_frame

	if level == null or not is_instance_valid(level):
		return
	if level.name != "SilentRelay":
		return
	if level.get_node_or_null("M501RouteMapOverlay") != null:
		return

	var overlay := M5_ROUTE_MAP_OVERLAY.new()
	overlay.name = "M501RouteMapOverlay"
	level.add_child(overlay)


func _install_m5_full_blockout() -> void:
	await get_tree().process_frame

	if level == null or not is_instance_valid(level):
		return
	if level.name != "SilentRelay":
		return
	if player == null or not is_instance_valid(player):
		return

	_isolate_legacy_blockout()

	var blockout := level.get_node_or_null(
		"M502FullBlockout"
	) as SilentRelayM502Blockout
	if blockout == null:
		blockout = M5_FULL_BLOCKOUT_SCENE.instantiate() as SilentRelayM502Blockout
		if blockout == null:
			return
		blockout.name = "M502FullBlockout"
		blockout.position = Vector2(-42000.0, 0.0)
		level.add_child(blockout)

	if level.get_node_or_null("M5021BlockoutHud") == null:
		var blockout_hud := M5_BLOCKOUT_HUD.new()
		blockout_hud.name = "M5021BlockoutHud"
		level.add_child(blockout_hud)

	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	var session := level.get_node_or_null(
		"M5022BlockoutSession"
	) as SilentRelayM502Session
	if session == null:
		session = M5_BLOCKOUT_SESSION.new() as SilentRelayM502Session
		if session == null:
			return
		session.name = "M5022BlockoutSession"
		session.configure(level, player, blockout)
		level.add_child(session)
	else:
		session.configure(level, player, blockout)


func _isolate_legacy_blockout() -> void:
	if level == null:
		return

	var old_world := level.get_node_or_null("WorldGeometry") as CanvasItem
	if old_world != null:
		old_world.visible = false
		old_world.process_mode = Node.PROCESS_MODE_DISABLED

	var old_top_panel := level.get_node_or_null("UI/TopPanel") as CanvasItem
	if old_top_panel != null:
		old_top_panel.visible = false


func _expand_camera_limits(route_bounds: Rect2) -> void:
	if level == null:
		return

	var cameras := level.find_children("*", "Camera2D", true, false)
	for camera_node in cameras:
		var camera := camera_node as Camera2D
		if camera == null:
			continue

		camera.limit_left = mini(
			camera.limit_left,
			floori(route_bounds.position.x - 300.0)
		)
		camera.limit_right = maxi(
			camera.limit_right,
			ceili(route_bounds.end.x + 300.0)
		)
		camera.limit_top = mini(
			camera.limit_top,
			floori(route_bounds.position.y - 300.0)
		)
		camera.limit_bottom = maxi(
			camera.limit_bottom,
			ceili(route_bounds.end.y + 300.0)
		)


func _on_language_changed(_language: StringName) -> void:
	_refresh_patch_title()
	_refresh_test_ladder_label()
	_refresh_test_ledge_label()


func _refresh_patch_title() -> void:
	if title_label == null:
		return

	var desired_title := (
		"M5.0.2.4 SILENT RELAY - ВХОД С ПРОМЕЖУТОЧНОЙ ПЛАТФОРМЫ"
		if LocalizationManager.get_language() == &"ru"
		else "M5.0.2.4 SILENT RELAY - MID-LADDER ENTRY"
	)
	if title_label.text != desired_title:
		title_label.text = desired_title


func _refresh_test_ladder_label() -> void:
	if test_ladder_label == null or not is_instance_valid(test_ladder_label):
		return

	test_ladder_label.text = (
		"ЛЕСТНИЦА\nW/↑ - вверх • S/↓ - вниз • Space/A - отпрыгнуть"
		if LocalizationManager.get_language() == &"ru"
		else
		"LADDER\nW/↑ - climb • S/↓ - descend • Space/A - jump off"
	)


func _refresh_test_ledge_label() -> void:
	if test_ledge_label == null or not is_instance_valid(test_ledge_label):
		return

	test_ledge_label.text = (
		"КРАЯ\nW/↑ - наверх • направление + Space/A - прыжок • S/↓ - отпустить"
		if LocalizationManager.get_language() == &"ru"
		else
		"LEDGES\nW/↑ - pull up • direction + Space/A - jump • S/↓ - drop"
	)


func _get_pre_defeat_objective_text() -> String:
	if LocalizationManager.get_language() == &"ru":
		return "Echo Node 1 требует Vektor-12. Вернитесь и уничтожьте LATCH-01."
	return "Echo Node 1 requires Vektor-12. Return and disable LATCH-01."
