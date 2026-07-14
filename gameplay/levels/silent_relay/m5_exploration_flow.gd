extends Node
# gdlint: disable=max-line-length,max-file-lines,max-public-methods

const SAVE_KEY := "m5_silent_relay_exploration"
const INTERACTION_DISTANCE := 108.0
const SHARD_COLLISION_LAYER := 1 << 9
const PLAYER_BODY_MASK := 1 << 1

const COLOR_CYAN := Color(0.37, 0.92, 0.87, 1.0)
const COLOR_PURPLE := Color(0.60, 0.42, 1.0, 1.0)
const COLOR_ORANGE := Color(1.0, 0.62, 0.20, 1.0)
const COLOR_GREEN := Color(0.38, 1.0, 0.56, 1.0)
const COLOR_DIM := Color(0.24, 0.29, 0.38, 1.0)
const COLOR_PANEL := Color(0.06, 0.09, 0.15, 0.96)

const POWER_TARGETS := [1, 2, 0]
const SECTOR_SEQUENCE := [1, 3, 0, 2]

const SMALL_SHARD_POSITIONS := [
	Vector2(-5000.0, 620.0),
	Vector2(-4700.0, 620.0),
	Vector2(-4400.0, 620.0),
	Vector2(-4100.0, 620.0),
	Vector2(-3500.0, 620.0),
	Vector2(-2900.0, 620.0),
	Vector2(-2300.0, 620.0),
	Vector2(-1700.0, 620.0),
	Vector2(-700.0, 204.0),
	Vector2(-350.0, 204.0),
	Vector2(0.0, 204.0),
	Vector2(350.0, 204.0),
	Vector2(700.0, 204.0),
	Vector2(-500.0, 1004.0),
	Vector2(0.0, 1004.0),
	Vector2(500.0, 1004.0),
	Vector2(-1300.0, 204.0),
	Vector2(-1450.0, 204.0),
	Vector2(-1940.0, 164.0),
	Vector2(-2090.0, 164.0),
	Vector2(-2580.0, 204.0),
	Vector2(-2730.0, 204.0),
	Vector2(-3220.0, 164.0),
	Vector2(-3370.0, 164.0),
	Vector2(-1300.0, 1041.0),
	Vector2(-1450.0, 1041.0),
	Vector2(-1920.0, 1075.0),
	Vector2(-2070.0, 1075.0),
	Vector2(-2540.0, 1041.0),
	Vector2(-2690.0, 1041.0),
	Vector2(-3160.0, 1075.0),
	Vector2(-3310.0, 1075.0),
	Vector2(1300.0, 204.0),
	Vector2(1450.0, 204.0),
	Vector2(1920.0, 149.0),
	Vector2(2070.0, 149.0),
	Vector2(2540.0, 204.0),
	Vector2(2690.0, 204.0),
	Vector2(3160.0, 149.0),
	Vector2(3310.0, 149.0),
	Vector2(1300.0, 1041.0),
	Vector2(1450.0, 1041.0),
	Vector2(1920.0, 1086.0),
	Vector2(2070.0, 1086.0),
	Vector2(2540.0, 1041.0),
	Vector2(2690.0, 1041.0),
	Vector2(3160.0, 1086.0),
	Vector2(3310.0, 1086.0),
	Vector2(-500.0, 1526.0),
	Vector2(500.0, 1526.0),
]

const LARGE_SHARD_DATA := [
	{"id": &"L1", "position": Vector2(-2500.0, -4.0), "unlock": &"C1"},
	{"id": &"L2", "position": Vector2(-2450.0, 1236.0), "unlock": &"C2"},
	{"id": &"L3", "position": Vector2(2950.0, -14.0), "unlock": &"C3"},
	{"id": &"L4", "position": Vector2(380.0, 1526.0), "unlock": &"SECTOR"},
]

const CACHE_DATA := [
	{"id": &"C1", "position": Vector2(-3000.0, -4.0)},
	{"id": &"C2", "position": Vector2(-3000.0, 1236.0)},
	{"id": &"C3", "position": Vector2(2300.0, -14.0)},
]

const POWER_POSITIONS := [
	Vector2(2070.0, 149.0),
	Vector2(2700.0, -14.0),
	Vector2(3150.0, 149.0),
]

const SECTOR_POSITIONS := [
	Vector2(-620.0, 1526.0),
	Vector2(-210.0, 1526.0),
	Vector2(210.0, 1526.0),
	Vector2(620.0, 1526.0),
]

const RECORD_DATA := [
	{
		"id": &"LOG1",
		"kind": &"log",
		"position": Vector2(-650.0, 626.0),
		"title_en": "OPERATIONS LOG 01",
		"title_ru": "ЖУРНАЛ ОПЕРАЦИЙ 01",
	},
	{
		"id": &"LOG2",
		"kind": &"log",
		"position": Vector2(800.0, 1526.0),
		"title_en": "OPERATIONS LOG 02",
		"title_ru": "ЖУРНАЛ ОПЕРАЦИЙ 02",
	},
	{
		"id": &"TRACE1",
		"kind": &"trace",
		"position": Vector2(-3350.0, 164.0),
		"title_en": "OPTIONAL TRACE A",
		"title_ru": "НЕОБЯЗАТЕЛЬНЫЙ СЛЕД A",
	},
	{
		"id": &"TRACE2",
		"kind": &"trace",
		"position": Vector2(3500.0, 1041.0),
		"title_en": "OPTIONAL TRACE D",
		"title_ru": "НЕОБЯЗАТЕЛЬНЫЙ СЛЕД D",
	},
]

var level: Node
var player: Node2D
var blockout: Node2D
var configured := false
var initialized := false

var collected_small: Dictionary = {}
var collected_large: Dictionary = {}
var opened_caches: Dictionary = {}
var collected_records: Dictionary = {}
var power_phases := [0, 0, 0]
var power_solved := false
var sector_progress := 0
var sector_solved := false

var shard_nodes: Dictionary = {}
var cache_nodes: Dictionary = {}
var power_nodes: Array = []
var sector_nodes: Array = []
var record_nodes: Dictionary = {}
var interactables: Array = []
var nearest_interaction: Dictionary = {}

var feedback_text := ""
var feedback_timer := 0.0


func configure(p_level: Node, p_player: Node2D, p_blockout: Node2D) -> void:
	level = p_level
	player = p_player
	blockout = p_blockout
	configured = true
	if is_node_ready():
		_initialize()


func _ready() -> void:
	process_physics_priority = -850
	if configured:
		_initialize()
	else:
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not initialized or player == null or not is_instance_valid(player):
		return

	if feedback_timer > 0.0:
		feedback_timer = maxf(feedback_timer - delta, 0.0)
		if feedback_timer <= 0.0:
			feedback_text = ""
			_publish_hud_state()

	_refresh_nearest_interaction()
	if nearest_interaction.is_empty():
		return
	if not Input.is_action_just_pressed(&"interact"):
		return

	_suppress_shared_gamepad_reload()
	_activate_interaction(nearest_interaction)


func _initialize() -> void:
	if initialized:
		return
	if (
		level == null
		or player == null
		or blockout == null
		or not is_instance_valid(level)
		or not is_instance_valid(player)
		or not is_instance_valid(blockout)
	):
		return

	initialized = true
	_load_progress()
	_build_small_shards()
	_build_large_shards()
	_build_caches()
	_build_power_alignment()
	_build_sector_sync()
	_build_records()
	_build_puzzle_headers()
	_refresh_all_visuals()
	_publish_hud_state()

	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)
	set_physics_process(true)


func _build_small_shards() -> void:
	for index in range(SMALL_SHARD_POSITIONS.size()):
		var shard_id := StringName("S%02d" % (index + 1))
		var area := _create_shard(shard_id, SMALL_SHARD_POSITIONS[index], false, 10)
		shard_nodes[shard_id] = area


func _build_large_shards() -> void:
	for data in LARGE_SHARD_DATA:
		var shard_id := StringName(String(data.get("id", "")))
		var area := _create_shard(shard_id, data.get("position", Vector2.ZERO), true, 50)
		area.set_meta(&"m5_unlock", StringName(String(data.get("unlock", ""))))
		shard_nodes[shard_id] = area


func _create_shard(
	shard_id: StringName, local_position: Vector2, is_large: bool, point_value: int
) -> Area2D:
	var area := Area2D.new()
	area.name = "M505Shard%s" % String(shard_id)
	area.position = local_position
	area.collision_layer = SHARD_COLLISION_LAYER
	area.collision_mask = PLAYER_BODY_MASK
	area.monitoring = true
	area.monitorable = true
	area.z_index = 7
	blockout.add_child(area)

	var shape := CircleShape2D.new()
	shape.radius = 15.0 if is_large else 9.0
	var collision := CollisionShape2D.new()
	collision.shape = shape
	area.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	var size := 18.0 if is_large else 10.0
	visual.polygon = PackedVector2Array(
		[
			Vector2(0.0, -size),
			Vector2(size * 0.72, 0.0),
			Vector2(0.0, size),
			Vector2(-size * 0.72, 0.0),
		]
	)
	visual.color = COLOR_ORANGE if is_large else COLOR_CYAN
	area.add_child(visual)

	var core := Polygon2D.new()
	core.name = "Core"
	var core_size := size * 0.45
	core.polygon = PackedVector2Array(
		[
			Vector2(0.0, -core_size),
			Vector2(core_size * 0.72, 0.0),
			Vector2(0.0, core_size),
			Vector2(-core_size * 0.72, 0.0),
		]
	)
	core.color = COLOR_PURPLE
	area.add_child(core)

	area.body_entered.connect(_on_shard_body_entered.bind(shard_id, is_large, point_value, area))
	return area


func _build_caches() -> void:
	for data in CACHE_DATA:
		var cache_id := StringName(String(data.get("id", "")))
		var node := _create_terminal(
			"M505Cache%s" % String(cache_id),
			data.get("position", Vector2.ZERO),
			_t("SECRET CACHE", "ТАЙНИК"),
			COLOR_ORANGE
		)
		node.set_meta(&"m5_kind", &"cache")
		node.set_meta(&"m5_id", cache_id)
		cache_nodes[cache_id] = node
		(
			interactables
			. append(
				{
					"kind": &"cache",
					"id": cache_id,
					"node": node,
					"prompt": node.get_node("Prompt"),
				}
			)
		)


func _build_power_alignment() -> void:
	for index in range(POWER_POSITIONS.size()):
		var node := _create_terminal(
			"M505Power%d" % (index + 1),
			POWER_POSITIONS[index],
			"POWER %d" % (index + 1),
			COLOR_PURPLE
		)
		node.set_meta(&"m5_kind", &"power")
		node.set_meta(&"m5_index", index)
		for phase_index in range(3):
			var lamp := Polygon2D.new()
			lamp.name = "Phase%d" % phase_index
			lamp.position = Vector2(-18.0 + phase_index * 18.0, 20.0)
			lamp.polygon = PackedVector2Array(
				[
					Vector2(-6.0, -4.0),
					Vector2(6.0, -4.0),
					Vector2(6.0, 4.0),
					Vector2(-6.0, 4.0),
				]
			)
			lamp.color = COLOR_DIM
			node.add_child(lamp)
		power_nodes.append(node)
		(
			interactables
			. append(
				{
					"kind": &"power",
					"id": StringName("P%d" % index),
					"index": index,
					"node": node,
					"prompt": node.get_node("Prompt"),
				}
			)
		)


func _build_sector_sync() -> void:
	for index in range(SECTOR_POSITIONS.size()):
		var node := _create_terminal(
			"M505Sector%d" % (index + 1),
			SECTOR_POSITIONS[index],
			"SECTOR %s" % _roman(index + 1),
			COLOR_CYAN
		)
		node.set_meta(&"m5_kind", &"sector")
		node.set_meta(&"m5_index", index)
		sector_nodes.append(node)
		(
			interactables
			. append(
				{
					"kind": &"sector",
					"id": StringName("SECTOR%d" % index),
					"index": index,
					"node": node,
					"prompt": node.get_node("Prompt"),
				}
			)
		)


func _build_records() -> void:
	for data in RECORD_DATA:
		var record_id := StringName(String(data.get("id", "")))
		var kind := StringName(String(data.get("kind", "log")))
		var title := (
			String(data.get("title_ru", ""))
			if LocalizationManager.get_language() == &"ru"
			else String(data.get("title_en", ""))
		)
		var node := _create_terminal(
			"M505Record%s" % String(record_id),
			data.get("position", Vector2.ZERO),
			title,
			COLOR_CYAN if kind == &"log" else COLOR_PURPLE
		)
		node.set_meta(&"m5_kind", kind)
		node.set_meta(&"m5_id", record_id)
		record_nodes[record_id] = node
		(
			interactables
			. append(
				{
					"kind": kind,
					"id": record_id,
					"node": node,
					"prompt": node.get_node("Prompt"),
				}
			)
		)


func _build_puzzle_headers() -> void:
	_create_world_label(
		"M505PowerHeader",
		Vector2(2700.0, -82.0),
		_t("POWER ALIGNMENT TARGET: II - III - I", "POWER ALIGNMENT: ЦЕЛЬ II - III - I"),
		COLOR_ORANGE
	)
	_create_world_label(
		"M505SectorHeader",
		Vector2(0.0, 1438.0),
		_t("SECTOR SYNC ORDER: II - IV - I - III", "SECTOR SYNC: ПОРЯДОК II - IV - I - III"),
		COLOR_ORANGE
	)


func _create_terminal(
	node_name: String, local_position: Vector2, title_text: String, accent: Color
) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = local_position
	node.z_index = 7
	blockout.add_child(node)

	var panel := Polygon2D.new()
	panel.name = "Panel"
	panel.polygon = PackedVector2Array(
		[
			Vector2(-34.0, -34.0),
			Vector2(34.0, -34.0),
			Vector2(34.0, 30.0),
			Vector2(-34.0, 30.0),
		]
	)
	panel.color = COLOR_PANEL
	node.add_child(panel)

	var frame := Line2D.new()
	frame.name = "Frame"
	frame.points = PackedVector2Array(
		[
			Vector2(-34.0, -34.0),
			Vector2(34.0, -34.0),
			Vector2(34.0, 30.0),
			Vector2(-34.0, 30.0),
			Vector2(-34.0, -34.0),
		]
	)
	frame.width = 2.0
	frame.default_color = accent
	node.add_child(frame)

	var core := Polygon2D.new()
	core.name = "Core"
	core.polygon = PackedVector2Array(
		[
			Vector2(-16.0, -18.0),
			Vector2(16.0, -18.0),
			Vector2(16.0, 8.0),
			Vector2(-16.0, 8.0),
		]
	)
	core.color = accent
	node.add_child(core)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(-120.0, -70.0)
	title.size = Vector2(240.0, 30.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = title_text
	title.z_index = 10
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", accent)
	node.add_child(title)

	var prompt := Label.new()
	prompt.name = "Prompt"
	prompt.position = Vector2(-140.0, 36.0)
	prompt.size = Vector2(280.0, 34.0)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.visible = false
	prompt.z_index = 12
	prompt.add_theme_font_size_override("font_size", 10)
	prompt.add_theme_color_override("font_color", COLOR_CYAN)
	node.add_child(prompt)
	return node


func _create_world_label(
	node_name: String, local_position: Vector2, text_value: String, color: Color
) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = local_position - Vector2(250.0, 24.0)
	label.size = Vector2(500.0, 48.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = text_value
	label.z_index = 10
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", color)
	blockout.add_child(label)
	return label


func _refresh_nearest_interaction() -> void:
	for item in interactables:
		var prompt := item.get("prompt") as Label
		if prompt != null:
			prompt.visible = false

	nearest_interaction = {}
	var best_distance := INF
	for item in interactables:
		if not _is_interaction_available(item):
			continue
		var node := item.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var distance := player.global_position.distance_to(node.global_position)
		if distance <= INTERACTION_DISTANCE and distance < best_distance:
			best_distance = distance
			nearest_interaction = item

	if nearest_interaction.is_empty():
		return
	var prompt := nearest_interaction.get("prompt") as Label
	if prompt != null:
		prompt.text = _get_prompt_text(nearest_interaction)
		prompt.visible = true


func _is_interaction_available(item: Dictionary) -> bool:
	var kind := StringName(String(item.get("kind", "")))
	var item_id := StringName(String(item.get("id", "")))
	var available := false

	match kind:
		&"cache":
			available = (
				not opened_caches.has(item_id) and not (item_id == &"C3" and not power_solved)
			)
		&"power":
			available = not power_solved
		&"sector":
			available = not sector_solved
		&"log", &"trace":
			available = not collected_records.has(item_id)
		_:
			available = false

	return available


func _get_prompt_text(item: Dictionary) -> String:
	var kind := StringName(String(item.get("kind", "")))
	match kind:
		&"cache":
			return _t("F/Y - OPEN CACHE", "F/Y - ОТКРЫТЬ ТАЙНИК")
		&"power":
			var index := int(item.get("index", 0))
			return _t(
				"F/Y - ALIGN PHASE %s" % _roman(int(power_phases[index]) + 1),
				"F/Y - ФАЗА %s" % _roman(int(power_phases[index]) + 1)
			)
		&"sector":
			return _t("F/Y - SYNC SECTOR", "F/Y - СИНХРОНИЗИРОВАТЬ")
		&"log":
			return _t("F/Y - READ LOG", "F/Y - ПРОЧИТАТЬ ЖУРНАЛ")
		&"trace":
			return _t("F/Y - READ TRACE", "F/Y - ИЗУЧИТЬ СЛЕД")
	return ""


func _activate_interaction(item: Dictionary) -> void:
	var kind := StringName(String(item.get("kind", "")))
	match kind:
		&"cache":
			_open_cache(StringName(String(item.get("id", ""))))
		&"power":
			_cycle_power_node(int(item.get("index", 0)))
		&"sector":
			_activate_sector(int(item.get("index", 0)))
		&"log", &"trace":
			_collect_record(StringName(String(item.get("id", ""))), kind)


func _open_cache(cache_id: StringName) -> void:
	if opened_caches.has(cache_id):
		return
	opened_caches[cache_id] = true
	feedback_text = _t(
		"SECRET CACHE %s OPEN" % String(cache_id), "ТАЙНИК %s ОТКРЫТ" % String(cache_id)
	)
	feedback_timer = 3.0
	_save_progress()
	_refresh_all_visuals()


func _cycle_power_node(index: int) -> void:
	if power_solved or index < 0 or index >= power_phases.size():
		return
	power_phases[index] = (int(power_phases[index]) + 1) % 3
	power_solved = _is_power_alignment_solved()
	feedback_text = (
		_t("POWER ALIGNMENT COMPLETE", "POWER ALIGNMENT ЗАВЕРШЁН")
		if power_solved
		else _t(
			"POWER %d SET TO %s" % [index + 1, _roman(int(power_phases[index]) + 1)],
			"POWER %d: ФАЗА %s" % [index + 1, _roman(int(power_phases[index]) + 1)]
		)
	)
	feedback_timer = 3.0
	_save_progress()
	_refresh_all_visuals()


func _activate_sector(index: int) -> void:
	if sector_solved or index < 0 or index >= SECTOR_POSITIONS.size():
		return

	var expected := int(SECTOR_SEQUENCE[sector_progress])
	if index == expected:
		sector_progress += 1
	else:
		sector_progress = 1 if index == int(SECTOR_SEQUENCE[0]) else 0

	if sector_progress >= SECTOR_SEQUENCE.size():
		sector_progress = SECTOR_SEQUENCE.size()
		sector_solved = true
		feedback_text = _t("SECTOR SYNC COMPLETE", "SECTOR SYNC ЗАВЕРШЁН")
	else:
		feedback_text = _t(
			"SECTOR STEP %d/4" % sector_progress, "SECTOR: ШАГ %d/4" % sector_progress
		)
	feedback_timer = 3.0
	_save_progress()
	_refresh_all_visuals()


func _collect_record(record_id: StringName, kind: StringName) -> void:
	if collected_records.has(record_id):
		return
	collected_records[record_id] = String(kind)
	feedback_text = (
		_t("MANDATORY LOG RECORDED", "ОБЯЗАТЕЛЬНЫЙ ЖУРНАЛ СОХРАНЁН")
		if kind == &"log"
		else _t("OPTIONAL TRACE RECORDED", "НЕОБЯЗАТЕЛЬНЫЙ СЛЕД СОХРАНЁН")
	)
	feedback_timer = 3.0
	_save_progress()
	_refresh_all_visuals()


func _on_shard_body_entered(
	body: Node2D, shard_id: StringName, is_large: bool, _point_value: int, area: Area2D
) -> void:
	if body != player:
		return
	if is_large:
		if collected_large.has(shard_id) or not _is_large_shard_unlocked(area):
			return
		collected_large[shard_id] = true
	else:
		if collected_small.has(shard_id):
			return
		collected_small[shard_id] = true

	feedback_text = (
		_t("LARGE SHARD ACQUIRED", "БОЛЬШОЙ SHARD ПОЛУЧЕН")
		if is_large
		else _t("SHARD ACQUIRED", "SHARD ПОЛУЧЕН")
	)
	feedback_timer = 1.5
	_save_progress()
	_refresh_all_visuals()


func _is_power_alignment_solved() -> bool:
	for index in range(POWER_TARGETS.size()):
		if int(power_phases[index]) != int(POWER_TARGETS[index]):
			return false
	return true


func _is_large_shard_unlocked(area: Area2D) -> bool:
	var unlock_id := StringName(String(area.get_meta(&"m5_unlock", &"")))
	if unlock_id == &"SECTOR":
		return sector_solved
	return opened_caches.has(unlock_id)


func _refresh_all_visuals() -> void:
	_refresh_shards()
	_refresh_caches()
	_refresh_power_nodes()
	_refresh_sector_nodes()
	_refresh_records()
	_publish_hud_state()


func _refresh_shards() -> void:
	for shard_id_variant in shard_nodes:
		var shard_id := StringName(String(shard_id_variant))
		var area := shard_nodes[shard_id_variant] as Area2D
		if area == null:
			continue
		var is_large := String(shard_id).begins_with("L")
		var collected := (
			collected_large.has(shard_id) if is_large else collected_small.has(shard_id)
		)
		var unlocked := true
		if is_large:
			unlocked = _is_large_shard_unlocked(area)
		area.visible = unlocked and not collected
		area.monitoring = unlocked and not collected
		area.monitorable = unlocked and not collected


func _refresh_caches() -> void:
	for cache_id_variant in cache_nodes:
		var cache_id := StringName(String(cache_id_variant))
		var node := cache_nodes[cache_id_variant] as Node2D
		if node == null:
			continue
		var opened := opened_caches.has(cache_id)
		var locked := cache_id == &"C3" and not power_solved
		var frame := node.get_node_or_null("Frame") as Line2D
		var core := node.get_node_or_null("Core") as Polygon2D
		var title := node.get_node_or_null("Title") as Label
		var color := COLOR_GREEN if opened else (COLOR_DIM if locked else COLOR_ORANGE)
		if frame != null:
			frame.default_color = color
		if core != null:
			core.color = color
		if title != null:
			title.add_theme_color_override("font_color", color)
			title.text = (
				_t("CACHE OPEN", "ТАЙНИК ОТКРЫТ")
				if opened
				else (
					_t("CACHE - POWER REQUIRED", "ТАЙНИК - НУЖНА ЭНЕРГИЯ")
					if locked
					else _t("SECRET CACHE", "ТАЙНИК")
				)
			)


func _refresh_power_nodes() -> void:
	for index in range(power_nodes.size()):
		var node := power_nodes[index] as Node2D
		if node == null:
			continue
		var frame := node.get_node_or_null("Frame") as Line2D
		var core := node.get_node_or_null("Core") as Polygon2D
		var title := node.get_node_or_null("Title") as Label
		var color := COLOR_GREEN if power_solved else COLOR_PURPLE
		if frame != null:
			frame.default_color = color
		if core != null:
			core.color = color
		if title != null:
			title.add_theme_color_override("font_color", color)
			title.text = (
				_t("POWER ALIGNED", "POWER ВЫРОВНЕН") if power_solved else "POWER %d" % (index + 1)
			)
		for phase_index in range(3):
			var lamp := node.get_node_or_null("Phase%d" % phase_index) as Polygon2D
			if lamp != null:
				lamp.color = (
					COLOR_GREEN
					if power_solved
					else (COLOR_ORANGE if phase_index == int(power_phases[index]) else COLOR_DIM)
				)


func _refresh_sector_nodes() -> void:
	for index in range(sector_nodes.size()):
		var node := sector_nodes[index] as Node2D
		if node == null:
			continue
		var completed_step := false
		for step in range(mini(sector_progress, SECTOR_SEQUENCE.size())):
			if int(SECTOR_SEQUENCE[step]) == index:
				completed_step = true
				break
		var color := COLOR_GREEN if sector_solved or completed_step else COLOR_CYAN
		var frame := node.get_node_or_null("Frame") as Line2D
		var core := node.get_node_or_null("Core") as Polygon2D
		var title := node.get_node_or_null("Title") as Label
		if frame != null:
			frame.default_color = color
		if core != null:
			core.color = color
		if title != null:
			title.add_theme_color_override("font_color", color)


func _refresh_records() -> void:
	for record_id_variant in record_nodes:
		var record_id := StringName(String(record_id_variant))
		var node := record_nodes[record_id_variant] as Node2D
		if node == null:
			continue
		var collected := collected_records.has(record_id)
		var frame := node.get_node_or_null("Frame") as Line2D
		var core := node.get_node_or_null("Core") as Polygon2D
		var color := COLOR_GREEN if collected else COLOR_CYAN
		if frame != null:
			frame.default_color = color
		if core != null:
			core.color = color


func _load_progress() -> void:
	collected_small.clear()
	collected_large.clear()
	opened_caches.clear()
	collected_records.clear()
	power_phases = [0, 0, 0]
	power_solved = false
	sector_progress = 0
	sector_solved = false

	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return
	var state_variant = payload.get(SAVE_KEY, {})
	if not (state_variant is Dictionary):
		return
	var state := state_variant as Dictionary

	_restore_id_set(state.get("small_shards", []), collected_small)
	_restore_id_set(state.get("large_shards", []), collected_large)
	_restore_id_set(state.get("caches", []), opened_caches)

	var records_variant = state.get("records", {})
	if records_variant is Dictionary:
		for key in records_variant:
			collected_records[StringName(String(key))] = String(records_variant[key])

	var phases_variant = state.get("power_phases", [])
	if phases_variant is Array:
		for index in range(mini(phases_variant.size(), power_phases.size())):
			power_phases[index] = clampi(int(phases_variant[index]), 0, 2)
	power_solved = bool(state.get("power_solved", _is_power_alignment_solved()))
	sector_progress = clampi(int(state.get("sector_progress", 0)), 0, SECTOR_SEQUENCE.size())
	sector_solved = bool(state.get("sector_solved", sector_progress >= SECTOR_SEQUENCE.size()))


func _restore_id_set(source_variant, target: Dictionary) -> void:
	if not (source_variant is Array):
		return
	for item in source_variant as Array:
		target[StringName(String(item))] = true


func _save_progress() -> bool:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		_set_save_failed_feedback()
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		_set_save_failed_feedback()
		return false

	var records_payload := {}
	for record_id in collected_records:
		records_payload[String(record_id)] = String(collected_records[record_id])

	payload[SAVE_KEY] = {
		"version": 1,
		"small_shards": _serialize_id_set(collected_small),
		"large_shards": _serialize_id_set(collected_large),
		"caches": _serialize_id_set(opened_caches),
		"records": records_payload,
		"power_phases": power_phases.duplicate(),
		"power_solved": power_solved,
		"sector_progress": sector_progress,
		"sector_solved": sector_solved,
		"updated_at_utc": Time.get_datetime_string_from_system(true),
	}
	var saved := SaveManager.save_slot(slot_id, payload)
	if not saved:
		_set_save_failed_feedback()
	return saved


func _serialize_id_set(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for item_id in source:
		result.append(String(item_id))
	result.sort()
	return result


func _set_save_failed_feedback() -> void:
	feedback_text = _t("EXPLORATION SAVE FAILED", "ОШИБКА СОХРАНЕНИЯ")
	feedback_timer = 3.0
	_publish_hud_state()


func _publish_hud_state() -> void:
	if level == null:
		return
	level.set_meta(&"m5_small_shards", collected_small.size())
	level.set_meta(&"m5_large_shards", collected_large.size())
	level.set_meta(&"m5_cache_count", opened_caches.size())
	level.set_meta(&"m5_log_count", _count_records(&"log"))
	level.set_meta(&"m5_trace_count", _count_records(&"trace"))
	level.set_meta(&"m5_power_solved", power_solved)
	level.set_meta(&"m5_sector_solved", sector_solved)
	level.set_meta(&"m5_explore_feedback", feedback_text)


func _count_records(kind: StringName) -> int:
	var count := 0
	for record_id in collected_records:
		if StringName(String(collected_records[record_id])) == kind:
			count += 1
	return count


func _suppress_shared_gamepad_reload() -> void:
	if player == null or not player.has_method(&"get_weapon_controller"):
		return
	var weapon = player.call(&"get_weapon_controller")
	if weapon != null and weapon.has_method(&"suppress_next_reload_input"):
		weapon.call(&"suppress_next_reload_input")


func _on_language_changed(_language: StringName) -> void:
	_refresh_all_visuals()


func _roman(value: int) -> String:
	match value:
		1:
			return "I"
		2:
			return "II"
		3:
			return "III"
		4:
			return "IV"
	return str(value)


func _t(english: String, russian: String) -> String:
	return russian if LocalizationManager.get_language() == &"ru" else english
