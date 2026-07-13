extends CanvasLayer

const RouteDefinition := preload(
	"res://gameplay/levels/silent_relay/silent_relay_route_definition.gd"
)

const AUTO_HIDE_SECONDS := 7.0

var board: PanelContainer
var title_label: Label
var subtitle_label: Label
var route_text_label: Label
var validation_label: Label
var hint_label: Label
var auto_hide_timer: float = AUTO_HIDE_SECONDS
var board_visible: bool = false


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_refresh_text()
	_set_board_visible(false)
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)
	set_process_input(true)


func _process(delta: float) -> void:
	if not board_visible or auto_hide_timer <= 0.0:
		return

	auto_hide_timer = maxf(auto_hide_timer - delta, 0.0)
	if auto_hide_timer <= 0.0:
		_set_board_visible(false)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if (
			key_event.pressed
			and not key_event.echo
			and (
				key_event.physical_keycode == KEY_M
				or key_event.keycode == KEY_M
			)
		):
			_toggle_board()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		if (
			button_event.pressed
			and button_event.button_index == JOY_BUTTON_BACK
		):
			_toggle_board()
			get_viewport().set_input_as_handled()


func _toggle_board() -> void:
	_set_board_visible(not board_visible)


func _build_ui() -> void:
	board = PanelContainer.new()
	board.name = "M501RouteBoard"
	board.set_anchors_preset(Control.PRESET_TOP_LEFT)
	board.position = Vector2(24.0, 86.0)
	board.size = Vector2(660.0, 448.0)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.027, 0.047, 0.96)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.28, 0.88, 0.84, 0.92)
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	board.add_theme_stylebox_override("panel", panel_style)
	add_child(board)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	board.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	margin.add_child(content)

	title_label = Label.new()
	title_label.name = "Title"
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override(
		"font_color",
		Color(0.55, 1.0, 0.94, 1.0)
	)
	content.add_child(title_label)

	subtitle_label = Label.new()
	subtitle_label.name = "Subtitle"
	subtitle_label.add_theme_font_size_override("font_size", 11)
	subtitle_label.add_theme_color_override(
		"font_color",
		Color(0.72, 0.77, 0.91, 1.0)
	)
	content.add_child(subtitle_label)

	var separator := HSeparator.new()
	content.add_child(separator)

	route_text_label = Label.new()
	route_text_label.name = "RouteText"
	route_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_text_label.add_theme_font_size_override("font_size", 12)
	route_text_label.add_theme_color_override(
		"font_color",
		Color(0.90, 0.93, 1.0, 1.0)
	)
	route_text_label.custom_minimum_size = Vector2(610.0, 316.0)
	content.add_child(route_text_label)

	validation_label = Label.new()
	validation_label.name = "Validation"
	validation_label.add_theme_font_size_override("font_size", 11)
	content.add_child(validation_label)

	hint_label = Label.new()
	hint_label.name = "M501RouteHint"
	hint_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint_label.position = Vector2(-304.0, 92.0)
	hint_label.size = Vector2(280.0, 30.0)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.add_theme_font_size_override("font_size", 11)
	hint_label.add_theme_color_override(
		"font_color",
		Color(0.55, 1.0, 0.94, 0.95)
	)
	add_child(hint_label)


func _refresh_text() -> void:
	if (
		title_label == null
		or subtitle_label == null
		or route_text_label == null
		or validation_label == null
		or hint_label == null
	):
		return

	var russian := LocalizationManager.get_language() == &"ru"

	if russian:
		title_label.text = "M5.0.2.4 - ЧИСТЫЙ GREYBOX SILENT RELAY"
		subtitle_label.text = (
			"22-26 экранов • 18-24 минуты • 3 Echo Node • "
			+ "4 синхронизатора • обычные бои не запирают маршрут"
		)
		route_text_label.text = (
			"СТАРТ\n"
			+ "Landing Pad → Relay Yard / CENTRAL LOCK [0/4]\n\n"
			+ "ЭТАП ДОСТУПА 1 - обе ветви открыты, порядок свободный\n"
			+ "A. Antenna Wing - вертикальный маршрут, KITE, sync A\n"
			+ "B. Drain Network - укрытия, слабая панель, PIN-3, sync B\n\n"
			+ "ПОСЛЕ 2/4\n"
			+ "Сервисный подъём открывает верхние ветви\n\n"
			+ "ЭТАП ДОСТУПА 2 - порядок свободный\n"
			+ "C. Power Workshop - загадка питания, sync C\n"
			+ "D. Signal Spine - открытый бой на высотах, sync D\n\n"
			+ "ПОСЛЕ 4/4\n"
			+ "Shortcut Signal Spine → CENTRAL LOCK\n"
			+ "CENTRAL LOCK [4/4] → Relay Chamber → восстановление → выход"
		)
		hint_label.text = "M или View/Back - показать схему M5.0.1.2"
	else:
		title_label.text = "M5.0.2.4 - CLEAN SILENT RELAY GREYBOX"
		subtitle_label.text = (
			"22-26 screens • 18-24 minutes • 3 Echo Nodes • "
			+ "4 synchronizers • ordinary combat never locks the route"
		)
		route_text_label.text = (
			"START\n"
			+ "Landing Pad → Relay Yard / CENTRAL LOCK [0/4]\n\n"
			+ "ACCESS STAGE 1 - both branches open in any order\n"
			+ "A. Antenna Wing - vertical route, KITE, sync A\n"
			+ "B. Drain Network - cover, weak panel, PIN-3, sync B\n\n"
			+ "AFTER 2/4\n"
			+ "Service lift opens the upper branches\n\n"
			+ "ACCESS STAGE 2 - either order\n"
			+ "C. Power Workshop - power puzzle, sync C\n"
			+ "D. Signal Spine - open multilevel combat, sync D\n\n"
			+ "AFTER 4/4\n"
			+ "Shortcut Signal Spine → CENTRAL LOCK\n"
			+ "CENTRAL LOCK [4/4] → Relay Chamber → restore → exit"
		)
		hint_label.text = "M or View/Back - show M5.0.1.2 route"

	var errors := RouteDefinition.validate()
	if errors.is_empty():
		validation_label.text = (
			"ПРОВЕРКА ДАННЫХ: OK"
			if russian
			else "DATA VALIDATION: OK"
		)
		validation_label.add_theme_color_override(
			"font_color",
			Color(0.40, 1.0, 0.68, 1.0)
		)
	else:
		validation_label.text = "\n".join(errors)
		validation_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.40, 0.46, 1.0)
		)


func _on_language_changed(_language: StringName) -> void:
	_refresh_text()


func _set_board_visible(value: bool) -> void:
	board_visible = value
	board.visible = value
	if value:
		auto_hide_timer = AUTO_HIDE_SECONDS
