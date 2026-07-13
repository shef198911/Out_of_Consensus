extends CanvasLayer

var panel: PanelContainer
var label: Label


func _ready() -> void:
	layer = 42

	panel = PanelContainer.new()
	panel.name = "M5021HudPanel"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(20.0, 72.0)
	panel.size = Vector2(470.0, 62.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.025, 0.045, 0.90)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.31, 0.93, 0.87, 0.88)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override(
		"font_color",
		Color(0.75, 0.94, 1.0, 1.0)
	)
	panel.add_child(label)

	_refresh_text()
	if not LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.connect(_on_language_changed)


func _on_language_changed(_language: StringName) -> void:
	_refresh_text()


func _refresh_text() -> void:
	if label == null:
		return

	label.text = (
		"M5.0.2.4 ЧИСТЫЙ GREYBOX\nROUTE CAMERA ACTIVE • Landing Pad → Central Lock • M/View: схема"
		if LocalizationManager.get_language() == &"ru"
		else
		"M5.0.2.4 CLEAN GREYBOX\nROUTE CAMERA ACTIVE • Landing Pad → Central Lock • M/View: map"
	)
