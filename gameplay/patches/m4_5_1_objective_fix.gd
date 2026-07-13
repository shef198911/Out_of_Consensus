extends Node

const VEKTOR_WEAPON_ID := &"vektor_12"
const MISLEADING_OBJECTIVE_KEY := &"silent.objective_b_weapon"

var level: Node
var relay_yard_encounter: EncounterController
var objective_label: Label
var title_label: Label


func _ready() -> void:
	level = get_parent().get_parent()
	if level == null:
		set_process(false)
		return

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


func _on_language_changed(_language: StringName) -> void:
	_refresh_patch_title()


func _refresh_patch_title() -> void:
	if title_label == null:
		return
	var desired_title := (
		"M4.5.2.3.4 SILENT RELAY — ВЫСТРЕЛ В УПОР СРЫВАЕТ СКРЫТИЕ"
		if LocalizationManager.get_language() == &"ru"
		else "M4.5.2.3.4 SILENT RELAY — POINT-BLANK FIRE BREAKS CONCEALMENT"
	)
	if title_label.text != desired_title:
		title_label.text = desired_title


func _get_pre_defeat_objective_text() -> String:
	if LocalizationManager.get_language() == &"ru":
		return "Echo Node 1 требует Vektor-12. Вернитесь и уничтожьте LATCH-01."
	return "Echo Node 1 requires Vektor-12. Return and disable LATCH-01."
