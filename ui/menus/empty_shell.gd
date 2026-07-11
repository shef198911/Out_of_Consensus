extends Control

@onready var slot_label: Label = %SlotLabel
@onready var test_room_button: Button = %TestRoomButton
@onready var menu_button: Button = %MenuButton

func _ready() -> void:
    slot_label.text = "Local slot: %s" % AppState.active_slot_id
    test_room_button.pressed.connect(SceneRouter.show_test_room)
    menu_button.pressed.connect(SceneRouter.show_main_menu)
