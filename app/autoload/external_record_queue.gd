extends Node

var pending_records: Array[Dictionary] = []

func _ready() -> void:
    AppState.register_service(&"ExternalRecordQueue")

func enqueue_local_record(record: Dictionary) -> void:
    pending_records.append(record.duplicate(true))
