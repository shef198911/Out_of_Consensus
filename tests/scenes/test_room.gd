extends Node2D

@onready var back_button: Button = %BackButton

func _ready() -> void:
    back_button.pressed.connect(SceneRouter.show_main_menu)

func _unhandled_input(_event: InputEvent) -> void:
    if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("ui_cancel"):
        SceneRouter.show_main_menu()
