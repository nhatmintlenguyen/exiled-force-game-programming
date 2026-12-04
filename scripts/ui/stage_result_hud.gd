class_name StageResultHUD
extends Control
## HUD đồng hồ màn chơi, điều kiện thắng/thua (F-16, F-17) và menu chuyển màn nhanh.

enum Outcome { NONE, VICTORY, DEFEAT, PAUSED }

@export var stage_id: int = 2
@export var wave_director_path: NodePath
@export var player_path: NodePath

@onready var stages_quick_button: Button = $StagesQuickButton
@onready var timer_panel: Panel = $TimerPanel
@onready var timer_label: Label = $TimerPanel/TimerLabel
@onready var target_label: Label = $TimerPanel/TargetLabel
@onready var result_panel: Panel = $ResultPanel
@onready var outcome_title: Label = $ResultPanel/OutcomeTitle
@onready var stage_name_label: Label = $ResultPanel/StageNameLabel
@onready var stars_label: Label = $ResultPanel/StarsLabel
@onready var stats_label: Label = $ResultPanel/StatsLabel
@onready var next_button: Button = $ResultPanel/ButtonRow/NextButton
@onready var retry_button: Button = $ResultPanel/ButtonRow/RetryButton
@onready var stages_button: Button = $ResultPanel/ButtonRow/StagesButton
@onready var menu_button: Button = $ResultPanel/ButtonRow/MenuButton
@onready var resume_button: Button = $ResultPanel/ButtonRow/ResumeButton

@onready var _wave_director: WaveDirector = get_node_or_null(wave_director_path) as WaveDirector
@onready var _player: PlayerTank = get_node_or_null(player_path) as PlayerTank

var current_outcome: int = Outcome.NONE


func _ready() -> void:
	GameManager.current_stage_id = stage_id
	result_panel.visible = false
	stages_quick_button.pressed.connect(_on_stages_pressed)
	next_button.pressed.connect(_on_next_pressed)
	retry_button.pressed.connect(_on_retry_pressed)
	stages_button.pressed.connect(_on_stages_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	resume_button.pressed.connect(_on_resume_pressed)

	var info := GameManager.get_stage_info(stage_id)
	var par := float(info.get("par_seconds", 120.0))
	var thresholds := GameManager.star_thresholds(par)
	target_label.text = "3★ ≤ %ds" % thresholds.x

	if _wave_director != null:
		_wave_director.all_waves_completed.connect(_on_stage_victory)
		_wave_director.wave_started.connect(_on_wave_started)
		if _wave_director.current_wave_index >= 0 and not _wave_director.waves.is_empty():
			_on_wave_started(_wave_director.current_wave_index, _wave_director.waves.size())
	EventBus.player_died.connect(_on_player_died)


func _on_wave_started(wave_index: int, total_waves: int) -> void:
	var info := GameManager.get_stage_info(stage_id)
	var par := float(info.get("par_seconds", 120.0))
	var thresholds := GameManager.star_thresholds(par)
	target_label.text = "W%d/%d • 3★ ≤ %ds" % [wave_index + 1, total_waves, thresholds.x]


func _process(_delta: float) -> void:
	if _wave_director != null and current_outcome == Outcome.NONE:
		timer_label.text = "%.1fs" % _wave_director.elapsed_time


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and (
			key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE
		):
			if current_outcome == Outcome.NONE:
				_open_pause()
			elif current_outcome == Outcome.PAUSED:
				_on_resume_pressed()
			get_viewport().set_input_as_handled()


func _on_stage_victory() -> void:
	if current_outcome == Outcome.VICTORY or current_outcome == Outcome.DEFEAT:
		return
	current_outcome = Outcome.VICTORY
	_freeze_combat()
	if AudioManager != null:
		AudioManager.play_sfx("stage_clear")
	var elapsed := _wave_director.elapsed_time if _wave_director != null else 0.0
	var record := GameManager.record_stage_clear(stage_id, elapsed)
	var earned := int(record["stars"])
	var best := int(record["best_stars"])
	var info := GameManager.get_stage_info(stage_id)
	var par := float(info.get("par_seconds", 120.0))
	var thresholds := GameManager.star_thresholds(par)

	outcome_title.text = "STAGE CLEAR"
	outcome_title.add_theme_color_override("font_color", Color("1D5FE0"))
	stage_name_label.text = "%02d · %s" % [stage_id, String(info.get("name", "")).to_upper()]
	stars_label.visible = true
	stars_label.text = _format_stars(earned)
	stars_label.add_theme_color_override("font_color", Color("E5A00D"))
	stats_label.text = "TIME: %.1fs  (BEST: %d★)  •  3★ ≤ %ds  |  2★ ≤ %ds" % [
		elapsed, best, thresholds.x, thresholds.y
	]

	next_button.visible = GameManager.is_stage_implemented(stage_id + 1)
	retry_button.visible = true
	stages_button.visible = true
	resume_button.visible = false
	result_panel.visible = true


func _on_player_died() -> void:
	if current_outcome == Outcome.VICTORY or current_outcome == Outcome.DEFEAT:
		return
	current_outcome = Outcome.DEFEAT
	if _wave_director != null:
		_wave_director.mark_stage_failed()
	_freeze_combat()
	if AudioManager != null:
		AudioManager.play_sfx("stage_fail")

	var info := GameManager.get_stage_info(stage_id)
	outcome_title.text = "MISSION FAILED"
	outcome_title.add_theme_color_override("font_color", Color("E5173F"))
	stage_name_label.text = "%02d · %s" % [stage_id, String(info.get("name", "")).to_upper()]
	stars_label.visible = true
	stars_label.text = "☆☆☆"
	stars_label.add_theme_color_override("font_color", Color("60748C"))
	stats_label.text = "CHASSIS DESTROYED — RETRY OR CHOOSE ANOTHER STAGE"

	next_button.visible = false
	retry_button.visible = true
	stages_button.visible = true
	resume_button.visible = false
	result_panel.visible = true


func _open_pause() -> void:
	current_outcome = Outcome.PAUSED
	if _player != null:
		_player.set_input_locked(true)
	var info := GameManager.get_stage_info(stage_id)
	outcome_title.text = "DEPLOYMENT PAUSED"
	outcome_title.add_theme_color_override("font_color", Color("26354A"))
	stage_name_label.text = "%02d · %s" % [stage_id, String(info.get("name", "")).to_upper()]
	stars_label.visible = false
	stats_label.text = "PRESS ESC TO RESUME OR SWITCH STAGES"

	next_button.visible = false
	retry_button.visible = true
	stages_button.visible = true
	resume_button.visible = true
	result_panel.visible = true


func _on_resume_pressed() -> void:
	if current_outcome != Outcome.PAUSED:
		return
	current_outcome = Outcome.NONE
	result_panel.visible = false
	if _player != null:
		_player.set_input_locked(false)


func _freeze_combat() -> void:
	if _player != null and is_instance_valid(_player):
		_player.set_input_locked(true)
	if _wave_director != null:
		for enemy in _wave_director.alive_enemies:
			if is_instance_valid(enemy):
				enemy.set_physics_process(false)


func _format_stars(earned: int) -> String:
	var out := ""
	for i in 3:
		out += "★" if i < earned else "☆"
	return out


func _on_next_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_stage(stage_id + 1)


func _on_retry_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.retry_current_stage()


func _on_stages_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_stage_select()


func _on_menu_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_main_menu()
