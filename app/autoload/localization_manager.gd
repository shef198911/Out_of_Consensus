extends Node
# gdlint: disable=max-line-length

signal language_changed(language: StringName)

const LANGUAGE_RU := &"ru"
const LANGUAGE_EN := &"en"
const SUPPORTED_LANGUAGES: Array[StringName] = [LANGUAGE_RU, LANGUAGE_EN]

const TEXTS := {
	"ru":
	{
		"main.title": "OUT OF CONSENSUS",
		"main.milestone": "M4.2 SILENT RELAY — LATCH-01 И ПЕРВАЯ ВСТРЕЧА",
		"main.new_game": "Новая игра",
		"main.continue": "Продолжить",
		"main.test_room": "Открыть тестовую комнату",
		"main.settings": "Настройки",
		"main.quit": "Выйти",
		"main.services": "Службы автозагрузки: %d/%d",
		"main.status": "Локальная версия. Активный слот: %s. Кошелёк и Unichain отключены.",
		"settings.title": "НАСТРОЙКИ",
		"settings.master_volume": "Общая громкость",
		"settings.controller_aim": "Прицел геймпада",
		"settings.language": "Язык",
		"settings.fullscreen": "Полный экран",
		"settings.info":
		"Чувствительность влияет только на правый стик. Настройки сохраняются локально.",
		"settings.aim_tooltip":
		"Изменяет скорость прицеливания правым стиком. Мышь не затрагивается.",
		"settings.back": "Назад",
		"settings.russian": "Русский",
		"settings.english": "English",
		"slots.title": "СЛОТЫ СОХРАНЕНИЯ",
		"slots.intro": "Три независимых локальных слота кампании.",
		"slots.new_title": "ВЫБЕРИТЕ СЛОТ ДЛЯ НОВОЙ ИГРЫ",
		"slots.new_mode":
		"Пустой слот запускается сразу. Для занятого слота нужно повторное нажатие.",
		"slots.continue_title": "ПРОДОЛЖИТЬ КАМПАНИЮ",
		"slots.continue_mode": "Выберите один из независимых локальных слотов кампании.",
		"slots.empty_summary": "СЛОТ %d\nПУСТО",
		"slots.invalid_summary": "СЛОТ %d\nТРЕБУЕТСЯ ВОССТАНОВЛЕНИЕ\n%s",
		"slots.summary": "СЛОТ %d\nУРОВЕНЬ: %s\nТОЧКА: %s\nСОХРАНЕНО: %s",
		"slots.confirm_overwrite": "ПОДТВЕРДИТЬ СЛОТ %d",
		"slots.overwrite": "Перезаписать слот %d",
		"slots.start_new": "Новая игра — слот %d",
		"slots.continue": "Продолжить — слот %d",
		"slots.empty_button": "Слот %d пуст",
		"slots.select": "Выберите слот.",
		"slots.back": "Назад в главное меню",
		"slots.expired": "Время подтверждения перезаписи истекло.",
		"slots.press_again":
		"Нажмите тот же слот ещё раз в течение 4 секунд, чтобы перезаписать его.",
		"slots.create_failed": "Не удалось создать %s: %s",
		"slots.load_failed": "Не удалось загрузить %s: %s",
		"empty.title": "M4.2 SILENT RELAY — LATCH-01 И ПЕРВАЯ ВСТРЕЧА",
		"empty.description":
		"Выбранный локальный слот готов.\nНачните Silent Relay с первой закрытой боевой встречей.",
		"empty.slot": "Локальный слот: %s",
		"empty.open": "Начать Silent Relay M4.2",
		"empty.back": "Назад в главное меню",
		"pause.title": "ПАУЗА",
		"pause.active_slot": "АКТИВНЫЙ СЛОТ: %s",
		"pause.resume": "Продолжить",
		"pause.restart": "Перезапустить checkpoint",
		"pause.exit": "Выйти в главное меню",
		"pause.hint": "Esc / Start / B: продолжить",
		"boot.debug": "M4.2 ОТЛАДКА\nАвтозагрузки: %d/%d\nWeb3: ВЫКЛ",
		"silent.title": "M4.2.1 SILENT RELAY - ИСПРАВЛЕНИЕ ФИНАЛЬНОГО МЕНЮ",
		"silent.section_a": "L1-A ПОСАДОЧНАЯ ПЛОЩАДКА",
		"silent.section_b": "L1-B РЕТРАНСЛЯТОРНЫЙ ДВОР",
		"silent.section_c": "L1-C АНТЕННЫЙ МОСТ",
		"silent.section_d": "L1-D СЕРВИСНАЯ ТРАНШЕЯ",
		"silent.section_e": "L1-E СИГНАЛЬНЫЙ ХРЕБЕТ",
		"silent.section_f": "L1-F КАМЕРА РЕТРАНСЛЯТОРА",
		"silent.objective_a": "Пройдите три безопасных препятствия и доберитесь до Relay Yard.",
		"silent.objective_b": "Активируйте терминал питания моста.",
		"silent.objective_b_cross": "Перейдите включённый мост и найдите первый Echo Node.",
		"silent.objective_b_fight": "Уничтожьте LATCH-01 и снимите блокировку прохода.",
		"silent.objective_b_echo": "Встреча завершена. Синхронизируйте Echo Node 1.",
		"silent.objective_c": "Пройдите Antenna Bridge и проверьте обычный и двойной прыжок.",
		"silent.objective_d": "Используйте укрытия и верхний обход через Service Trench.",
		"silent.objective_e": "Поднимитесь по Signal Spine к Relay Chamber.",
		"silent.objective_f": "Активируйте главный ретранслятор.",
		"silent.objective_exit": "Ретранслятор работает. Доберитесь до выхода.",
		"silent.health": "HP %03d / %03d",
		"silent.ammo": "RELAY-9 %02d / %02d",
		"silent.checkpoint": "CHECKPOINT: %s | СЛОТ: %s",
		"silent.score": "ОСКОЛКИ: %03d",
		"silent.status_ready": "БЛОК-АУТ ГОТОВ",
		"silent.status_echo": "ECHO NODE СИНХРОНИЗИРОВАН",
		"silent.status_checkpoint": "СОСТОЯНИЕ CHECKPOINT ВОССТАНОВЛЕНО",
		"silent.status_shard": "ОСКОЛОК СОБРАН",
		"silent.status_bridge": "СОСТОЯНИЕ МОСТА ИЗМЕНЕНО",
		"silent.status_encounter_started": "ВСТРЕЧА 01 ЗАБЛОКИРОВАНА",
		"silent.status_encounter_complete": "LATCH-01 УНИЧТОЖЕН, ПРОХОД ОТКРЫТ",
		"silent.status_encounter_reset": "ВСТРЕЧА 01 СБРОШЕНА",
		"silent.status_relay": "ГЛАВНЫЙ РЕТРАНСЛЯТОР АКТИВИРОВАН",
		"silent.status_damaged": "RIN ПОЛУЧИЛА УРОН",
		"silent.status_fall": "ВОЗВРАТ К CHECKPOINT: -25 HP",
		"silent.status_section": "НОВАЯ СЕКЦИЯ БЛОК-АУТА",
		"silent.bridge_on": "МОСТ: ВКЛЮЧЁН",
		"silent.bridge_off": "МОСТ: НЕТ ПИТАНИЯ",
		"silent.exit_ready": "ВЫХОД ГОТОВ",
		"silent.exit_locked": "ВЫХОД ЗАБЛОКИРОВАН",
		"silent.complete_title": "БЛОК-АУТ SILENT RELAY ПРОЙДЕН",
		"silent.complete_body":
		"Все шесть макросекций проходимы. Три Echo Node, терминалы, платформенные маршруты, опасности и выход подключены к локальному checkpoint.",
		"silent.complete_back": "Вернуться в главное меню",
		"encounter.status_ready": "ВСТРЕЧА 01: ГОТОВА",
		"encounter.status_locked": "ВСТРЕЧА 01: ПРОХОД ЗАБЛОКИРОВАН",
		"encounter.status_clear": "ВСТРЕЧА 01: ЗАВЕРШЕНА",
		"test.title": "M3.7.2 УСИЛЕННЫЙ ДВОЙНОЙ ПРЫЖОК",
		"test.instructions":
		"Подберите/переключите → сохранитесь в Echo → измените → F9/смерть восстановит snapshot",
		"test.device_keyboard":
		"КЛАВИАТУРА/МЫШЬ: A/D ДВИЖЕНИЕ | S/ВНИЗ ПРИСЕСТЬ | SPACE/W/ВВЕРХ ОБЫЧНЫЙ ПРЫЖОК, ПОВТОРНО В ВОЗДУХЕ ДВОЙНОЙ | F ДЕЙСТВИЕ | МЫШЬ ПРИЦЕЛ | ЛКМ/J ОГОНЬ (МОЖНО УДЕРЖИВАТЬ) | R ПЕРЕЗАРЯДКА",
		"test.device_gamepad":
		"ГЕЙМПАД: ЛЕВЫЙ СТИК ДВИЖЕНИЕ/ВНИЗ ПРИСЕСТЬ | A ОБЫЧНЫЙ ПРЫЖОК, ПОВТОРНО В ВОЗДУХЕ ДВОЙНОЙ | Y ПЕРЕЗАРЯДКА/ДЕЙСТВИЕ | ПРАВЫЙ СТИК ПРИЦЕЛ | RT/X ОГОНЬ (МОЖНО УДЕРЖИВАТЬ)",
		"test.health_title": "ЗДОРОВЬЕ RIN",
		"test.recovery_title": "СЕТЬ ВОССТАНОВЛЕНИЯ",
		"test.checkpoint_status": "CHECKPOINT: %s\nСЛОТ: %s | ПАТРОНЫ: %02d | СЧЁТ: %03d",
		"test.targets_active": "АКТИВНЫЕ МИШЕНИ: %d / %d",
		"test.back": "Назад в меню",
		"test.system_failure": "СИСТЕМНЫЙ СБОЙ",
		"test.deaths": "СМЕРТИ: %d",
		"test.respawn": "НАЖМИТЕ ПРЫЖОК / A ДЛЯ ВОЗРОЖДЕНИЯ У CHECKPOINT",
		"test.health_ready": "ГОТОВ",
		"test.health_dead": "МЁРТВ",
		"test.health_invuln": "НЕУЯЗВИМ %.2f",
		"test.health_hitstun": "ОГЛУШЕНИЕ %.2f",
		"test.no_damage": "УРОНА НЕТ",
		"test.echo_restore": "ВОССТАНОВЛЕНО ECHO",
		"test.checkpoint_restored": "CHECKPOINT ВОССТАНОВЛЕН",
		"test.local_save_failed": "ОШИБКА ЛОКАЛЬНОГО СОХРАНЕНИЯ",
		"test.local_loaded": "ЛОКАЛЬНЫЙ CHECKPOINT ЗАГРУЖЕН",
		"test.start_saved": "СТАРТОВЫЙ CHECKPOINT СОХРАНЁН",
		"test.echo_synchronized": "ECHO NODE СИНХРОНИЗИРОВАН",
		"test.live_state":
		"СЕЙЧАС СЧЁТ %03d | ОСКОЛКИ %d/%d | ЗАМОК %s\nCHECKPOINT СЧЁТ %03d | ОСКОЛКИ %d/%d | ЗАМОК %s",
		"test.damage_pad": "ЗОНА УРОНА: 12 HP\n0,75 с НЕУЯЗВИМОСТИ",
		"test.low_cover": "НИЗКОЕ УКРЫТИЕ\nПРОХОД СЗАДИ",
		"test.solid_step": "ТВЁРДАЯ СТУПЕНЬ",
		"test.one_way": "ОДНОСТОРОННЯЯ ПЛАТФОРМА\nПРЫЖОК СКВОЗЬ СНИЗУ",
		"test.solid_block": "ТВЁРДЫЙ БЛОК",
		"test.move_debug":
		"ДВИЖ  %s\nVX     %7.1f\nVY     %7.1f\nПОЛ    %s\nПРИСЕД %s\nВСТАТЬ %s\nУКРЫТ  %s\nCOYOTE %.3f\nBUFFER %.3f | ВОЗВР %d\nКЛАВ   Л%d П%d ПР%d | G %.2f\nПРЫЖОК %s",
		"test.weapon_debug":
		"%s\nПАТРОНЫ %02d / %02d\nСТАТУС  %s\nВВОД    %s %.2f\nЧУВСТВ  %d%%\nПРИЦЕЛ  %+.2f %+.2f",
		"echo.prompt_keyboard": "F: СИНХРОНИЗИРОВАТЬ",
		"echo.prompt_gamepad": "Y: СИНХРОНИЗИРОВАТЬ",
		"toggle.prompt_keyboard": "F: ПЕРЕКЛЮЧИТЬ ЗАМОК",
		"toggle.prompt_gamepad": "Y: ПЕРЕКЛЮЧИТЬ ЗАМОК",
		"object.echo_node": "ECHO NODE",
		"object.echo_node_01": "ECHO NODE 01",
		"object.section_latch": "ЗАМОК СЕКЦИИ",
		"object.relay_power": "ПИТАНИЕ МОСТА",
		"object.main_relay": "ГЛАВНЫЙ РЕТРАНСЛЯТОР",
		"object.consensus_shard": "ОСКОЛОК КОНСЕНСУСА",
		"object.shard_a": "ОСКОЛОК A",
		"object.shard_b": "ОСКОЛОК B",
		"object.shard_pickup": "+%d %s",
		"token.yes": "ДА",
		"token.no": "НЕТ",
		"token.blocked": "БЛОК",
		"token.on": "ВКЛ",
		"token.off": "ВЫКЛ",
		"token.offline": "НЕАКТИВЕН",
		"token.synchronized": "СИНХРОНИЗИРОВАН",
		"token.ready": "ГОТОВ",
		"token.dead": "МЁРТВ",
		"token.reload": "ПЕРЕЗАРЯДКА",
		"token.reloading": "ПЕРЕЗАРЯДКА",
		"token.empty": "ПУСТО",
		"token.shot": "ВЫСТРЕЛ",
		"token.disabled": "ОТКЛЮЧЕНО",
		"token.full": "ПОЛОН",
		"token.checkpoint": "CHECKPOINT",
		"token.idle": "СТОИТ",
		"token.run": "БЕЖИТ",
		"token.crouch": "ПРИСЕЛ",
		"token.crouch_run": "ДВИЖЕТСЯ ПРИСЕВ",
		"token.land": "ПРИЗЕМЛЕНИЕ",
		"token.jump_rise": "ПРЫЖОК",
		"token.fall": "ПАДЕНИЕ",
		"token.hurt": "ПОЛУЧИЛ УРОН",
		"token.none": "НЕТ",
		"token.keyboard": "КЛАВИАТУРА",
		"token.gamepad": "ГЕЙМПАД",
		"token.mouse": "МЫШЬ",
		"token.rest": "ПОКОЙ",
		"token.damage_pad": "ЗОНА УРОНА",
	},
	"en":
	{
		"main.title": "OUT OF CONSENSUS",
		"main.milestone": "M4.2 SILENT RELAY — LATCH-01 ENCOUNTER",
		"main.new_game": "New Game",
		"main.continue": "Continue",
		"main.test_room": "Open Test Room",
		"main.settings": "Settings",
		"main.quit": "Quit",
		"main.services": "Autoload services: %d/%d",
		"main.status": "Local-only build. Active slot: %s. Wallet and Unichain are disabled.",
		"settings.title": "SETTINGS",
		"settings.master_volume": "Master volume",
		"settings.controller_aim": "Controller aim",
		"settings.language": "Language",
		"settings.fullscreen": "Fullscreen",
		"settings.info": "Controller aim affects the right stick only. Settings are saved locally.",
		"settings.aim_tooltip":
		"Controls right-stick aiming speed only. Mouse aiming is not affected.",
		"settings.back": "Back",
		"settings.russian": "Русский",
		"settings.english": "English",
		"slots.title": "SAVE SLOTS",
		"slots.intro": "Three independent local campaign slots.",
		"slots.new_title": "SELECT SLOT FOR NEW GAME",
		"slots.new_mode": "Empty slots start immediately. Occupied slots require a second press.",
		"slots.continue_title": "CONTINUE CAMPAIGN",
		"slots.continue_mode": "Choose one of the independent local campaign slots.",
		"slots.empty_summary": "SLOT %d\nEMPTY",
		"slots.invalid_summary": "SLOT %d\nRECOVERY REQUIRED\n%s",
		"slots.summary": "SLOT %d\nLEVEL: %s\nCHECKPOINT: %s\nSAVED: %s",
		"slots.confirm_overwrite": "CONFIRM OVERWRITE SLOT %d",
		"slots.overwrite": "Overwrite Slot %d",
		"slots.start_new": "Start New Game — Slot %d",
		"slots.continue": "Continue Slot %d",
		"slots.empty_button": "Slot %d Empty",
		"slots.select": "Select a slot.",
		"slots.back": "Back to Main Menu",
		"slots.expired": "Overwrite confirmation expired.",
		"slots.press_again": "Press the same slot again within 4 seconds to overwrite it.",
		"slots.create_failed": "Could not create %s: %s",
		"slots.load_failed": "Could not load %s: %s",
		"empty.title": "M4.2 SILENT RELAY — LATCH-01 ENCOUNTER",
		"empty.description":
		"The selected local slot is ready.\nStart Silent Relay with its first locked combat encounter.",
		"empty.slot": "Local slot: %s",
		"empty.open": "Start Silent Relay M4.2",
		"empty.back": "Back to Main Menu",
		"pause.title": "PAUSED",
		"pause.active_slot": "ACTIVE SLOT: %s",
		"pause.resume": "Resume",
		"pause.restart": "Restart Checkpoint",
		"pause.exit": "Exit to Main Menu",
		"pause.hint": "Esc / Start / B: resume",
		"boot.debug": "M4.2 DEBUG\nAutoloads: %d/%d\nWeb3: OFF",
		"silent.title": "M4.2.1 SILENT RELAY - COMPLETION MENU HOTFIX",
		"silent.section_a": "L1-A LANDING PAD",
		"silent.section_b": "L1-B RELAY YARD",
		"silent.section_c": "L1-C ANTENNA BRIDGE",
		"silent.section_d": "L1-D SERVICE TRENCH",
		"silent.section_e": "L1-E SIGNAL SPINE",
		"silent.section_f": "L1-F RELAY CHAMBER",
		"silent.objective_a": "Clear three safe obstacles and reach the Relay Yard.",
		"silent.objective_b": "Activate the bridge-power terminal.",
		"silent.objective_b_cross": "Cross the powered bridge and find the first Echo Node.",
		"silent.objective_b_fight": "Destroy LATCH-01 and release the encounter lock.",
		"silent.objective_b_echo": "Encounter clear. Synchronize Echo Node 1.",
		"silent.objective_c": "Cross Antenna Bridge and test normal and double jumps.",
		"silent.objective_d": "Use cover and the upper bypass through Service Trench.",
		"silent.objective_e": "Climb Signal Spine toward the Relay Chamber.",
		"silent.objective_f": "Activate the main relay.",
		"silent.objective_exit": "The relay is stable. Reach the exit.",
		"silent.health": "HP %03d / %03d",
		"silent.ammo": "RELAY-9 %02d / %02d",
		"silent.checkpoint": "CHECKPOINT: %s | SLOT: %s",
		"silent.score": "SHARDS: %03d",
		"silent.status_ready": "GREYBOX READY",
		"silent.status_echo": "ECHO NODE SYNCHRONIZED",
		"silent.status_checkpoint": "CHECKPOINT STATE RESTORED",
		"silent.status_shard": "SHARD COLLECTED",
		"silent.status_bridge": "BRIDGE STATE CHANGED",
		"silent.status_encounter_started": "ENCOUNTER 01 LOCKED",
		"silent.status_encounter_complete": "LATCH-01 DISABLED, PASSAGE OPEN",
		"silent.status_encounter_reset": "ENCOUNTER 01 RESET",
		"silent.status_relay": "MAIN RELAY ACTIVATED",
		"silent.status_damaged": "RIN TOOK DAMAGE",
		"silent.status_fall": "CHECKPOINT RETURN: -25 HP",
		"silent.status_section": "NEW GREYBOX SECTION",
		"silent.bridge_on": "BRIDGE: POWERED",
		"silent.bridge_off": "BRIDGE: NO POWER",
		"silent.exit_ready": "EXIT READY",
		"silent.exit_locked": "EXIT LOCKED",
		"silent.complete_title": "SILENT RELAY GREYBOX COMPLETE",
		"silent.complete_body":
		"All six macro sections are traversable. Three Echo Nodes, terminals, platforming routes, hazards and the exit are connected to the local checkpoint flow.",
		"silent.complete_back": "Back to Main Menu",
		"encounter.status_ready": "ENCOUNTER 01: READY",
		"encounter.status_locked": "ENCOUNTER 01: PASSAGE LOCKED",
		"encounter.status_clear": "ENCOUNTER 01: CLEAR",
		"test.title": "M3.7.2 STRONGER DOUBLE JUMP",
		"test.instructions":
		"Collect/toggle → sync Echo → change state → F9/death restores snapshot",
		"test.device_keyboard":
		"KEYBOARD/MOUSE: A/D MOVE | S/DOWN CROUCH | SPACE/W/UP NORMAL JUMP, PRESS AGAIN IN AIR FOR DOUBLE JUMP | F INTERACT | MOUSE AIM | LMB/J FIRE (HOLD FOR AUTO) | R RELOAD",
		"test.device_gamepad":
		"GAMEPAD: LEFT STICK MOVE/DOWN CROUCH | A NORMAL JUMP, PRESS AGAIN IN AIR FOR DOUBLE JUMP | Y RELOAD/INTERACT | RIGHT STICK AIM | RT/X FIRE (HOLD FOR AUTO)",
		"test.health_title": "RIN HEALTH",
		"test.recovery_title": "RECOVERY NETWORK",
		"test.checkpoint_status": "CHECKPOINT: %s\nSLOT: %s | AMMO: %02d | SCORE: %03d",
		"test.targets_active": "TARGETS ACTIVE: %d / %d",
		"test.back": "Back to Menu",
		"test.system_failure": "SYSTEM FAILURE",
		"test.deaths": "DEATHS: %d",
		"test.respawn": "PRESS JUMP / A TO RESPAWN AT CHECKPOINT",
		"test.health_ready": "READY",
		"test.health_dead": "DEAD",
		"test.health_invuln": "INVULN %.2f",
		"test.health_hitstun": "HIT-STUN %.2f",
		"test.no_damage": "NO DAMAGE",
		"test.echo_restore": "ECHO RESTORE",
		"test.checkpoint_restored": "CHECKPOINT RESTORED",
		"test.local_save_failed": "LOCAL SAVE FAILED",
		"test.local_loaded": "LOCAL CHECKPOINT LOADED",
		"test.start_saved": "START CHECKPOINT SAVED",
		"test.echo_synchronized": "ECHO NODE SYNCHRONIZED",
		"test.live_state":
		"LIVE SCORE %03d | SHARDS %d/%d | LATCH %s\nCHECKPOINT SCORE %03d | SHARDS %d/%d | LATCH %s",
		"test.damage_pad": "DAMAGE PAD: 12 HP\n0.75 s INVULNERABILITY",
		"test.low_cover": "LOW COVER\nPASS BEHIND",
		"test.solid_step": "SOLID STEP",
		"test.one_way": "ONE-WAY PLATFORM\nJUMP THROUGH FROM BELOW",
		"test.solid_block": "SOLID BLOCK",
		"test.move_debug":
		"MOVE   %s\nVX     %7.1f\nVY     %7.1f\nFLOOR  %s\nCROUCH %s\nSTAND  %s\nCOVER  %s\nCOYOTE %.3f\nBUFFER %.3f | REC %d\nKEY    L%d R%d J%d | G %.2f\nJUMP   %s",
		"test.weapon_debug":
		"%s\nAMMO   %02d / %02d\nSTATE  %s\nINPUT  %s %.2f\nSENS   %d%%\nAIM    %+.2f %+.2f",
		"echo.prompt_keyboard": "F: SYNCHRONIZE",
		"echo.prompt_gamepad": "Y: SYNCHRONIZE",
		"toggle.prompt_keyboard": "F: TOGGLE LATCH",
		"toggle.prompt_gamepad": "Y: TOGGLE LATCH",
		"object.echo_node": "ECHO NODE",
		"object.echo_node_01": "ECHO NODE 01",
		"object.section_latch": "SECTION LATCH",
		"object.relay_power": "RELAY POWER",
		"object.main_relay": "MAIN RELAY",
		"object.consensus_shard": "CONSENSUS SHARD",
		"object.shard_a": "SHARD A",
		"object.shard_b": "SHARD B",
		"object.shard_pickup": "+%d %s",
		"token.yes": "YES",
		"token.no": "NO",
		"token.blocked": "BLOCKED",
		"token.on": "ON",
		"token.off": "OFF",
		"token.offline": "OFFLINE",
		"token.synchronized": "SYNCHRONIZED",
		"token.ready": "READY",
		"token.dead": "DEAD",
		"token.reload": "RELOAD",
		"token.reloading": "RELOADING",
		"token.empty": "EMPTY",
		"token.shot": "SHOT",
		"token.disabled": "DISABLED",
		"token.full": "FULL",
		"token.checkpoint": "CHECKPOINT",
		"token.idle": "IDLE",
		"token.run": "RUN",
		"token.crouch": "CROUCH",
		"token.crouch_run": "CROUCH RUN",
		"token.land": "LAND",
		"token.jump_rise": "JUMP RISE",
		"token.fall": "FALL",
		"token.hurt": "HURT",
		"token.none": "NONE",
		"token.keyboard": "KEYBOARD",
		"token.gamepad": "GAMEPAD",
		"token.mouse": "MOUSE",
		"token.rest": "REST",
		"token.damage_pad": "DAMAGE PAD",
	},
}

const TOKEN_KEYS := {
	"YES": &"token.yes",
	"NO": &"token.no",
	"BLOCKED": &"token.blocked",
	"ON": &"token.on",
	"OFF": &"token.off",
	"OFFLINE": &"token.offline",
	"SYNCHRONIZED": &"token.synchronized",
	"READY": &"token.ready",
	"DEAD": &"token.dead",
	"RELOAD": &"token.reload",
	"RELOADING": &"token.reloading",
	"EMPTY": &"token.empty",
	"SHOT": &"token.shot",
	"DISABLED": &"token.disabled",
	"FULL": &"token.full",
	"CHECKPOINT": &"token.checkpoint",
	"IDLE": &"token.idle",
	"RUN": &"token.run",
	"CROUCH": &"token.crouch",
	"CROUCH RUN": &"token.crouch_run",
	"CROUCH_RUN": &"token.crouch_run",
	"LAND": &"token.land",
	"JUMP RISE": &"token.jump_rise",
	"JUMP_RISE": &"token.jump_rise",
	"FALL": &"token.fall",
	"HURT": &"token.hurt",
	"NONE": &"token.none",
	"KEYBOARD": &"token.keyboard",
	"GAMEPAD": &"token.gamepad",
	"MOUSE": &"token.mouse",
	"REST": &"token.rest",
	"DAMAGE_PAD": &"token.damage_pad",
	"DAMAGE PAD": &"token.damage_pad",
	"ECHO NODE": &"object.echo_node",
	"ECHO NODE 01": &"object.echo_node_01",
	"SECTION LATCH": &"object.section_latch",
	"RELAY POWER": &"object.relay_power",
	"MAIN RELAY": &"object.main_relay",
	"CONSENSUS SHARD": &"object.consensus_shard",
	"SHARD A": &"object.shard_a",
	"SHARD B": &"object.shard_b",
}

var current_language: StringName = LANGUAGE_RU


func _ready() -> void:
	current_language = _sanitize_language(SettingsManager.get_language())
	AppState.register_service(&"LocalizationManager")


func set_language(language: StringName, persist: bool = true) -> void:
	var sanitized := _sanitize_language(language)
	if sanitized == current_language:
		if persist:
			SettingsManager.set_language(sanitized)
		return
	current_language = sanitized
	if persist:
		SettingsManager.set_language(current_language)
	language_changed.emit(current_language)


func get_language() -> StringName:
	return current_language


func text(key: StringName) -> String:
	var language_table_variant = TEXTS.get(String(current_language), {})
	if language_table_variant is Dictionary:
		var language_table := language_table_variant as Dictionary
		if language_table.has(String(key)):
			return String(language_table[String(key)])
	var fallback_variant = TEXTS.get("en", {})
	if fallback_variant is Dictionary:
		var fallback := fallback_variant as Dictionary
		if fallback.has(String(key)):
			return String(fallback[String(key)])
	return String(key)


func format_text(key: StringName, values: Array = []) -> String:
	var template := text(key)
	if values.is_empty():
		return template
	return template % values


func token(value: String) -> String:
	var normalized := value.strip_edges().to_upper()
	if TOKEN_KEYS.has(normalized):
		return text(TOKEN_KEYS[normalized])
	return value


func _sanitize_language(language: StringName) -> StringName:
	if language in SUPPORTED_LANGUAGES:
		return language
	return LANGUAGE_RU
