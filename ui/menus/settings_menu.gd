extends Control

@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value: Label = %VolumeValue
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var back_button: Button = %BackButton

func _ready() -> void:
    var volume := float(SettingsManager.settings.get("master_volume", 0.8))
    volume_slider.value = volume
    volume_value.text = "%d%%" % roundi(volume * 100.0)
    fullscreen_check.button_pressed = bool(SettingsManager.settings.get("fullscreen", false))
    fullscreen_check.disabled = OS.has_feature("web")
    volume_slider.value_changed.connect(_on_volume_changed)
    fullscreen_check.toggled.connect(_on_fullscreen_toggled)
    back_button.pressed.connect(SceneRouter.show_main_menu)

func _on_volume_changed(value: float) -> void:
    volume_value.text = "%d%%" % roundi(value * 100.0)
    SettingsManager.set_master_volume(value)

func _on_fullscreen_toggled(enabled: bool) -> void:
    SettingsManager.set_fullscreen(enabled)
