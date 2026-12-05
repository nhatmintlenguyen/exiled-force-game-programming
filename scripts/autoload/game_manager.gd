extends Node
## GameManager (F-17, F-20): engine điều phối chiến dịch 6 màn theo GDD,
## xếp hạng sao theo thời gian, cây nâng cấp dùng Sao (15★), lưu tiến trình
## xuống đĩa (user://save_progress.cfg) và điều phối chuyển cảnh sạch.

const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const STAGE_SELECT_SCENE := "res://scenes/ui/StageSelectMenu.tscn"
const UPGRADE_TREE_SCENE := "res://scenes/ui/UpgradeTree.tscn"
const COOP_LOBBY_SCENE := "res://scenes/ui/CoopLobby.tscn"
const STORY_INTRO_SCENE := "res://scenes/ui/StoryIntro.tscn"
const TEST_ARENA_SCENE := "res://scenes/stages/TestArena.tscn"
const DEFAULT_SAVE_PATH := "user://save_progress.cfg"
const BOSS_REQUIRED_STARS := 11
const FIRST_COOP_STAGE_ID := 2

const STAGES: Array[Dictionary] = [
	{
		"id": 1,
		"name": "Training Chamber",
		"par_seconds": 120.0,
		"untimed": true,
		"summary": "Onboarding • Stalker & Guncarrier Duel",
		"scene_path": "res://scenes/stages/TrainingChamber.tscn",
	},
	{
		"id": 2,
		"name": "Dropzone Trial",
		"par_seconds": 90.0,
		"untimed": false,
		"summary": "8 Hostiles • 4D / 2D+2G",
		"scene_path": "res://scenes/stages/DropzoneTrial.tscn",
	},
	{
		"id": 3,
		"name": "Crossfire Trenches",
		"par_seconds": 120.0,
		"untimed": false,
		"summary": "10 Hostiles • 4 Pillars • 5D+5G",
		"scene_path": "res://scenes/stages/CrossfireTrenches.tscn",
	},
	{
		"id": 4,
		"name": "Breach & Laser",
		"par_seconds": 120.0,
		"untimed": false,
		"summary": "12 Hostiles • BreakWall Cross + Sniper",
		"scene_path": "res://scenes/stages/BreachAndClear.tscn",
	},
	{
		"id": 5,
		"name": "Fortress Perimeter",
		"par_seconds": 150.0,
		"untimed": false,
		"summary": "15 Hostiles • Labyrinth + Snipers",
		"scene_path": "res://scenes/stages/FortressPerimeter.tscn",
	},
	{
		"id": 6,
		"name": "Colossal Fortress",
		"par_seconds": 180.0,
		"untimed": false,
		"summary": "Boss 200 HP • 2 Phases + Venting",
		"scene_path": "res://scenes/stages/ColossalFortress.tscn",
	},
]

const UPGRADES: Array[Dictionary] = [
	{
		"id": "extended_drum",
		"name": "Extended Drum",
		"branch": "Firepower",
		"cost": 2,
		"description": "Magazine capacity: 4 -> 5 shells",
	},
	{
		"id": "fast_autoloader",
		"name": "Fast-Feed Autoloader",
		"branch": "Firepower",
		"cost": 3,
		"description": "Auto-reload delay: 1.0s -> 0.75s",
	},
	{
		"id": "bigger_shells",
		"name": "Bigger Shells",
		"branch": "Firepower",
		"cost": 3,
		"description": "Main shell damage: 1 -> 2 HP",
	},
	{
		"id": "capacitor_coil",
		"name": "Capacitor Surge Coil",
		"branch": "Survivability",
		"cost": 3,
		"description": "Dash stamina cooldown: 6.0s -> 4.5s",
	},
	{
		"id": "composite_hull",
		"name": "Composite Hull Plate",
		"branch": "Survivability",
		"cost": 2,
		"description": "Max hull integrity: 6 -> 7 HP",
	},
	{
		"id": "demolition_stockpile",
		"name": "Demolition Stockpile",
		"branch": "Survivability",
		"cost": 2,
		"description": "Bomb capacity per stage: 2 -> 3 bombs",
	},
]

var save_path: String = DEFAULT_SAVE_PATH
var auto_save_enabled: bool = true

var best_stars: Dictionary = {}
var best_times: Dictionary = {}
var purchased_upgrades: Array[String] = []
var highest_unlocked_stage: int = 1
var highest_coop_stage_cleared: int = 0
var current_stage_id: int = 0
var has_seen_intro: bool = false
var dev_unlock_all: bool = false


func _ready() -> void:
	load_progress()


func get_stage_info(stage_id: int) -> Dictionary:
	for entry in STAGES:
		if entry["id"] == stage_id:
			return entry
	return {}


func is_stage_implemented(stage_id: int) -> bool:
	var info := get_stage_info(stage_id)
	return not info.is_empty() and not String(info.get("scene_path", "")).is_empty()


func is_stage_unlocked(stage_id: int) -> bool:
	if dev_unlock_all and is_stage_implemented(stage_id):
		return true
	if stage_id < 1 or stage_id > STAGES.size():
		return false
	if stage_id == STAGES.size():
		return highest_unlocked_stage >= STAGES.size() and total_campaign_stars() >= BOSS_REQUIRED_STARS
	return stage_id <= highest_unlocked_stage


func star_thresholds(par_seconds: float) -> Vector2i:
	return Vector2i(int(round(0.75 * par_seconds)), int(round(1.25 * par_seconds)))


func compute_stars(stage_id: int, elapsed_seconds: float) -> int:
	var info := get_stage_info(stage_id)
	if info.is_empty():
		return 0
	if bool(info.get("untimed", false)):
		return 3
	var par := float(info.get("par_seconds", 120.0))
	if elapsed_seconds <= 0.75 * par:
		return 3
	if elapsed_seconds <= 1.25 * par:
		return 2
	return 1


func record_stage_clear(stage_id: int, elapsed_seconds: float, is_coop: bool = false) -> Dictionary:
	var earned := compute_stars(stage_id, elapsed_seconds)
	var prev_best := int(best_stars.get(stage_id, 0))
	var is_new_best := earned > prev_best
	if is_new_best:
		best_stars[stage_id] = earned
	if not best_times.has(stage_id) or elapsed_seconds < float(best_times[stage_id]):
		best_times[stage_id] = elapsed_seconds
	if stage_id >= highest_unlocked_stage and stage_id < STAGES.size():
		highest_unlocked_stage = stage_id + 1
	if is_coop and stage_id >= FIRST_COOP_STAGE_ID and is_stage_implemented(stage_id):
		highest_coop_stage_cleared = maxi(highest_coop_stage_cleared, stage_id)
	if auto_save_enabled:
		save_progress()
	return {
		"stars": earned,
		"best_stars": int(best_stars.get(stage_id, earned)),
		"elapsed": elapsed_seconds,
		"is_new_best": is_new_best,
	}


func mark_intro_seen() -> void:
	has_seen_intro = true
	if auto_save_enabled:
		save_progress()


func total_campaign_stars() -> int:
	var total := 0
	for stage_id in range(1, STAGES.size()):
		total += int(best_stars.get(stage_id, 0))
	return total


func get_upgrade_info(upgrade_id: String) -> Dictionary:
	for entry in UPGRADES:
		if entry["id"] == upgrade_id:
			return entry
	return {}


func has_upgrade(upgrade_id: String) -> bool:
	return upgrade_id in purchased_upgrades


func spent_stars() -> int:
	var total := 0
	for uid in purchased_upgrades:
		var info := get_upgrade_info(uid)
		total += int(info.get("cost", 0))
	return total


func available_stars() -> int:
	return maxi(0, total_campaign_stars() - spent_stars())


func can_purchase_upgrade(upgrade_id: String) -> bool:
	if has_upgrade(upgrade_id):
		return false
	var info := get_upgrade_info(upgrade_id)
	if info.is_empty():
		return false
	return available_stars() >= int(info["cost"])


func purchase_upgrade(upgrade_id: String) -> bool:
	if not can_purchase_upgrade(upgrade_id):
		return false
	purchased_upgrades.append(upgrade_id)
	if auto_save_enabled:
		save_progress()
	return true


func refund_all_upgrades() -> void:
	purchased_upgrades.clear()
	if auto_save_enabled:
		save_progress()


func get_player_modifiers() -> Dictionary:
	return {
		"max_health": 7.0 if has_upgrade("composite_hull") else Constants.PLAYER_MAX_HEALTH,
		"magazine_size": 5 if has_upgrade("extended_drum") else Constants.MAGAZINE_SIZE,
		"reload_duration": 0.75 if has_upgrade("fast_autoloader") else Constants.RELOAD_DURATION,
		"shell_damage": 2.0 if has_upgrade("bigger_shells") else 1.0,
		"dash_recharge": 4.5 if has_upgrade("capacitor_coil") else Constants.DASH_RECHARGE,
		"bomb_capacity": 3 if has_upgrade("demolition_stockpile") else Constants.BOMB_COUNT,
	}


func has_saved_progress() -> bool:
	return has_seen_intro or highest_unlocked_stage > 1 or not best_stars.is_empty() or not purchased_upgrades.is_empty()


func continue_stage_id() -> int:
	var target := clampi(highest_unlocked_stage, 1, STAGES.size())
	while target > 1 and not is_stage_implemented(target):
		target -= 1
	return target


func coop_continue_stage_id() -> int:
	return clampi(highest_coop_stage_cleared + 1, FIRST_COOP_STAGE_ID, STAGES.size())


func save_progress() -> int:
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "highest_unlocked_stage", highest_unlocked_stage)
	cfg.set_value("campaign", "has_seen_intro", has_seen_intro)
	cfg.set_value("coop", "highest_stage_cleared", highest_coop_stage_cleared)
	cfg.set_value("upgrades", "purchased", purchased_upgrades)
	for stage_id in best_stars.keys():
		cfg.set_value("stars", str(stage_id), int(best_stars[stage_id]))
	for stage_id in best_times.keys():
		cfg.set_value("times", str(stage_id), float(best_times[stage_id]))
	return cfg.save(save_path)


func load_progress() -> void:
	best_stars.clear()
	best_times.clear()
	purchased_upgrades.clear()
	highest_unlocked_stage = 1
	highest_coop_stage_cleared = 0
	has_seen_intro = false
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	highest_unlocked_stage = clampi(
		int(cfg.get_value("campaign", "highest_unlocked_stage", 1)),
		1,
		STAGES.size()
	)
	highest_coop_stage_cleared = clampi(int(cfg.get_value("coop", "highest_stage_cleared", 0)), 0, STAGES.size())
	has_seen_intro = bool(cfg.get_value("campaign", "has_seen_intro", false))
	if cfg.has_section("stars"):
		for key in cfg.get_section_keys("stars"):
			var sid := int(key)
			if sid >= 1 and sid <= STAGES.size():
				best_stars[sid] = clampi(int(cfg.get_value("stars", key, 0)), 0, 3)
	if cfg.has_section("times"):
		for key in cfg.get_section_keys("times"):
			var sid := int(key)
			if sid >= 1 and sid <= STAGES.size():
				best_times[sid] = float(cfg.get_value("times", key, 0.0))
	var raw_upgrades = cfg.get_value("upgrades", "purchased", [])
	if raw_upgrades is Array:
		for uid in raw_upgrades:
			var uid_str := String(uid)
			if not get_upgrade_info(uid_str).is_empty() and uid_str not in purchased_upgrades:
				purchased_upgrades.append(uid_str)


func reset_progress() -> void:
	best_stars.clear()
	best_times.clear()
	purchased_upgrades.clear()
	highest_unlocked_stage = 1
	highest_coop_stage_cleared = 0
	current_stage_id = 0
	has_seen_intro = false
	dev_unlock_all = false


func clear_saved_progress() -> void:
	reset_progress()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


func _cleanup_active_projectiles() -> void:
	if ObjectPoolManager == null:
		return
	for shell in ObjectPoolManager.active_projectiles.duplicate():
		ObjectPoolManager.release(shell)


func go_to_main_menu() -> void:
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func go_to_stage(stage_id: int) -> bool:
	var info := get_stage_info(stage_id)
	var scene_path := String(info.get("scene_path", ""))
	if scene_path.is_empty():
		return false
	current_stage_id = stage_id
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(scene_path)
	return true


func continue_campaign() -> void:
	if not has_seen_intro and highest_unlocked_stage == 1 and best_stars.is_empty():
		go_to_story_intro()
		return
	var target := continue_stage_id()
	if not go_to_stage(target):
		go_to_stage_select()


func start_new_campaign() -> void:
	clear_saved_progress()
	go_to_story_intro()


func retry_current_stage() -> bool:
	if current_stage_id > 0:
		return go_to_stage(current_stage_id)
	_cleanup_active_projectiles()
	get_tree().reload_current_scene()
	return true


func go_to_stage_select() -> void:
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(STAGE_SELECT_SCENE)


func go_to_upgrade_tree() -> void:
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(UPGRADE_TREE_SCENE)


func go_to_coop_lobby() -> void:
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(COOP_LOBBY_SCENE)


func go_to_story_intro() -> void:
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(STORY_INTRO_SCENE)


func go_to_test_arena() -> void:
	current_stage_id = 0
	_cleanup_active_projectiles()
	get_tree().change_scene_to_file(TEST_ARENA_SCENE)
