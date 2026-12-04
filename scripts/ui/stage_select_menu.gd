class_name StageSelectMenu
extends Control
## F-17: Màn hình Choose Stage (Màn 01-10), hiển thị sao tốt nhất, mốc thời gian,
## nút chơi lại không giới hạn và nút mở khóa nhanh để playtest từng màn.

const STYLE_COLOR_BG := Color("E5DFD0")
const STYLE_COLOR_CARD := Color("EAF0F4")
const STYLE_COLOR_CARD_LOCKED := Color("D5DCE2")
const STYLE_COLOR_BORDER := Color("26354A")
const STYLE_COLOR_ACCENT := Color("1D5FE0")
const STYLE_COLOR_STAR := Color("E5A00D")
const STYLE_COLOR_MUTED := Color("60748C")

@onready var total_stars_label: Label = $HeaderPanel/TotalStarsLabel
@onready var upgrades_button: Button = $HeaderPanel/UpgradesButton
@onready var unlock_all_button: Button = $HeaderPanel/UnlockAllButton
@onready var reset_save_button: Button = $HeaderPanel/ResetSaveButton
@onready var story_button: Button = $HeaderPanel/StoryButton
@onready var back_button: Button = $HeaderPanel/BackButton
@onready var stage_grid: GridContainer = $StageGrid

var _card_buttons: Dictionary = {}


func _ready() -> void:
	if AudioManager != null:
		AudioManager.play_music("menu")
	upgrades_button.pressed.connect(func():
		if AudioManager != null:
			AudioManager.play_sfx("ui_click")
		GameManager.go_to_upgrade_tree()
	)
	unlock_all_button.pressed.connect(_on_unlock_all_pressed)
	reset_save_button.pressed.connect(_on_reset_save_pressed)
	story_button.pressed.connect(_on_story_pressed)
	back_button.pressed.connect(_on_back_pressed)
	refresh()


func refresh() -> void:
	var total_stars := GameManager.total_campaign_stars()
	var avail_stars := GameManager.available_stars()
	total_stars_label.text = "%d/15★ (BOSS≥%d★) • %d★ FREE" % [
		total_stars, GameManager.BOSS_REQUIRED_STARS, avail_stars
	]
	upgrades_button.text = "UPGRADES (%d★)" % avail_stars if avail_stars > 0 else "UPGRADES"
	unlock_all_button.text = "ALL OPEN" if GameManager.dev_unlock_all else "UNLOCK ALL"

	for child in stage_grid.get_children():
		stage_grid.remove_child(child)
		child.queue_free()
	_card_buttons.clear()

	for info in GameManager.STAGES:
		var card := _build_stage_card(info)
		stage_grid.add_child(card)


func _build_stage_card(info: Dictionary) -> Panel:
	var stage_id := int(info["id"])
	var implemented := GameManager.is_stage_implemented(stage_id)
	var unlocked := GameManager.is_stage_unlocked(stage_id)
	var best := int(GameManager.best_stars.get(stage_id, 0))
	var untimed := bool(info.get("untimed", false))
	var par := float(info.get("par_seconds", 120.0))
	var thresholds := GameManager.star_thresholds(par)

	var card := Panel.new()
	card.custom_minimum_size = Vector2(302, 86)
	card.add_theme_stylebox_override("panel", _make_card_style(unlocked and implemented))

	var title := Label.new()
	title.position = Vector2(12, 8)
	title.size = Vector2(204, 20)
	title.text = "%02d · %s" % [stage_id, String(info["name"]).to_upper()]
	title.add_theme_color_override("font_color", STYLE_COLOR_BORDER if unlocked else STYLE_COLOR_MUTED)
	title.add_theme_font_size_override("font_size", 11)
	card.add_child(title)

	var detail := Label.new()
	detail.position = Vector2(12, 32)
	detail.size = Vector2(210, 16)
	detail.text = String(info["summary"])
	detail.add_theme_color_override("font_color", STYLE_COLOR_MUTED)
	detail.add_theme_font_size_override("font_size", 9)
	card.add_child(detail)

	var par_label := Label.new()
	par_label.position = Vector2(12, 54)
	par_label.size = Vector2(210, 16)
	if untimed:
		par_label.text = "UNTIMED • 3★ ON CLEAR"
	elif GameManager.best_times.has(stage_id):
		par_label.text = "3★ ≤ %ds • BEST %.1fs" % [thresholds.x, float(GameManager.best_times[stage_id])]
	else:
		par_label.text = "3★ ≤ %ds  |  2★ ≤ %ds" % [thresholds.x, thresholds.y]
	par_label.add_theme_color_override("font_color", STYLE_COLOR_ACCENT if unlocked else STYLE_COLOR_MUTED)
	par_label.add_theme_font_size_override("font_size", 9)
	card.add_child(par_label)

	var stars_label := Label.new()
	stars_label.position = Vector2(218, 8)
	stars_label.size = Vector2(72, 20)
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stars_label.text = _format_stars(best)
	stars_label.add_theme_color_override(
		"font_color", STYLE_COLOR_STAR if best > 0 else STYLE_COLOR_MUTED
	)
	stars_label.add_theme_font_size_override("font_size", 13)
	card.add_child(stars_label)

	var btn := Button.new()
	btn.position = Vector2(218, 48)
	btn.size = Vector2(72, 26)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 10)
	if not implemented:
		btn.text = "SOON"
		btn.disabled = true
	elif not unlocked:
		btn.text = "LOCKED"
		btn.disabled = true
	else:
		btn.text = "RETRY" if best > 0 else "PLAY"
		btn.pressed.connect(func(): _on_play_stage(stage_id))
	card.add_child(btn)
	_card_buttons[stage_id] = btn

	return card


func get_stage_button(stage_id: int) -> Button:
	return _card_buttons.get(stage_id, null) as Button


func _format_stars(earned: int) -> String:
	var out := ""
	for i in 3:
		out += "★" if i < earned else "☆"
	return out


func _make_card_style(active: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = STYLE_COLOR_CARD if active else STYLE_COLOR_CARD_LOCKED
	style.border_color = STYLE_COLOR_BORDER if active else STYLE_COLOR_MUTED
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	return style


func _on_play_stage(stage_id: int) -> void:
	GameManager.go_to_stage(stage_id)


func _on_unlock_all_pressed() -> void:
	GameManager.dev_unlock_all = not GameManager.dev_unlock_all
	refresh()


func _on_reset_save_pressed() -> void:
	GameManager.clear_saved_progress()
	refresh()


func _on_story_pressed() -> void:
	GameManager.go_to_story_intro()


func _on_back_pressed() -> void:
	GameManager.go_to_main_menu()
