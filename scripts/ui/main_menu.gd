class_name MainMenu
extends Control
## Màn hình chính (Engine điều phối chiến dịch): đọc dữ liệu lưu từ GameManager,
## cho phép Continue đúng màn đang mở, New Campaign, Choose Stage hoặc vào TestArena.

@onready var status_label: Label = $CardPanel/LeftColumn/StatusLabel
@onready var stars_label: Label = $CardPanel/LeftColumn/StarsLabel
@onready var continue_button: Button = $CardPanel/ButtonColumn/ContinueButton
@onready var choose_stage_button: Button = $CardPanel/ButtonColumn/ChooseStageButton
@onready var coop_button: Button = $CardPanel/ButtonColumn/CoopButton
@onready var upgrades_button: Button = $CardPanel/ButtonColumn/UpgradesButton
@onready var new_campaign_button: Button = $CardPanel/ButtonColumn/NewCampaignButton
@onready var sandbox_button: Button = $CardPanel/ButtonColumn/SandboxButton
@onready var quit_button: Button = $CardPanel/ButtonColumn/QuitButton


func _ready() -> void:
	if AudioManager != null:
		AudioManager.play_music("menu")
	continue_button.pressed.connect(_on_continue_pressed)
	choose_stage_button.pressed.connect(_on_choose_stage_pressed)
	coop_button.pressed.connect(_on_coop_pressed)
	upgrades_button.pressed.connect(_on_upgrades_pressed)
	new_campaign_button.pressed.connect(_on_new_campaign_pressed)
	sandbox_button.pressed.connect(_on_sandbox_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	refresh()


func refresh() -> void:
	var has_save := GameManager.has_saved_progress()
	var total := GameManager.total_campaign_stars()
	var avail := GameManager.available_stars()
	var target_id := GameManager.continue_stage_id()
	var target_info := GameManager.get_stage_info(target_id)
	var target_name := String(target_info.get("name", "Training Chamber")).to_upper()

	if has_save:
		continue_button.text = "CONTINUE · %02d %s" % [target_id, target_name]
		status_label.text = "ACTIVE SAVE: STAGE %02d / 06" % target_id
		stars_label.text = "STARS: %d / 15 ★  (%d AVAIL)" % [total, avail]
		upgrades_button.text = "UPGRADES (%d ★)" % avail if avail > 0 else "UPGRADES"
		new_campaign_button.visible = true
	else:
		continue_button.text = "START CAMPAIGN"
		status_label.text = "NEW DEPLOYMENT READY"
		stars_label.text = "STARS: 0 / 15 ★"
		upgrades_button.text = "UPGRADES"
		new_campaign_button.visible = false
	if NetworkManager != null and not NetworkManager.disconnect_error.is_empty():
		status_label.text = NetworkManager.disconnect_error
		status_label.add_theme_color_override("font_color", Color("E5173F"))
	else:
		status_label.add_theme_color_override("font_color", Color("26354A"))


func _on_continue_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.continue_campaign()


func _on_choose_stage_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_stage_select()


func _on_coop_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_coop_lobby()


func _on_upgrades_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_upgrade_tree()


func _on_new_campaign_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.start_new_campaign()


func _on_sandbox_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	GameManager.go_to_test_arena()


func _on_quit_pressed() -> void:
	get_tree().quit()
