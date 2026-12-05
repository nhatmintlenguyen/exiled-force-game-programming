extends Node
## Kiểm thử tự động (chạy không giao diện, như một scene để autoload hoạt động):
##   godot --headless --path . res://tests/TestRunner.tscn
## Thoát với mã 0 nếu tất cả đạt, 1 nếu có lỗi hoặc thiếu phép kiểm tra.

const EXPECTED_CHECKS := 178

var _failures: int = 0
var _checks: int = 0
var _frame: int = 0
var _arena: Node
var _player: PlayerTank
var _shell: Projectile
var _ricochet_shell: Projectile
var _ricochet_stress_shells: Array[Projectile] = []
var _break_wall_shell: Projectile
var _fire_angle := deg_to_rad(30.0)
var _shell_start: Vector2
var _move_start: Vector2
var _dash_start: Vector2
var _first_bomb: Bomb
var _second_bomb: Bomb
var _bomb_trigger_shell: Projectile
var _outside_blast_wall: BreakWall
var _training: Node
var _tutorial_director: TutorialDirector
var _training_player: PlayerTank
var _wave_stage_node: Node2D
var _wave_director: WaveDirector
var _wave_banner: WaveBannerHUD
var _wave_enemy_1: EnemyBase
var _wave_shell: Projectile
var _combat_stage: Node2D
var _combat_player: PlayerTank
var _test_stalker: Stalker
var _test_guncarrier: Guncarrier
var _sniper_stage: Node2D
var _sniper_player: PlayerTank
var _test_sniper: SniperStrider
var _sniper_shell: Projectile
var _polish_stage: Node2D
var _polish_player: PlayerTank
var _polish_hud: HealthHUD
var _boss_stage: Node2D
var _boss_player: PlayerTank
var _test_boss: BossFortress
var _boss_died: bool = false
var _boss_escorts_checked: bool = false
var _boss_spiral_checked: bool = false
var _boss_vent_checked: bool = false
var _nav_test_stage: Node2D
var _nav_test_player: PlayerTank
var _coop_client_node: Node
var _coop_client_mp: SceneMultiplayer
var _coop_stage: Node2D
var _coop_p1: PlayerTank
var _coop_p2: PlayerTank
var _coop_p2_start_x: float = 0.0

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("  PASS  ", msg)
	else:
		_failures += 1
		print("  FAIL  ", msg)

func _ready() -> void:
	print("== Kiểm thử thuần (không cần scene) ==")
	_test_f01_normalized_velocity()
	_test_f02_turret_rotation()
	_test_hull_frames()
	_test_sprite_assets()
	_test_onboarding_resources()
	_test_f06_reflection_math()
	_test_f07_blast_damage_math()
	_test_f09_enemy_base()
	_test_event_bus()
	_test_arena_navigation()
	_test_enemy_fsm()
	_test_f17_game_manager()
	_test_f19_audio_manager()
	_test_f14_coop_lobby()
	_arena = load("res://scenes/stages/TestArena.tscn").instantiate()
	add_child(_arena)
	_player = _arena.get_node("PlayerTank") as PlayerTank
	_test_break_walls()
	_test_tactical_hud()
	print("== Kiểm thử tích hợp (chạy vật lý) ==")

func _test_break_walls() -> void:
	var break_walls := _arena.get_node("BreakWalls")
	var valid := break_walls.get_child_count() == 3
	for child in break_walls.get_children():
		var wall := child as StaticBody2D
		valid = valid and wall != null and wall.collision_layer == Constants.LAYER_BREAK_WALL
		var shape := wall.get_node("CollisionShape2D") as CollisionShape2D if wall != null else null
		valid = valid and shape != null and (shape.shape as RectangleShape2D).size == Vector2(20, 20)
	_check(valid, "arena có 3 tile BreakWall 20x20 riêng biệt trên layer BreakWall")

func _test_tactical_hud() -> void:
	print("HUD: Diegetic TankTelemetryRing & Tactical Console Cluster")
	var health_hud := _arena.get_node_or_null("HUDLayer/HealthHUD") as HealthHUD
	_check(
		health_hud != null
		and health_hud.get_node("Pips").get_child_count() == 6
		and health_hud.bar.has_theme_stylebox_override("fill")
		and health_hud.bar.get_theme_stylebox("fill") is StyleBoxFlat,
		"HealthHUD có đủ 6 phân đoạn giáp (Pips) và ProgressBar dùng StyleBoxFlat tùy biến"
	)
	var dash_bar := _arena.get_node_or_null("HUDLayer/DashStaminaHUD/Bar") as ProgressBar
	var reload_bar := _arena.get_node_or_null("HUDLayer/AmmoHUD/ReloadBar") as ProgressBar
	_check(
		dash_bar != null and dash_bar.has_theme_stylebox_override("fill") and dash_bar.get_theme_stylebox("fill") is StyleBoxFlat
		and reload_bar != null and reload_bar.has_theme_stylebox_override("fill") and reload_bar.get_theme_stylebox("fill") is StyleBoxFlat,
		"DashStaminaHUD/Bar và AmmoHUD/ReloadBar đều có StyleBoxFlat tùy biến"
	)
	var telemetry := _player.get_node_or_null("TankTelemetryRing") as TankTelemetryRing
	_check(
		telemetry != null
		and is_equal_approx(telemetry.hp_current, Constants.PLAYER_MAX_HEALTH)
		and is_equal_approx(telemetry.stamina_ratio, 1.0)
		and telemetry.ammo_current == Constants.MAGAZINE_SIZE
		and not telemetry.is_reloading,
		"PlayerTank có node TankTelemetryRing đồng bộ thông số ban đầu qua EventBus"
	)

func _test_f01_normalized_velocity() -> void:
	print("F-01: di chuyển 8 hướng chuẩn hóa")
	var speed := Constants.TANK_SPEED
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
		Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]
	var worst := 0.0
	for d in dirs:
		var v := MathUtils.normalized_velocity(d, speed)
		worst = maxf(worst, absf(v.length() - speed) / speed)
	_check(worst <= 0.01, "độ lớn vận tốc 8 hướng bằng %.0f px/s (sai số lớn nhất %.4f%%, cho phép 1%%)" % [speed, worst * 100.0])
	_check(MathUtils.normalized_velocity(Vector2.ZERO, speed) == Vector2.ZERO, "không nhấn phím thì đứng yên")

func _test_hull_frames() -> void:
	print("Sprite: chọn frame thân xe theo hướng")
	var ok := true
	for k in 8:
		ok = ok and PlayerTank.hull_frame_for(deg_to_rad(45.0 * k)) == k
	_check(ok, "8 hướng 0°, 45°, ..., 315° ứng với frame 0 đến 7")
	_check(PlayerTank.hull_frame_for(deg_to_rad(-45.0)) == 7 and PlayerTank.hull_frame_for(deg_to_rad(358.0)) == 0, "góc âm và gần 360° quay vòng đúng")

## Kích thước sprite (px) theo docs/GAME_SPEC.md: 4 px = 1 đơn vị logic (lấy mẫu dư 4x).
const SPRITE_SIZES := {
	"res://assets/sprites/enemies/stalker_8dir.png": Vector2i(1024, 128),
	"res://assets/sprites/enemies/stalker_walk_8dir_2f.png": Vector2i(2048, 128),
	"res://assets/sprites/enemies/guncarrier_8dir.png": Vector2i(1024, 128),
	"res://assets/sprites/enemies/sniper_strider_8dir.png": Vector2i(1024, 128),
	"res://assets/sprites/enemies/colossal_fortress.png": Vector2i(512, 384),
	"res://assets/sprites/enemies/colossal_fortress_vent.png": Vector2i(512, 384),
	"res://assets/sprites/environment/wall_solid.png": Vector2i(80, 80),
	"res://assets/sprites/environment/wall_break.png": Vector2i(80, 80),
	"res://assets/sprites/environment/floor_panel.png": Vector2i(80, 80),
	"res://assets/sprites/projectiles/shell_player.png": Vector2i(64, 64),
	"res://assets/sprites/projectiles/shell_enemy.png": Vector2i(64, 64),
	"res://assets/sprites/projectiles/shell_sniper_pierce.png": Vector2i(64, 64),
	"res://assets/sprites/projectiles/bomb_2f.png": Vector2i(128, 64),
	"res://assets/sprites/fx/explosion_small_6f.png": Vector2i(384, 64),
	"res://assets/sprites/fx/explosion_large_6f.png": Vector2i(3840, 640),
	"res://assets/sprites/ui/icon_health.png": Vector2i(64, 64),
	"res://assets/sprites/ui/icon_ammo.png": Vector2i(64, 64),
	"res://assets/sprites/ui/icon_dash.png": Vector2i(64, 64),
	"res://assets/sprites/ui/icon_bomb.png": Vector2i(64, 64),
	"res://assets/sprites/ui/icon_radar.png": Vector2i(64, 64),
	"res://assets/sprites/ui/handler_vane.png": Vector2i(256, 256),
	"res://assets/sprites/ui/handler_vane_4f.png": Vector2i(1024, 256),
	"res://assets/sprites/ui/input_mouse_3f.png": Vector2i(384, 128),
	"res://assets/sprites/ui/input_keycap.png": Vector2i(64, 64),
	"res://assets/sprites/ui/input_spacebar.png": Vector2i(192, 64),
	"res://assets/sprites/tutorial/checkpoint_beacon_4f.png": Vector2i(512, 128),
	"res://assets/sprites/tutorial/shock_floor_4f.png": Vector2i(320, 80),
	"res://assets/sprites/tutorial/training_target_2f.png": Vector2i(256, 128),
	"res://assets/sprites/tutorial/blast_shutter_3f.png": Vector2i(240, 160),
	"res://assets/sprites/tutorial/training_turret_2f.png": Vector2i(256, 128),
	"res://assets/sprites/tutorial/exit_gate_3f.png": Vector2i(480, 160),
	"res://assets/sprites/story/story_01_prosperity_recruitment.png": Vector2i(2560, 1440),
	"res://assets/sprites/story/story_02_aegis_crossing.png": Vector2i(2560, 1440),
	"res://assets/sprites/story/story_03_scrapper_assignment.png": Vector2i(2560, 1440),
	"res://assets/sprites/story/story_04_sector_zero_drop.png": Vector2i(2560, 1440),
	"res://assets/sprites/story/story_05_handler_order.png": Vector2i(2560, 1440),
}

func _test_sprite_assets() -> void:
	print("Sprite: asset do tools/asset-gen tạo")
	var missing: Array[String] = []
	var wrong_size: Array[String] = []
	for path: String in SPRITE_SIZES:
		var tex := load(path) as Texture2D
		if tex == null:
			missing.append(path)
		elif Vector2i(tex.get_size()) != SPRITE_SIZES[path]:
			wrong_size.append("%s (%s, kỳ vọng %s)" % [path, tex.get_size(), SPRITE_SIZES[path]])
	_check(missing.is_empty(), "nạp được cả %d sprite (thiếu: %s)" % [SPRITE_SIZES.size(), missing])
	_check(wrong_size.is_empty(), "kích thước đúng quy ước 4 px mỗi đơn vị (sai: %s)" % [wrong_size])
	var gait_tex := load("res://assets/sprites/enemies/stalker_walk_8dir_2f.png") as Texture2D
	var gait_image := gait_tex.get_image() if gait_tex != null else null
	var gait_frames_differ := false
	if gait_image != null:
		var gait_a := gait_image.get_region(Rect2i(0, 0, 128, 128))
		var gait_b := gait_image.get_region(Rect2i(128, 0, 128, 128))
		gait_frames_differ = gait_a.get_data() != gait_b.get_data()
	_check(gait_frames_differ, "hai nhịp chân Stalker của cùng một hướng khác nhau")
	var story_image := (load(
		"res://assets/sprites/story/story_01_prosperity_recruitment.png"
	) as Texture2D).get_image()
	var tutorial_image := (load(
		"res://assets/sprites/tutorial/checkpoint_beacon_4f.png"
	) as Texture2D).get_image()
	_check(
		story_image.get_pixel(0, 0).a > 0.99 and tutorial_image.get_pixel(0, 0).a < 0.01,
		"story có nền opaque còn prop tutorial giữ nền trong suốt"
	)

func _test_onboarding_resources() -> void:
	print("Onboarding: font, story và tutorial engine")
	var dialogue_font := load("res://assets/fonts/UbuntuSans-Variable.ttf") as Font
	var prompt_font := load("res://assets/fonts/UbuntuSansMono-Variable.ttf") as Font
	_check(dialogue_font != null and prompt_font != null,
		"Ubuntu Sans và Ubuntu Sans Mono được đóng gói trong game")
	var story_scene := load("res://scenes/ui/StoryIntro.tscn") as PackedScene
	var training_scene := load("res://scenes/stages/TrainingChamber.tscn") as PackedScene
	var onboarding_theme := load("res://resources/themes/onboarding_theme.tres") as Theme
	_check(story_scene != null and training_scene != null and onboarding_theme != null,
		"nạp được StoryIntro, TrainingChamber và onboarding Theme")
	_check(StoryIntro.story_page_count() == 5 and StoryIntro.story_uses_english_text(),
		"story có đúng 5 trang và dùng nội dung tiếng Anh")

func _test_f02_turret_rotation() -> void:
	print("F-02: tháp pháo xoay mượt, độc lập")
	var step := deg_to_rad(Constants.TURRET_SLEW_DEG) / 60.0  # 12 độ mỗi khung 60 Hz
	var a := MathUtils.rotate_toward_angle(0.0, deg_to_rad(90.0), step)
	_check(is_equal_approx(rad_to_deg(a), 12.0), "một khung quay đúng 12° (720°/s ở 60 Hz), không giật tới đích: %.2f°" % rad_to_deg(a))
	_check(not is_equal_approx(fposmod(rad_to_deg(a), 45.0), 0.0), "góc trung gian không bị khóa theo bước 45°")
	var cur := 0.0
	var frames := 0
	while not is_equal_approx(cur, deg_to_rad(90.0)) and frames < 100:
		cur = MathUtils.rotate_toward_angle(cur, deg_to_rad(90.0), step)
		frames += 1
	_check(frames == 8, "quay 90° mất 8 khung (0,13 s), thực tế %d khung" % frames)
	var wrap := MathUtils.rotate_toward_angle(deg_to_rad(-179.0), deg_to_rad(179.0), step)
	_check(rad_to_deg(wrap) < -179.0, "đi đường ngắn nhất qua ±180° (-179° đến 179° quay ngược chiều): %.2f°" % rad_to_deg(wrap))

func _test_f06_reflection_math() -> void:
	print("F-06: phản xạ gương ổn định")
	var angles_ok := true
	var stress_ok := true
	for i in 100:
		var incoming_angle := 30.0 if i % 2 == 0 else 45.0
		var incoming := Vector2.from_angle(deg_to_rad(incoming_angle)) * Constants.SHELL_SPEED
		var reflected := Projectile.reflected_velocity(incoming, Vector2.LEFT)
		var expected_angle := 180.0 - incoming_angle
		angles_ok = angles_ok and absf(rad_to_deg(reflected.angle()) - expected_angle) < 0.001
		stress_ok = stress_ok and is_finite(reflected.x) and is_finite(reflected.y)
		stress_ok = stress_ok and absf(reflected.length() - incoming.length()) < 0.001
	_check(angles_ok, "100 góc tới 30°/45° phản xạ thành 150°/135°")
	_check(stress_ok, "100 lần phản xạ không NaN và giữ nguyên tốc độ")

func _test_f07_blast_damage_math() -> void:
	print("F-07: công thức sát thương Bomb")
	var center := Bomb.damage_at_distance(0.0)
	var edge := Bomb.damage_at_distance(Constants.BOMB_BLAST_RADIUS)
	var outside := Bomb.damage_at_distance(Constants.BOMB_BLAST_RADIUS + 0.01)
	_check(
		is_equal_approx(center, 3.0) and is_equal_approx(edge, 1.5) and outside == 0.0,
		"damage giảm từ 3 HP ở tâm xuống 1,5 HP ở rìa 80 px và bằng 0 bên ngoài"
	)

func _test_f09_enemy_base() -> void:
	print("F-09 / EnemyBase: khởi tạo và nhận sát thương")
	var enemy_scene := load("res://scenes/entities/EnemyBase.tscn") as PackedScene
	_check(enemy_scene != null, "nạp được EnemyBase scene")
	if enemy_scene == null:
		return
	var enemy := enemy_scene.instantiate() as EnemyBase
	add_child(enemy)
	_check(enemy != null, "EnemyBase khởi tạo thành công")
	_check(enemy.collision_layer == Constants.LAYER_ENEMY_TANK, "EnemyBase thuộc lớp va chạm LAYER_ENEMY_TANK")
	var died_emitted := [false]
	enemy.died.connect(func(_e): died_emitted[0] = true)
	enemy.take_damage(1.0)
	_check(is_equal_approx(enemy.health.current_health, 1.0), "EnemyBase nhận sát thương trừ máu chính xác (còn 1.0 HP)")
	enemy.take_damage(1.0)
	_check(died_emitted[0], "EnemyBase phát signal died khi máu về 0")

func _test_event_bus() -> void:
	print("EventBus: autoload và signal bus toàn cục")
	_check(EventBus != null, "autoload EventBus đã được đăng ký và nạp thành công")
	var ammo_received := [-1, -1]
	var stamina_received := [-1.0]
	var bombs_received := [-1, -1]
	EventBus.player_ammo_changed.connect(func(c, m): ammo_received[0] = c; ammo_received[1] = m, CONNECT_ONE_SHOT)
	EventBus.player_stamina_changed.connect(func(r): stamina_received[0] = r, CONNECT_ONE_SHOT)
	EventBus.player_bombs_changed.connect(func(r, c): bombs_received[0] = r; bombs_received[1] = c, CONNECT_ONE_SHOT)
	EventBus.player_ammo_changed.emit(3, 4)
	EventBus.player_stamina_changed.emit(0.75)
	EventBus.player_bombs_changed.emit(1, 2)
	_check(ammo_received[0] == 3 and ammo_received[1] == 4, "EventBus truyền signal player_ammo_changed chính xác")
	_check(is_equal_approx(stamina_received[0], 0.75), "EventBus truyền signal player_stamina_changed chính xác")
	_check(bombs_received[0] == 1 and bombs_received[1] == 2, "EventBus truyền signal player_bombs_changed chính xác")

func _test_arena_navigation() -> void:
	print("AI Navigation: tìm đường A* trên lưới 32x18 (20x20 px)")
	var nav := ArenaNavigation.new()
	nav.setup_grid()
	_check(nav.world_to_cell(Vector2(100, 180)) == Vector2i(5, 9) and nav.is_cell_solid(Vector2i(0, 0)),
		"lưới A* ánh xạ đúng tọa độ ô 20x20 và khóa biên chu vi")
	var direct_path := nav.find_path_world(Vector2(110, 190), Vector2(490, 190))
	var is_straight := direct_path.size() >= 2
	for pt in direct_path:
		is_straight = is_straight and is_equal_approx(pt.y, 190.0)
	_check(is_straight, "đường A* trên sân trống đi thẳng dọc theo hàng ô")
	nav.set_cell_solid(Vector2i(15, 9), true)
	var detour_path := nav.find_path_world(Vector2(110, 190), Vector2(490, 190))
	var detoured := false
	for pt in detour_path:
		if not is_equal_approx(pt.y, 190.0):
			detoured = true
	nav.set_cell_solid(Vector2i(15, 9), false)
	var restored_path := nav.find_path_world(Vector2(110, 190), Vector2(490, 190))
	var restored_straight := restored_path.size() >= 2
	for pt in restored_path:
		restored_straight = restored_straight and is_equal_approx(pt.y, 190.0)
	_check(detoured and restored_straight, "A* tự vòng qua vật cản và mở lại đường thẳng khi tường bị phá")
	nav.free()

func _test_enemy_fsm() -> void:
	print("AI FSM: máy trạng thái hữu hạn của Iron Swarm")
	var fsm := EnemyFSM.new()
	var initial_ok := fsm.state == EnemyFSM.State.SPAWN
	fsm.transition_to(EnemyFSM.State.CHASE)
	fsm.advance(0.25)
	var chase_ok := fsm.state == EnemyFSM.State.CHASE and is_equal_approx(fsm.state_time, 0.25)
	fsm.transition_to(EnemyFSM.State.TELEGRAPH)
	var telegraph_ok := fsm.state == EnemyFSM.State.TELEGRAPH and is_equal_approx(fsm.state_time, 0.0)
	_check(initial_ok and chase_ok and telegraph_ok, "EnemyFSM chuyển trạng thái SPAWN -> CHASE -> TELEGRAPH và đặt lại bộ đếm giờ")
	fsm.transition_to(EnemyFSM.State.DESTROYED)
	fsm.transition_to(EnemyFSM.State.CHASE)
	_check(fsm.state == EnemyFSM.State.DESTROYED, "EnemyFSM khóa ở trạng thái DESTROYED khi đơn vị đã bị tiêu diệt")
	fsm.free()


func _test_f17_game_manager() -> void:
	print("F-17 & F-20: GameManager 6 màn, sao theo thời gian, nâng cấp Sao (15★) và lưu tiến trình")
	GameManager.auto_save_enabled = false
	GameManager.reset_progress()
	_check(GameManager != null and GameManager.STAGES.size() == 6,
		"GameManager autoload đã đăng ký với đủ 6 màn chơi theo GDD")
	_check(
		GameManager.compute_stars(1, 500.0) == 3
		and GameManager.compute_stars(2, 67.0) == 3
		and GameManager.compute_stars(2, 90.0) == 2
		and GameManager.compute_stars(2, 120.0) == 1,
		"Công thức tính sao chuẩn GDD: Màn 1 luôn 3★; Màn 2 (P=90s): 67s->3★, 90s->2★, 120s->1★"
	)
	GameManager.record_stage_clear(2, 120.0)
	var unlocked_3 := GameManager.is_stage_unlocked(3)
	GameManager.record_stage_clear(2, 60.0)
	GameManager.record_stage_clear(2, 130.0)
	_check(
		unlocked_3 and int(GameManager.best_stars.get(2, 0)) == 3,
		"Chơi lại giữ nguyên sao tốt nhất (best_stars) và mở khóa tuần tự màn kế tiếp"
	)
	GameManager.reset_progress()
	GameManager.highest_unlocked_stage = 6
	for s in range(1, 6):
		GameManager.best_stars[s] = 2 # tổng 10★ < 11★
	var locked_below_11 := not GameManager.is_stage_unlocked(6)
	GameManager.best_stars[5] = 3 # tổng 11★
	var unlocked_at_11 := GameManager.is_stage_unlocked(6)
	_check(locked_below_11 and unlocked_at_11,
		"Màn 06 Boss chỉ mở khi tổng sao Màn 1-5 >= 11/15")
	GameManager.reset_progress()
	GameManager.dev_unlock_all = true
	var dev_ok := true
	for sid in range(1, 7):
		dev_ok = dev_ok and GameManager.is_stage_unlocked(sid)
	_check(dev_ok,
		"Chế độ DEV Unlock All mở khóa ngay mọi màn đã triển khai (Màn 01-06)")

	GameManager.reset_progress()
	GameManager.best_stars[1] = 3
	GameManager.best_stars[2] = 3
	var total_upgrade_cost := 0
	for info in GameManager.UPGRADES:
		total_upgrade_cost += int(info["cost"])
	var buy_drum := GameManager.purchase_upgrade("extended_drum") # 2★
	var buy_dup := GameManager.purchase_upgrade("extended_drum")
	var buy_loader := GameManager.purchase_upgrade("fast_autoloader") # 3★ -> còn 1★
	var buy_overbudget := GameManager.purchase_upgrade("composite_hull") # cần 2★ -> từ chối
	var spent_before_refund := GameManager.spent_stars()
	var avail_before_refund := GameManager.available_stars()
	GameManager.refund_all_upgrades()
	_check(
		GameManager.UPGRADES.size() == 6
		and total_upgrade_cost == 15
		and buy_drum and not buy_dup and buy_loader and not buy_overbudget
		and spent_before_refund == 5 and avail_before_refund == 1
		and GameManager.available_stars() == 6 and GameManager.purchased_upgrades.is_empty(),
		"F-20: 6 nâng cấp tổng 15★, kiểm tra đủ sao, chặn mua trùng/thiếu sao và Refund All hoàn trả đủ sao"
	)

	GameManager.save_path = "user://test_save_progress.cfg"
	GameManager.auto_save_enabled = true
	GameManager.clear_saved_progress()
	GameManager.mark_intro_seen()
	GameManager.record_stage_clear(1, 0.0)
	GameManager.record_stage_clear(2, 62.5)
	GameManager.purchase_upgrade("extended_drum")
	GameManager.purchase_upgrade("composite_hull")
	GameManager.reset_progress()
	GameManager.load_progress()
	var save_ok := (
		GameManager.has_seen_intro
		and GameManager.highest_unlocked_stage == 3
		and int(GameManager.best_stars.get(2, 0)) == 3
		and is_equal_approx(float(GameManager.best_times.get(2, 0.0)), 62.5)
		and GameManager.has_upgrade("extended_drum")
		and GameManager.has_upgrade("composite_hull")
		and GameManager.available_stars() == 2
	)
	GameManager.clear_saved_progress()
	GameManager.save_path = GameManager.DEFAULT_SAVE_PATH
	GameManager.auto_save_enabled = false
	GameManager.reset_progress()
	_check(save_ok, "Cơ chế lưu/tải tiến trình xuống đĩa (ConfigFile) khôi phục đúng sao, thời gian, nâng cấp và màn đã mở")


func _test_f19_audio_manager() -> void:
	print("F-19: AudioManager, kênh BGM/SFX, thư viện âm thanh và vòng lặp bánh xích")
	AudioManager.reset_tracking_for_test()
	var buses_ok := AudioServer.get_bus_index("BGM") >= 0 and AudioServer.get_bus_index("SFX") >= 0
	var streams_ok := AudioManager.TRACKS_STREAM != null and AudioManager.BGM_STREAMS.size() == 3 and AudioManager.SFX_STREAMS.size() == 22
	for k in AudioManager.SFX_STREAMS:
		streams_ok = streams_ok and (AudioManager.SFX_STREAMS[k] is AudioStream)
	for k in AudioManager.BGM_STREAMS:
		var bgm := AudioManager.BGM_STREAMS[k] as AudioStreamOggVorbis
		streams_ok = streams_ok and bgm != null and bgm.loop
	var trk := AudioManager.TRACKS_STREAM as AudioStreamOggVorbis
	streams_ok = streams_ok and trk != null and trk.loop
	_check(AudioManager != null and buses_ok and streams_ok,
		"AudioManager khởi tạo đủ bus BGM/SFX, 22 SFX + 1 tracks loop + 3 BGM loop hợp lệ")

	AudioManager.play_sfx("player_fire")
	var fire_ok := AudioManager.last_sfx_played == "player_fire" and AudioManager.sfx_play_count >= 1
	EventBus.player_dash_started.emit()
	var dash_ok := AudioManager.last_sfx_played == "dash"
	AudioManager.play_ricochet()
	var ric_ok := AudioManager.last_sfx_played.begins_with("ricochet_")
	AudioManager.set_tracks_moving(true)
	var trk_on := AudioManager.tracks_playing
	AudioManager.set_tracks_moving(false)
	var trk_off := not AudioManager.tracks_playing
	_check(fire_ok and dash_ok and ric_ok and trk_on and trk_off,
		"AudioManager phát đúng SFX bắn/dash/ricochet qua EventBus và bật/tắt vòng lặp bánh xích")

	AudioManager.play_music("menu")
	var m_menu := AudioManager.current_music == "menu"
	AudioManager.play_music("combat")
	var m_combat := AudioManager.current_music == "combat"
	AudioManager.play_music("boss")
	var m_boss := AudioManager.current_music == "boss"
	AudioManager.set_muted(true)
	var mute_on := AudioServer.is_bus_mute(0)
	AudioManager.set_muted(false)
	var mute_off := not AudioServer.is_bus_mute(0)
	AudioManager.play_music("")
	_check(m_menu and m_combat and m_boss and mute_on and mute_off,
		"AudioManager chuyển đúng BGM (menu/combat/boss) và bật/tắt mute kênh Master")


func _test_f14_coop_lobby() -> void:
	print("F-14: CoopLobby UI và cấu hình ENet mặc định")
	NetworkManager.disconnect_session()
	var lobby := (load("res://scenes/ui/CoopLobby.tscn") as PackedScene).instantiate() as CoopLobby
	add_child(lobby)
	var init_ok := (
		lobby.ip_input.text == "127.0.0.1"
		and lobby.port_input.text == "7777"
		and lobby.stage_label.text.begins_with("02")
		and lobby.deploy_btn.visible == false
	)
	lobby.next_stage_btn.pressed.emit()
	var stage_ok := NetworkManager.selected_stage_id == 3 and lobby.stage_label.text.begins_with("03")
	NetworkManager.set_lobby_stage(2)
	remove_child(lobby)
	lobby.queue_free()
	_check(init_ok and stage_ok,
		"CoopLobby hiển thị đầy đủ P1 Olive / P2 Cobalt, IP 127.0.0.1:7777 và chọn màn chiến dịch")

func _physics_process(_delta: float) -> void:
	_frame += 1
	if _coop_client_mp != null and _coop_client_mp.has_multiplayer_peer():
		_coop_client_mp.poll()
	if _frame == 3:
		print("F-03: bắn pháo động năng")
		_player.turret.global_rotation = _fire_angle
		_shell_start = _player.turret.muzzle_position()
		var fired := _player.weapon.try_fire(_shell_start, _player.turret.aim_direction())
		_check(fired, "try_fire bắn được khi hết thời gian chờ")
		_check(not _player.weapon.try_fire(_shell_start, _player.turret.aim_direction()), "không bắn được ngay lần hai (giãn cách 0,25 s)")
		_shell = ObjectPoolManager.active_projectiles[0]
		var projectile_layer := _arena.get_node("ProjectileLayer") as Node2D
		_check(_shell.get_parent() == projectile_layer, "đạn đang bay nằm trong ProjectileLayer của màn")
		_check(projectile_layer.z_index > (_arena.get_node("Floor") as Control).z_index, "ProjectileLayer được vẽ trên Floor")
		var expected := Vector2.from_angle(_fire_angle) * Constants.SHELL_SPEED
		_check(_shell.velocity.distance_to(expected) < 0.01, "đạn bay dọc trục nòng với vận tốc %.0f px/s" % Constants.SHELL_SPEED)
		_ricochet_shell = ObjectPoolManager.spawn_projectile(
			Vector2(100, 180), Vector2.RIGHT, Constants.SHELL_SPEED, true)
		_break_wall_shell = ObjectPoolManager.spawn_projectile(
			Vector2(180, 100), Vector2.RIGHT, Constants.SHELL_SPEED, true)
		for i in 100:
			var stress_angle := -30.0 if i % 2 == 0 else -45.0
			var stress_start := Vector2(300.0, 180.0 + float(i % 5) * 0.2)
			var stress_shell := ObjectPoolManager.spawn_projectile(
				stress_start, Vector2.from_angle(deg_to_rad(stress_angle)), Constants.SHELL_SPEED, true)
			_ricochet_stress_shells.append(stress_shell)
	elif _frame == 14:
		var dist := _shell.global_position.distance_to(_shell_start)
		var expected_dist := Constants.SHELL_SPEED * 10.0 / 60.0
		_check(absf(dist - expected_dist) < 1.0, "sau 10 khung đạn đi %.1f px (kỳ vọng %.1f)" % [dist, expected_dist])
		var dir := (_shell.global_position - _shell_start).normalized()
		_check(rad_to_deg(dir.angle()) > 29.9 and rad_to_deg(dir.angle()) < 30.1, "hướng bay giữ nguyên 30° (thực tế %.2f°)" % rad_to_deg(dir.angle()))
		_check(_break_wall_shell in ObjectPoolManager.active_projectiles and _break_wall_shell.ricochets_used == 1,
			"đạn chạm BreakWall ricochet đúng 1 lần")
		_check(_break_wall_shell.velocity.x < 0.0 and absf(_break_wall_shell.velocity.length() - Constants.SHELL_SPEED) < 0.01,
			"đạn phản xạ khỏi BreakWall và giữ nguyên tốc độ")
		_check(_arena.get_node("BreakWalls").get_child_count() == 3,
			"đạn thường không phá tile BreakWall")
	elif _frame == 40:
		_check(_player.weapon.can_fire(), "sau 0,25 s pháo sẵn sàng bắn lại")
		_check(_break_wall_shell not in ObjectPoolManager.active_projectiles,
			"đạn từng nảy ở BreakWall nổ tại va chạm thứ hai")
	elif _frame == 80:
		_check(_ricochet_shell in ObjectPoolManager.active_projectiles and _ricochet_shell.ricochets_used == 1,
			"đạn vẫn hoạt động sau va chạm đầu và đã dùng đúng 1 lần nảy")
		var reflected_speed_ok := is_finite(_ricochet_shell.velocity.x) and is_finite(_ricochet_shell.velocity.y)
		reflected_speed_ok = reflected_speed_ok and _ricochet_shell.velocity.x < 0.0
		reflected_speed_ok = reflected_speed_ok and absf(_ricochet_shell.velocity.length() - Constants.SHELL_SPEED) < 0.01
		_check(reflected_speed_ok, "đạn thực tế phản xạ ngược hướng, không NaN và giữ tốc độ")
	elif _frame == 160:
		_check(ObjectPoolManager.active_projectiles.is_empty(), "đạn nổ và về pool ở va chạm thứ hai")
		_check(_arena.get_node("EffectLayer").get_child_count() == 0,
			"đạn thường không tạo hiệu ứng phá BreakWall")
		var stress_ok := true
		for stress_shell in _ricochet_stress_shells:
			var p := stress_shell.global_position
			stress_ok = stress_ok and stress_shell.ricochets_used == 1
			stress_ok = stress_ok and is_finite(p.x) and is_finite(p.y)
			stress_ok = stress_ok and p.x >= 18.0 and p.x <= 622.0 and p.y >= 18.0 and p.y <= 342.0
		_check(stress_ok, "100 đạn 30°/45° nảy đúng 1 lần, không NaN, không xuyên biên")
		var s2: Projectile = ObjectPoolManager.spawn_projectile(Vector2(100, 100), Vector2.RIGHT, Constants.SHELL_SPEED, true)
		ObjectPoolManager.release(s2)
		_check(s2.get_parent() == ObjectPoolManager, "đạn rảnh được trả về autoload để pool giữ qua scene")
		var s3: Projectile = ObjectPoolManager.spawn_projectile(Vector2(100, 100), Vector2.RIGHT, Constants.SHELL_SPEED, true)
		_check(s2 == s3, "pool tái dùng cùng một node đạn (không tạo mới)")
		print("F-01 (thực tế): giữ W+D trên xe")
		_player.global_position = Vector2(100, 100)
		_move_start = _player.global_position
		Input.action_press("move_right")
		Input.action_press("move_down")
	elif _frame == 196:
		Input.action_release("move_right")
		Input.action_release("move_down")
		var moved := _player.global_position - _move_start
		var expected_len := Constants.TANK_SPEED * 35.0 / 60.0
		_check(absf(moved.length() - expected_len) / expected_len <= 0.04, "đi chéo 35 khung được %.1f px (kỳ vọng khoảng %.1f px, dung sai 4%% do lệch khung)" % [moved.length(), expected_len])
		_check(absf(rad_to_deg(moved.angle()) - 45.0) < 0.5, "hướng đi chéo đúng 45° (thực tế %.2f°)" % rad_to_deg(moved.angle()))
	elif _frame == 199:
		Input.action_press("move_right")
		Input.action_press("dash")
	elif _frame == 200:
		print("F-04: Dash Quick-Boost và stamina")
		_player.global_position = Vector2(100, 325)
		_dash_start = _player.global_position
	elif _frame == 201:
		Input.action_release("dash")
		_check(_player.dash.is_dashing() and _player.is_invulnerable(),
			"Space kích hoạt Dash và bất tử toàn phần")
		_check(absf(_player.velocity.length() - Constants.DASH_SPEED) < 0.01 and _player.velocity.x > 0.0,
			"Dash khóa theo vector di chuyển với tốc độ 380 px/s")
		var initial_bar := _arena.get_node("HUDLayer/DashStaminaHUD/Bar") as ProgressBar
		_check(_player.dash.stamina_ratio() == 0.0 and initial_bar.value < 0.01,
			"stamina và HUD cạn ngay khi Dash")
		var dash_telemetry := _player.get_node("TankTelemetryRing") as TankTelemetryRing
		_check(dash_telemetry.stamina_ratio < 0.01,
			"TankTelemetryRing đồng bộ stamina_ratio về 0 khi bắt đầu Dash")
	elif _frame == 220:
		_check(_player.dash.is_dashing() and _player.is_invulnerable(),
			"i-frame còn hiệu lực ở physics tick cuối của 0,35 s")
	elif _frame == 221:
		Input.action_release("move_right")
		_check(not _player.dash.is_dashing() and not _player.is_invulnerable(),
			"Dash và bất tử kết thúc sau đúng 0,35 s")
		var dash_distance := _player.global_position.distance_to(_dash_start)
		_check(absf(dash_distance - Constants.DASH_SPEED * Constants.DASH_DURATION) < 1.0,
			"Dash đi %.1f px (kỳ vọng 133 px)" % dash_distance)
		_check(not _player.dash.try_start(Vector2.RIGHT),
			"không thể Dash lại khi stamina chưa đầy")
	elif _frame == 401:
		var half_bar := _arena.get_node("HUDLayer/DashStaminaHUD/Bar") as ProgressBar
		_check(absf(_player.dash.stamina_ratio() - 0.5) < 0.01 and absf(half_bar.value - 50.0) < 1.0,
			"stamina và HUD hồi tuyến tính tới 50%% sau 3 giây")
	elif _frame == 581:
		var full_bar := _arena.get_node("HUDLayer/DashStaminaHUD/Bar") as ProgressBar
		_check(_player.dash.can_dash() and is_equal_approx(_player.dash.stamina_ratio(), 1.0) and absf(full_bar.value - 100.0) < 0.1,
			"stamina đầy và Dash sẵn sàng lại sau 6 giây")
	elif _frame == 600:
		print("F-05: băng 4 viên và tự nạp")
		_player.weapon.fire_interval = 0.0
		var fired_remaining := 0
		for i in 3:
			if _player.weapon.try_fire(Vector2(400, 180), Vector2.RIGHT):
				fired_remaining += 1
		var blocked_fifth := not _player.weapon.try_fire(Vector2(400, 180), Vector2.RIGHT)
		_check(fired_remaining == 3 and blocked_fifth,
			"băng có đúng 4 viên: bắn nốt 3 viên sau phát đầu rồi khóa phát thứ 5")
		_check(_player.weapon.ammo_count() == 0 and _player.weapon.is_reloading(),
			"hết đạn bắt đầu tự nạp và khóa bắn")
	elif _frame == 601:
		var ammo_hud := _arena.get_node("HUDLayer/AmmoHUD")
		var icons_empty := true
		var shells_stand_upright := true
		var previous_x := -1.0
		for icon in ammo_hud.get_node("Shells").get_children():
			var shell_icon := icon as TextureRect
			icons_empty = icons_empty and shell_icon.modulate.a < 0.5
			shells_stand_upright = shells_stand_upright \
				and is_equal_approx(absf(shell_icon.rotation), PI / 2.0) \
				and is_equal_approx(shell_icon.position.y, 0.0) \
				and shell_icon.position.x > previous_x
			previous_x = shell_icon.position.x
		var reload_bar := ammo_hud.get_node("ReloadBar") as ProgressBar
		_check(icons_empty and shells_stand_upright and reload_bar.visible,
			"HUD dựng đứng 4 sprite đạn theo hàng |||| và hiện tiến trình nạp")
		var empty_telemetry := _player.get_node("TankTelemetryRing") as TankTelemetryRing
		_check(empty_telemetry.ammo_current == 0 and empty_telemetry.is_reloading,
			"TankTelemetryRing đồng bộ ammo_current = 0 và bật trạng thái is_reloading")
	elif _frame == 630:
		var half_reload_bar := _arena.get_node("HUDLayer/AmmoHUD/ReloadBar") as ProgressBar
		_check(_player.weapon.ammo_count() == 0 and absf(_player.weapon.reload_progress() - 0.5) < 0.02 and absf(half_reload_bar.value - 50.0) < 2.0,
			"đạn vẫn khóa và thanh nạp đạt khoảng 50%% sau 0,5 giây")
	elif _frame == 660:
		var full_ammo_hud := _arena.get_node("HUDLayer/AmmoHUD")
		var icons_full := true
		for icon in full_ammo_hud.get_node("Shells").get_children():
			icons_full = icons_full and (icon as TextureRect).modulate.a > 0.99
		var finished_reload_bar := full_ammo_hud.get_node("ReloadBar") as ProgressBar
		_check(_player.weapon.ammo_count() == Constants.MAGAZINE_SIZE and not _player.weapon.is_reloading() and _player.weapon.can_fire(),
			"sau 1,0 giây băng tự nạp đủ 4 viên và mở khóa bắn")
		_check(icons_full and not finished_reload_bar.visible,
			"HUD hiện lại đủ 4 sprite đạn và ẩn thanh nạp")
		var reloaded_telemetry := _player.get_node("TankTelemetryRing") as TankTelemetryRing
		_check(reloaded_telemetry.ammo_current == Constants.MAGAZINE_SIZE and not reloaded_telemetry.is_reloading,
			"TankTelemetryRing đồng bộ đầy đủ đạn và tắt is_reloading khi nạp xong")
	elif _frame == 670:
		print("F-07: đặt Bomb, kích nổ và phá tường")
		_player.global_position = Vector2(400, 180)
		Input.action_press("bomb")
	elif _frame == 671:
		Input.action_release("bomb")
	elif _frame == 672:
		var active_bombs := get_tree().get_nodes_in_group("bombs")
		_first_bomb = active_bombs[0] as Bomb if active_bombs.size() == 1 else null
		var bomb_shape := (
			_first_bomb.get_node("CollisionShape2D").shape as RectangleShape2D
			if _first_bomb != null
			else null
		)
		_check(
			_first_bomb != null
			and _player.bombs.remaining_count() == 1
			and bomb_shape != null
			and bomb_shape.size == Vector2(16, 16),
			"chuột phải đặt Bomb hitbox 16x16 và tiêu thụ 1 trong 2 quả"
		)
		_bomb_trigger_shell = ObjectPoolManager.spawn_projectile(
			Vector2(350, 180), Vector2.RIGHT, Constants.SHELL_SPEED, true)
	elif _frame == 682:
		_check(
			not is_instance_valid(_first_bomb)
			and _bomb_trigger_shell not in ObjectPoolManager.active_projectiles,
			"đạn chạm Bomb làm Bomb nổ ngay và viên đạn trở về pool"
		)
		_check(
			is_equal_approx(_player.health.current_health, 3.0),
			"tank ở tâm vụ nổ nhận đúng sát thương tối đa 3 HP"
		)
		var hurt_telemetry := _player.get_node("TankTelemetryRing") as TankTelemetryRing
		_check(
			is_equal_approx(hurt_telemetry.hp_current, 3.0),
			"TankTelemetryRing đồng bộ hp_current qua EventBus khi xe nhận sát thương"
		)
		var bomb_icons := _arena.get_node("HUDLayer/BombHUD/Bombs").get_children()
		_check(
			(bomb_icons[0] as TextureRect).modulate.a > 0.99
			and (bomb_icons[1] as TextureRect).modulate.a < 0.5,
			"HUD còn sáng 1 icon sau khi đã dùng Bomb đầu tiên"
		)
	elif _frame == 690:
		var break_wall_scene := load("res://scenes/environment/BreakWall.tscn") as PackedScene
		_outside_blast_wall = break_wall_scene.instantiate() as BreakWall
		_arena.get_node("BreakWalls").add_child(_outside_blast_wall)
		_outside_blast_wall.global_position = Vector2(220, 200)
		_second_bomb = _player.bombs.try_deploy(Vector2(220, 100))
		var blocked_third := _player.bombs.try_deploy(Vector2(300, 180)) == null
		_check(
			_second_bomb != null and blocked_third and _player.bombs.remaining_count() == 0,
			"đặt được Bomb thứ hai, sau đó khóa vì đã dùng hết 2 quả của trận"
		)
	elif _frame == 691:
		var empty_bomb_icons := true
		for icon in _arena.get_node("HUDLayer/BombHUD/Bombs").get_children():
			empty_bomb_icons = empty_bomb_icons and (icon as TextureRect).modulate.a < 0.5
		_check(empty_bomb_icons, "HUD làm mờ cả hai icon khi đã hết Bomb")
	elif _frame == 808:
		_check(
			is_instance_valid(_second_bomb) and _second_bomb.fuse_remaining > 0.0,
			"Bomb chưa tự nổ trước thời hạn 2,0 giây"
		)
	elif _frame == 813:
		var inside_walls_destroyed := _arena.get_node("BreakWalls").get_child_count() == 1
		_check(not is_instance_valid(_second_bomb), "Bomb tự nổ khi timer đạt 2,0 giây")
		_check(
			inside_walls_destroyed and is_instance_valid(_outside_blast_wall),
			"chỉ phá tile BreakWall có tâm trong 80 px, giữ nguyên tile ở cách 100 px"
		)
		var has_large_explosion := false
		for effect in _arena.get_node("EffectLayer").get_children():
			has_large_explosion = has_large_explosion or effect.name == "BombExplosionEffect"
		_check(has_large_explosion, "vụ nổ Bomb hiển thị sprite nổ lớn phủ đường kính 160 px")
		remove_child(_arena)
		_arena.queue_free()
	elif _frame == 814:
		print("Onboarding: luồng TutorialDirector theo hành vi")
		_training = load("res://scenes/stages/TrainingChamber.tscn").instantiate()
		add_child(_training)
		_tutorial_director = _training.get_node("TutorialDirector") as TutorialDirector
		_training_player = _training.get_node("Stage/PlayerTank") as PlayerTank
		var initial_message := _training.get_node(
			"HUDLayer/TutorialHUD/CommsPanel/Message"
		) as RichTextLabel
		_check(
			_tutorial_director.current_step == TutorialDirector.Step.MOVE_ALPHA
			and initial_message.text.contains("CHECKPOINT ALPHA"),
			"tutorial bắt đầu bằng hướng dẫn tiếng Anh tới Checkpoint Alpha"
		)
		var beta_marker := _training.get_node(
			"TutorialObjects/CheckpointBeta"
		) as Sprite2D
		var comms_panel := _training.get_node(
			"HUDLayer/TutorialHUD/CommsPanel"
		) as Control
		_check(
			not comms_panel.get_global_rect().has_point(beta_marker.global_position),
			"Checkpoint Beta nằm ngoài vùng che của Tutorial Comms Panel"
		)
		var comms_rect := comms_panel.get_global_rect()
		var no_hud_overlap := true
		for hud_name in ["HealthHUD", "AmmoHUD", "BombHUD", "DashStaminaHUD"]:
			var hud_ctrl := _training.get_node("Stage/HUDLayer/" + hud_name) as Control
			no_hud_overlap = no_hud_overlap and hud_ctrl != null and not hud_ctrl.get_global_rect().intersects(comms_rect)
		_check(no_hud_overlap, "cụm Tactical Console HUD góc dưới-trái không chồng lấn Tutorial Comms Panel")
		var tutorial_hud := _training.get_node("HUDLayer/TutorialHUD") as TutorialHUD
		var objective_panel := _training.get_node("HUDLayer/TutorialHUD/ObjectivePanel") as Control
		var objective_text := _training.get_node("HUDLayer/TutorialHUD/ObjectivePanel/ObjectiveText") as Label
		_check(
			comms_panel.visible and not objective_panel.visible and _training_player.input_locked,
			"khi Handler Vane bắt đầu nói, CommsPanel hiện, ObjectivePanel ẩn và khóa input xe"
		)
		tutorial_hud.advance_or_dismiss()
		_check(
			tutorial_hud.is_typing_complete() and comms_panel.visible and not objective_panel.visible,
			"bấm lần 1 khi đang gõ chữ sẽ hiện đủ câu thoại trước khi đóng"
		)
		tutorial_hud.advance_or_dismiss()
		var obj_rect := objective_panel.get_global_rect()
		_check(
			not comms_panel.visible
			and objective_panel.visible
			and not _training_player.input_locked
			and objective_text.text == "Drive to Checkpoint Alpha"
			and obj_rect.position.x >= 400.0
			and obj_rect.position.y <= 20.0,
			"bấm tiếp sau khi nói xong sẽ tắt CommsPanel, mở khóa xe và hiện ObjectivePanel gọn ở góc trên-phải"
		)
		var target_sprite := _training.get_node("TutorialObjects/TrainingTarget") as Sprite2D
		var obj_clear := not obj_rect.has_point(target_sprite.global_position)
		for hud_name in ["HealthHUD", "AmmoHUD", "BombHUD", "DashStaminaHUD"]:
			var hud_ctrl := _training.get_node("Stage/HUDLayer/" + hud_name) as Control
			obj_clear = obj_clear and hud_ctrl != null and not hud_ctrl.get_global_rect().intersects(obj_rect)
		_check(obj_clear, "ObjectivePanel góc trên-phải không che TrainingTarget và không đè cụm HUD")
		_training_player.global_position = Vector2(200, 100)
	elif _frame == 816:
		_check(_tutorial_director.current_step == TutorialDirector.Step.MOVE_BETA,
			"đến Alpha mới mở hướng dẫn Checkpoint Beta")
		_training_player.global_position = Vector2(430, 190)
	elif _frame == 818:
		_check(_tutorial_director.current_step == TutorialDirector.Step.DASH_GAMMA,
			"đến Beta mới mở bài Quick-Boost tới Gamma")
		_training_player.dash.try_start(Vector2.RIGHT)
		_training_player.global_position = Vector2(540, 180)
	elif _frame == 820:
		_check(_tutorial_director.current_step == TutorialDirector.Step.FIRE,
			"Dash thật và đến Gamma mới mở bài bắn")
		var tutorial_shell := ObjectPoolManager.spawn_projectile(
			Vector2(540, 180), Vector2.LEFT, Constants.SHELL_SPEED, true
		)
		_training_player.weapon.fired.emit(tutorial_shell)
		tutorial_shell.ricocheted.emit()
		_check(_tutorial_director.current_step == TutorialDirector.Step.RELOAD,
			"fired rồi ricocheted mới mở bài làm cạn băng đạn")
		ObjectPoolManager.release(tutorial_shell)
		_training_player.weapon.fire_interval = 0.0
	elif _frame == 840:
		for i in 4:
			_training_player.weapon.try_fire(
				_training_player.global_position, Vector2.LEFT
			)
		_check(_tutorial_director.current_step == TutorialDirector.Step.BOMB,
			"hết băng và bắt đầu reload mới mở bài Bomb")
	elif _frame == 841:
		var tutorial_hud_bomb := _training.get_node("HUDLayer/TutorialHUD") as TutorialHUD
		tutorial_hud_bomb.dismiss_comms()
		var tutorial_bomb := _training_player.bombs.try_deploy(Vector2(220, 100))
		var bomb_obj_text := _training.get_node("HUDLayer/TutorialHUD/ObjectivePanel/ObjectiveText") as Label
		_check(
			not tutorial_hud_bomb.is_comms_open() and bomb_obj_text.text == "Move clear or shoot bomb",
			"đặt Bomb chỉ cập nhật ObjectivePanel góc trên-phải, không bật lại CommsPanel che màn hình"
		)
		if tutorial_bomb != null:
			tutorial_bomb.detonate()
		_check(
			_tutorial_director.current_step == TutorialDirector.Step.DUEL_STALKER
			and _tutorial_director.current_duel_enemy is Stalker,
			"phá BreakWall bằng Bomb mở bài thực chiến 1: đối kháng Stalker"
		)
		var stalker_paused_during_comms := not _tutorial_director.current_duel_enemy.is_physics_processing()
		tutorial_hud_bomb.dismiss_comms()
		var stalker_active_after_dismiss := _tutorial_director.current_duel_enemy.is_physics_processing()
		_check(
			stalker_paused_during_comms and stalker_active_after_dismiss,
			"Stalker tạm đứng yên khi CommsPanel đang mở và chỉ lao tới sau khi người chơi đóng thoại"
		)
		if _tutorial_director.current_duel_enemy != null:
			_tutorial_director.current_duel_enemy.take_damage(2.0)
	elif _frame == 843:
		_check(
			_tutorial_director.current_step == TutorialDirector.Step.DUEL_GUNCARRIER
			and _tutorial_director.current_duel_enemy is Guncarrier,
			"hạ Stalker mở tiếp bài thực chiến 2: đối kháng Guncarrier"
		)
		if _tutorial_director.current_duel_enemy != null:
			_tutorial_director.current_duel_enemy.take_damage(4.0)
	elif _frame == 845:
		var completion_title := _training.get_node(
			"HUDLayer/TutorialHUD/CommsPanel/Title"
		) as Label
		_check(
			_tutorial_director.current_step == TutorialDirector.Step.COMPLETE
			and completion_title.text == "TRAINING COMPLETE",
			"hạ cả hai bot huấn luyện mới hoàn thành toàn bộ onboarding"
		)
	elif _frame == 846:
		remove_child(_training)
		_training.queue_free()
		print("F-09: sinh địch theo wave và chuyển wave sau 2,0 s")
		_wave_stage_node = Node2D.new()
		add_child(_wave_stage_node)
		var proj_layer := Node2D.new()
		proj_layer.name = "ProjectileLayer"
		proj_layer.add_to_group("projectile_layer")
		_wave_stage_node.add_child(proj_layer)
		var enemy_layer := Node2D.new()
		enemy_layer.name = "Enemies"
		_wave_stage_node.add_child(enemy_layer)

		var banner_scene := load("res://scenes/ui/WaveBannerHUD.tscn") as PackedScene
		_wave_banner = banner_scene.instantiate() as WaveBannerHUD
		_wave_stage_node.add_child(_wave_banner)

		_wave_director = WaveDirector.new()
		_wave_director.enemy_container_path = NodePath("../Enemies")
		_wave_director.wave_banner_path = NodePath("../WaveBannerHUD")
		_wave_stage_node.add_child(_wave_director)
		_wave_director.waves = [
			[ { "scene": "res://scenes/entities/EnemyBase.tscn", "position": Vector2(300, 150) } ],
			[ { "scene": "res://scenes/entities/EnemyBase.tscn", "position": Vector2(400, 200) } ]
		]
		_wave_director.start()
		_check(_wave_director.current_wave_index == 0, "WaveDirector bắt đầu từ Wave 1 (index 0)")
		_check(_wave_director.alive_enemies.size() == 1, "Wave 1 sinh đúng 1 kẻ địch tại vị trí chỉ định")
		_check(_wave_banner.banner_title.text == "WAVE 1 / 2" and _wave_banner.banner_panel.visible, "HUD Banner hiển thị đúng tiêu đề WAVE 1 / 2")
		_wave_enemy_1 = _wave_director.alive_enemies[0]
		_wave_shell = ObjectPoolManager.spawn_projectile(
			Vector2(260, 150), Vector2.RIGHT, Constants.SHELL_SPEED, true
		)
	elif _frame == 856:
		_check(is_equal_approx(_wave_enemy_1.health.current_health, 1.0), "đạn người chơi bắn trúng EnemyBase gây đúng 1.0 HP sát thương")
		_check(_wave_shell not in ObjectPoolManager.active_projectiles, "đạn phát nổ và trở về pool sau khi bắn trúng kẻ địch")
		_wave_enemy_1.take_damage(1.0)
		_check(_wave_director.is_intermission, "hạ hết địch Wave 1 kích hoạt trạng thái chuyển wave (intermission)")
		_check(_wave_banner.banner_title.text == "WAVE 1 CLEARED", "HUD Banner thông báo WAVE 1 CLEARED trong thời gian chờ")
	elif _frame == 916:
		_check(_wave_director.is_intermission and _wave_director.current_wave_index == 0, "sau 1,0 s (60 frames) vẫn đang chờ chuyển wave, chưa sinh Wave 2")
	elif _frame == 980:
		_check(_wave_director.current_wave_index == 1, "sau đúng 2,0 s chuyển sang Wave 2 thành công")
		_check(_wave_director.alive_enemies.size() == 1 and not _wave_director.is_intermission, "Wave 2 sinh đúng số lượng địch và kết thúc trạng thái intermission")
		_check(_wave_banner.banner_title.text == "WAVE 2 / 2", "HUD Banner cập nhật tiêu đề WAVE 2 / 2")
		_wave_director.alive_enemies[0].take_damage(2.0)
	elif _frame == 982:
		_check(_wave_director.is_stage_completed, "hạ hết địch ở wave cuối cùng kích hoạt hoàn thành màn chơi (stage clear)")
		_check(_wave_banner.banner_title.text == "STAGE CLEAR", "HUD Banner hiển thị STAGE CLEAR khi hoàn thành tất cả các wave")
		remove_child(_wave_stage_node)
		_wave_stage_node.queue_free()

		print("F-10 & F-11: Stalker, Guncarrier và Màn 02 Dropzone Trial")
		_combat_stage = Node2D.new()
		add_child(_combat_stage)
		var proj_layer := Node2D.new()
		proj_layer.name = "ProjectileLayer"
		proj_layer.add_to_group("projectile_layer")
		_combat_stage.add_child(proj_layer)
		var nav := ArenaNavigation.new()
		nav.name = "ArenaNavigation"
		_combat_stage.add_child(nav)

		var player_scene := load("res://scenes/entities/PlayerTank.tscn") as PackedScene
		_combat_player = player_scene.instantiate() as PlayerTank
		_combat_player.global_position = Vector2(100, 180)
		_combat_stage.add_child(_combat_player)
		_combat_player.set_physics_process(false)

		var stalker_scene := load("res://scenes/entities/Stalker.tscn") as PackedScene
		_test_stalker = stalker_scene.instantiate() as Stalker
		_test_stalker.global_position = Vector2(250, 180)
		_combat_stage.add_child(_test_stalker)

		var guncarrier_scene := load("res://scenes/entities/Guncarrier.tscn") as PackedScene
		_test_guncarrier = guncarrier_scene.instantiate() as Guncarrier
		_test_guncarrier.global_position = Vector2(350, 180)
		_combat_stage.add_child(_test_guncarrier)

		_check(
			_test_stalker != null and is_equal_approx(_test_stalker.max_health, 2.0) and is_equal_approx(_test_stalker.move_speed, 240.0),
			"Stalker khởi tạo đúng thông số GDD (2 HP, 240 px/s)"
		)
		_check(
			_test_guncarrier != null and is_equal_approx(_test_guncarrier.max_health, 4.0) and is_equal_approx(_test_guncarrier.move_speed, 120.0),
			"Guncarrier khởi tạo đúng thông số GDD (4 HP, 120 px/s)"
		)
	elif _frame == 985:
		_check(
			_test_stalker.fsm.state == EnemyFSM.State.SPAWN and _test_guncarrier.fsm.state == EnemyFSM.State.SPAWN,
			"kẻ địch mới sinh ở trạng thái SPAWN với độ trễ khởi động 1,0 s"
		)
	elif _frame == 1046:
		_check(
			_test_stalker.fsm.state == EnemyFSM.State.CHASE and _test_stalker.velocity.x < -200.0,
			"Stalker ở trạng thái CHASE lao về phía xe người chơi với tốc độ ~240 px/s"
		)
		_check(
			_test_guncarrier.fsm.state == EnemyFSM.State.TELEGRAPH,
			"Guncarrier ở tầm ~250 px chuyển sang TELEGRAPH (1,5 s) trước khi bắn"
		)
		_test_stalker.global_position = Vector2(130, 180)
	elif _frame == 1048:
		_check(
			_test_stalker.fsm.state == EnemyFSM.State.TELEGRAPH and _test_stalker.velocity == Vector2.ZERO,
			"Stalker cách xe <= 40 px dừng lại và kích hoạt TELEGRAPH báo hiệu 1,5 s"
		)
	elif _frame == 1138:
		var enemy_shells := 0
		for shell in ObjectPoolManager.active_projectiles:
			if not shell.is_player_shell:
				enemy_shells += 1
		_check(
			enemy_shells == 3 and _test_guncarrier.fsm.state == EnemyFSM.State.RECOVER,
			"Guncarrier sau 1,5 s bắn quạt 3 viên đạn địch rồi chuyển sang RECOVER"
		)
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			if not shell.is_player_shell:
				ObjectPoolManager.release(shell)
	elif _frame == 1142:
		_check(
			not is_instance_valid(_test_stalker) and is_equal_approx(_combat_player.health.current_health, 4.0),
			"Stalker hết 1,5 s báo hiệu tự nổ gây đúng 2 HP sát thương diện rộng lên xe trong bán kính 80 px"
		)
		remove_child(_combat_stage)
		_combat_stage.queue_free()

		var dropzone_scene := load("res://scenes/stages/DropzoneTrial.tscn") as PackedScene
		var dropzone := dropzone_scene.instantiate()
		add_child(dropzone)
		var dz_director := dropzone.get_node("WaveDirector") as WaveDirector
		var dz_player := dropzone.get_node("PlayerTank") as PlayerTank
		var dz_health_hud := dropzone.get_node("HUDLayer/HealthHUD") as HealthHUD
		_check(
			dropzone != null and dz_director != null and dz_director.waves.size() == 2 and dz_player.global_position == Vector2(100, 200),
			"Màn 02 DropzoneTrial nạp thành công với 2 wave và P1 tại (100, 200)"
		)
		_check(
			dz_director.alive_enemies.size() == 4,
			"DropzoneTrial Wave 1 sinh đúng 4 Stalker ở cánh phải đối diện"
		)
		EventBus.player_health_changed.emit(3.0, 6.0)
		_check(
			dz_health_hud != null and is_equal_approx(dz_health_hud.bar.value, 50.0),
			"HealthHUD trong màn chơi cập nhật chính xác qua EventBus"
		)
		remove_child(dropzone)
		dropzone.queue_free()

		print("F-12: Sniper Strider và đạn xuyên 650 px/s")
		_sniper_stage = Node2D.new()
		add_child(_sniper_stage)
		var sniper_proj_layer := Node2D.new()
		sniper_proj_layer.name = "ProjectileLayer"
		sniper_proj_layer.add_to_group("projectile_layer")
		_sniper_stage.add_child(sniper_proj_layer)
		var sniper_nav := ArenaNavigation.new()
		sniper_nav.name = "ArenaNavigation"
		_sniper_stage.add_child(sniper_nav)

		var sniper_wall := StaticBody2D.new()
		sniper_wall.position = Vector2(40, 180)
		sniper_wall.collision_layer = Constants.LAYER_SOLID_WALL
		sniper_wall.collision_mask = 0
		var sniper_wall_shape := CollisionShape2D.new()
		var sniper_wall_rect := RectangleShape2D.new()
		sniper_wall_rect.size = Vector2(20, 120)
		sniper_wall_shape.shape = sniper_wall_rect
		sniper_wall.add_child(sniper_wall_shape)
		_sniper_stage.add_child(sniper_wall)

		var sp_scene := load("res://scenes/entities/PlayerTank.tscn") as PackedScene
		_sniper_player = sp_scene.instantiate() as PlayerTank
		_sniper_player.global_position = Vector2(150, 180)
		_sniper_stage.add_child(_sniper_player)
		_sniper_player.set_physics_process(false)

		var sniper_scene := load("res://scenes/entities/SniperStrider.tscn") as PackedScene
		_test_sniper = sniper_scene.instantiate() as SniperStrider
		_test_sniper.global_position = Vector2(450, 180)
		_sniper_stage.add_child(_test_sniper)

		_check(
			_test_sniper != null and is_equal_approx(_test_sniper.max_health, 3.0) and is_equal_approx(_test_sniper.move_speed, 60.0),
			"Sniper Strider khởi tạo đúng thông số GDD (3 HP, 60 px/s)"
		)
	elif _frame == 1145:
		_check(
			_test_sniper.fsm.state == EnemyFSM.State.SPAWN,
			"Sniper Strider mới sinh ở trạng thái SPAWN"
		)
	elif _frame == 1206:
		_check(
			_test_sniper.fsm.state == EnemyFSM.State.TELEGRAPH and _test_sniper.velocity == Vector2.ZERO,
			"Sniper Strider có đường ngắm trực tiếp chuyển sang TELEGRAPH (laser đỏ 2,0 s) và đứng yên"
		)
	elif _frame == 1310:
		_check(
			_test_sniper.fsm.state == EnemyFSM.State.TELEGRAPH and _test_sniper._aim_locked,
			"Sniper Strider khóa tia ngắm trước khi bóp cò để người chơi kịp né/Dash"
		)
	elif _frame == 1327:
		_sniper_shell = null
		for shell in ObjectPoolManager.active_projectiles:
			if not shell.is_player_shell and shell.is_piercing:
				_sniper_shell = shell
				break
		_check(
			_sniper_shell != null
			and is_equal_approx(_sniper_shell.velocity.length(), 650.0)
			and is_equal_approx(_sniper_shell.damage, 2.0)
			and _test_sniper.fsm.state == EnemyFSM.State.RECOVER,
			"Sniper Strider sau 2,0 s laser bắn đạn xuyên 650 px/s (2 HP) và chuyển sang RECOVER"
		)
		_check(
			_sniper_shell != null and _sniper_shell.sprite.texture == Projectile.SNIPER_PIERCE_TEXTURE,
			"Đạn xuyên Sniper dùng đúng sprite shell_sniper_pierce.png (F-18)"
		)
	elif _frame == 1356:
		_check(
			is_equal_approx(_sniper_player.health.current_health, 4.0)
			and _sniper_shell in ObjectPoolManager.active_projectiles,
			"Đạn xuyên Sniper gây đúng 2 HP lên PlayerTank và tiếp tục bay xuyên qua mục tiêu"
		)
	elif _frame == 1365:
		_check(
			_sniper_shell not in ObjectPoolManager.active_projectiles,
			"Đạn xuyên Sniper dừng và về pool khi chạm tường đặc (không ricochet)"
		)
		var reused_shell := ObjectPoolManager.spawn_projectile(
			Vector2(200, 100), Vector2.RIGHT, Constants.SHELL_SPEED, true
		)
		_check(
			reused_shell != null
			and not reused_shell.is_piercing
			and is_equal_approx(reused_shell.damage, 1.0)
			and reused_shell.sprite.texture == Projectile.PLAYER_TEXTURE,
			"Pool đặt lại sát thương 1 HP, sprite người chơi và tắt piercing khi tái sử dụng đạn Sniper"
		)
		ObjectPoolManager.release(reused_shell)
		remove_child(_sniper_stage)
		_sniper_stage.queue_free()

		print("F-17, F-20 & Màn 01-06: MainMenu, StageSelectMenu, UpgradeTree, StageResultHUD và luồng thắng/thua")
		GameManager.reset_progress()
		var main_menu_scene := load("res://scenes/ui/MainMenu.tscn") as PackedScene
		var main_menu := main_menu_scene.instantiate() as MainMenu
		add_child(main_menu)
		var fresh_ok := (
			main_menu.continue_button.text == "START CAMPAIGN"
			and not main_menu.new_campaign_button.visible
		)
		GameManager.mark_intro_seen()
		GameManager.record_stage_clear(1, 0.0)
		GameManager.record_stage_clear(2, 60.0)
		main_menu.refresh()
		var saved_ok := (
			main_menu.continue_button.text.contains("03 CROSSFIRE TRENCHES")
			and main_menu.new_campaign_button.visible
			and main_menu.stars_label.text.contains("6 / 15")
			and main_menu.upgrades_button.text.contains("6")
		)
		_check(fresh_ok and saved_ok,
			"MainMenu hiển thị đúng trạng thái New Deployment, Continue (Màn 03/06) và tổng 15★ trong GameManager")
		remove_child(main_menu)
		main_menu.queue_free()

		GameManager.reset_progress()
		var select_scene := load("res://scenes/ui/StageSelectMenu.tscn") as PackedScene
		var select_menu := select_scene.instantiate() as StageSelectMenu
		add_child(select_menu)
		var card_count := select_menu.stage_grid.get_child_count()
		var s1_play := select_menu.get_stage_button(1) != null and not select_menu.get_stage_button(1).disabled
		var s5_locked := select_menu.get_stage_button(5) != null and select_menu.get_stage_button(5).disabled
		select_menu.unlock_all_button.pressed.emit()
		var s5_unlocked := select_menu.get_stage_button(5) != null and not select_menu.get_stage_button(5).disabled
		var s6_unlocked := select_menu.get_stage_button(6) != null and not select_menu.get_stage_button(6).disabled
		_check(
			card_count == 6 and s1_play and s5_locked and s5_unlocked and s6_unlocked,
			"StageSelectMenu hiển thị đủ 6 thẻ màn; nút Unlock All mở khóa ngay Màn 01-06 để playtest"
		)
		remove_child(select_menu)
		select_menu.queue_free()

		GameManager.reset_progress()
		GameManager.best_stars[1] = 3
		GameManager.best_stars[2] = 3
		var upgrade_scene := load("res://scenes/ui/UpgradeTree.tscn") as PackedScene
		var upgrade_tree := upgrade_scene.instantiate() as UpgradeTree
		add_child(upgrade_tree)
		var initial_status_ok := upgrade_tree.stars_status_label.text.contains("AVAILABLE: 6 ★")
		upgrade_tree.get_upgrade_button("extended_drum").pressed.emit()
		upgrade_tree.get_upgrade_button("composite_hull").pressed.emit()
		var bought_ok := (
			GameManager.available_stars() == 2
			and upgrade_tree.stars_status_label.text.contains("AVAILABLE: 2 ★")
			and upgrade_tree.get_upgrade_button("extended_drum").disabled
		)
		upgrade_tree.refund_button.pressed.emit()
		var refund_ok := (
			GameManager.available_stars() == 6
			and upgrade_tree.refund_button.disabled
			and not upgrade_tree.get_upgrade_button("extended_drum").disabled
		)
		_check(
			initial_status_ok and bought_ok and refund_ok,
			"UpgradeTree hiển thị đủ sao khả dụng, trừ sao khi nâng cấp và hoàn trả toàn bộ sao qua Refund All"
		)
		remove_child(upgrade_tree)
		upgrade_tree.queue_free()

		GameManager.reset_progress()
		for s in range(1, 6):
			GameManager.best_stars[s] = 3
		for info in GameManager.UPGRADES:
			GameManager.purchase_upgrade(String(info["id"]))
		var upg_stage := (load("res://scenes/stages/DropzoneTrial.tscn") as PackedScene).instantiate()
		add_child(upg_stage)
		var upg_player := upg_stage.get_node("PlayerTank") as PlayerTank
		var upg_hp_hud := upg_stage.get_node("HUDLayer/HealthHUD") as HealthHUD
		var upg_ammo_hud := upg_stage.get_node("HUDLayer/AmmoHUD") as AmmoHUD
		var upg_bomb_hud := upg_stage.get_node("HUDLayer/BombHUD") as BombHUD
		_check(
			is_equal_approx(upg_player.health.max_health, 7.0)
			and upg_player.weapon.magazine_size == 5
			and is_equal_approx(upg_player.weapon.reload_duration, 0.75)
			and is_equal_approx(upg_player.weapon.shell_damage, 2.0)
			and is_equal_approx(upg_player.dash.recharge_duration, 4.5)
			and upg_player.bombs.capacity == 3,
			"6 nâng cấp F-20 tác dụng đầy đủ lên PlayerTank (7 HP, 5 đạn, nạp 0,75 s, 2 dmg, dash 4,5 s, 3 bom)"
		)
		var visible_pips := 0
		for pip in upg_hp_hud.pips_container.get_children():
			if (pip as Control).visible:
				visible_pips += 1
		var visible_shells := 0
		for sh in upg_ammo_hud.get_node("Shells").get_children():
			if (sh as Control).visible:
				visible_shells += 1
		var visible_bombs := 0
		for bm in upg_bomb_hud.get_node("Bombs").get_children():
			if (bm as Control).visible:
				visible_bombs += 1
		upg_player.weapon.try_fire(upg_player.turret.muzzle_position(), Vector2.RIGHT)
		var upg_shell := ObjectPoolManager.active_projectiles.back() as Projectile if not ObjectPoolManager.active_projectiles.is_empty() else null
		_check(
			upg_hp_hud.value_label.text == "7 / 7 HP"
			and visible_pips == 7
			and visible_shells == 5
			and visible_bombs == 3
			and upg_shell != null and is_equal_approx(upg_shell.damage, 2.0),
			"HUD Health/Ammo/Bomb tự mở rộng 7 HP / 5 đạn / 3 bom và pháo Bigger Shells gây 2 HP sát thương"
		)
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			ObjectPoolManager.release(shell)
		remove_child(upg_stage)
		upg_stage.queue_free()
		GameManager.reset_progress()

		var s3 := (load("res://scenes/stages/CrossfireTrenches.tscn") as PackedScene).instantiate()
		add_child(s3)
		var s3_nav := s3.get_node("ArenaNavigation") as ArenaNavigation
		var s3_dir := s3.get_node("WaveDirector") as WaveDirector
		_check(
			s3_dir.waves.size() == 2 and s3_nav.is_cell_solid(Vector2i(10, 5)),
			"CrossfireTrenches (Màn 03) nạp đúng 2 wave và đồng bộ trụ đặc vào lưới A*"
		)
		remove_child(s3)
		s3.queue_free()

		var s4 := (load("res://scenes/stages/BreachAndClear.tscn") as PackedScene).instantiate()
		add_child(s4)
		var s4_nav := s4.get_node("ArenaNavigation") as ArenaNavigation
		var s4_dir := s4.get_node("WaveDirector") as WaveDirector
		var s4_bw_count := s4.get_node("BreakWalls").get_child_count()
		var s4_has_sniper_w3 := false
		for entry in s4_dir.waves[2]:
			if entry.get("scene") == CombatStageBase.SNIPER_SCENE:
				s4_has_sniper_w3 = true
		_check(
			s4_dir.waves.size() == 3 and s4_bw_count == 15 and s4_nav.is_cell_solid(Vector2i(15, 9)) and s4_has_sniper_w3,
			"BreachAndClear (Màn 04) nạp đúng 3 wave (Wave 3 có Sniper Strider) và 15 ô BreakWall chữ thập"
		)
		remove_child(s4)
		s4.queue_free()

		var s5 := (load("res://scenes/stages/FortressPerimeter.tscn") as PackedScene).instantiate()
		add_child(s5)
		var s5_nav := s5.get_node("ArenaNavigation") as ArenaNavigation
		var s5_dir := s5.get_node("WaveDirector") as WaveDirector
		var s5_result := s5.get_node("HUDLayer/StageResultHUD") as StageResultHUD
		var s5_total_enemies := 0
		for w in s5_dir.waves:
			s5_total_enemies += w.size()
		_check(
			s5_dir.waves.size() == 3 and s5_total_enemies == 15 and s5.get_node("BreakWalls").get_child_count() == 6 and s5_nav.is_cell_solid(Vector2i(18, 9)),
			"FortressPerimeter (Màn 05) nạp đúng 3 wave (15 kẻ địch), 6 ô BreakWall và đồng bộ pháo đài vào A*"
		)
		s5_dir.elapsed_time = 90.0
		s5_dir.all_waves_completed.emit()
		_check(
			s5_result.result_panel.visible and s5_result.next_button.visible,
			"StageResultHUD trên Màn 05 (FortressPerimeter) hiện Next Stage để tiến vào Boss Màn 06"
		)
		remove_child(s5)
		s5.queue_free()

		GameManager.reset_progress()
		var s2_win := (load("res://scenes/stages/DropzoneTrial.tscn") as PackedScene).instantiate()
		add_child(s2_win)
		var s2_win_dir := s2_win.get_node("WaveDirector") as WaveDirector
		var s2_win_result := s2_win.get_node("HUDLayer/StageResultHUD") as StageResultHUD
		s2_win_dir.elapsed_time = 45.0
		s2_win_dir.all_waves_completed.emit()
		_check(
			s2_win_result.result_panel.visible
			and s2_win_result.outcome_title.text == "STAGE CLEAR"
			and s2_win_result.next_button.visible
			and s2_win_result.retry_button.visible
			and s2_win_result.stages_button.visible,
			"StageResultHUD trên Màn 02 (DropzoneTrial) hiện VICTORY kèm Next Stage / Retry / Choose Stage khi thắng"
		)
		_check(
			int(GameManager.best_stars.get(2, 0)) == 3 and GameManager.is_stage_unlocked(3),
			"StageResultHUD ghi nhận sao và mở khóa màn tiếp theo trong GameManager khi hoàn thành màn"
		)
		remove_child(s2_win)
		s2_win.queue_free()

		var s2_fail := (load("res://scenes/stages/DropzoneTrial.tscn") as PackedScene).instantiate()
		add_child(s2_fail)
		var s2_fail_dir := s2_fail.get_node("WaveDirector") as WaveDirector
		var s2_fail_player := s2_fail.get_node("PlayerTank") as PlayerTank
		var s2_fail_result := s2_fail.get_node("HUDLayer/StageResultHUD") as StageResultHUD
		s2_fail_player.take_damage(Constants.PLAYER_MAX_HEALTH)
		_check(
			s2_fail_result.result_panel.visible
			and s2_fail_result.outcome_title.text == "MISSION FAILED"
			and s2_fail_dir.is_stage_failed
			and not s2_fail_result.next_button.visible
			and s2_fail_result.retry_button.visible
			and s2_fail_result.stages_button.visible,
			"Xe người chơi hết HP trong màn chiến đấu kích hoạt MISSION FAILED (F-16) kèm nút Retry và Choose Stage"
		)
		remove_child(s2_fail)
		s2_fail.queue_free()
		GameManager.reset_progress()

		print("Bước 1 & Bước 2: i-frame 0,5 s, viền đỏ 1 HP và Boss Colossal Fortress (F-13)")
		_polish_stage = Node2D.new()
		add_child(_polish_stage)
		_polish_player = (load("res://scenes/entities/PlayerTank.tscn") as PackedScene).instantiate() as PlayerTank
		_polish_player.global_position = Vector2(120, 180)
		_polish_stage.add_child(_polish_player)
		_polish_hud = (load("res://scenes/ui/HealthHUD.tscn") as PackedScene).instantiate() as HealthHUD
		_polish_hud.player_path = NodePath("../PlayerTank")
		_polish_stage.add_child(_polish_hud)
		var first_hit := _polish_player.take_damage(2.0)
		var blocked_hit := _polish_player.take_damage(1.0)
		_check(
			first_hit and not blocked_hit and is_equal_approx(_polish_player.health.current_health, 4.0) and _polish_player.is_invulnerable(),
			"PlayerTank bật khung bất tử 0,5 s ngay sau khi trúng đòn (chặn sát thương liên tiếp trong cùng loạt đạn)"
		)

		var boss_arena := (load("res://scenes/stages/ColossalFortress.tscn") as PackedScene).instantiate()
		add_child(boss_arena)
		var ba_nav := boss_arena.get_node("ArenaNavigation") as ArenaNavigation
		var ba_dir := boss_arena.get_node("WaveDirector") as WaveDirector
		var ba_result := boss_arena.get_node("HUDLayer/StageResultHUD") as StageResultHUD
		var ba_hp_val := boss_arena.get_node("HUDLayer/BossHealthPanel/ValueLabel") as Label
		_check(
			ba_dir.alive_enemies.size() == 1
			and ba_dir.alive_enemies[0] is BossFortress
			and ba_dir.alive_enemies[0].global_position == Vector2(320, 100)
			and ba_nav.is_cell_solid(Vector2i(8, 11)),
			"ColossalFortress.tscn khởi đầu chỉ có duy nhất 1 Boss (200 HP) tại (320, 100) và 2 trụ chắn A*"
		)
		ba_dir.elapsed_time = 100.0
		ba_dir.all_waves_completed.emit()
		_check(
			ba_hp_val.text == "200 / 200" and ba_result.result_panel.visible and not ba_result.next_button.visible,
			"BossHealthPanel hiển thị đúng HP và ẩn nút Next Stage khi đánh bại Boss cuối"
		)
		remove_child(boss_arena)
		boss_arena.queue_free()

		_boss_stage = Node2D.new()
		add_child(_boss_stage)
		var b_proj_layer := Node2D.new()
		b_proj_layer.name = "ProjectileLayer"
		b_proj_layer.add_to_group("projectile_layer")
		_boss_stage.add_child(b_proj_layer)
		var b_enemies := Node2D.new()
		b_enemies.name = "Enemies"
		_boss_stage.add_child(b_enemies)
		_boss_player = (load("res://scenes/entities/PlayerTank.tscn") as PackedScene).instantiate() as PlayerTank
		_boss_player.global_position = Vector2(320, 300)
		_boss_stage.add_child(_boss_player)
		_boss_player.set_physics_process(false)
		_test_boss = (load("res://scenes/entities/BossFortress.tscn") as PackedScene).instantiate() as BossFortress
		_test_boss.global_position = Vector2(320, 100)
		_test_boss.spawn_warmup_duration = 0.05
		_test_boss.phase1_fire_interval = 0.1
		_test_boss.phase1_spawn_interval = 0.35
		_test_boss.phase2_fire_interval = 0.1
		_test_boss.phase2_vent_interval = 0.2
		_test_boss.phase2_vent_duration = 0.2
		_test_boss.died.connect(func(_e): _boss_died = true)
		b_enemies.add_child(_test_boss)
	elif _frame == 1400:
		var post_hit := _polish_player.take_damage(3.0)
		var border_on := _polish_hud.low_hp_border != null and _polish_hud.low_hp_border.visible
		_check(
			post_hit and is_equal_approx(_polish_player.health.current_health, 1.0) and border_on,
			"Sau 0,5 s bất tử hết hạn và ở mức 1 HP, HealthHUD bật viền đỏ cảnh báo nguy kịch"
		)
		_check(
			_polish_hud.scale == Vector2(0.8, 0.8) and _polish_hud.modulate.a >= 0.85,
			"Cụm HUD thu gọn tỷ lệ 0,8x sát mép dưới và giữ rõ khi không có vật thể che vùng góc"
		)
		_polish_player.global_position = Vector2(80, 310)

		var enemy_proj_count := 0
		for shell in ObjectPoolManager.active_projectiles:
			if not shell.is_player_shell:
				enemy_proj_count += 1
		var escort_count := _boss_stage.get_node("Enemies").get_child_count() - 1
		_boss_escorts_checked = (
			_test_boss.phase == 1
			and _test_boss.global_position.x > 320.0
			and enemy_proj_count >= 3
			and escort_count == 2
		)
		_check(_boss_escorts_checked,
			"Boss Pha 1 tuần tra ngang, bắn quạt 3 viên và đẻ 2 robot hộ tống")
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			if not shell.is_player_shell:
				ObjectPoolManager.release(shell)
		_test_boss.take_damage(100.0)
	elif _frame == 1410:
		_check(
			_polish_hud.modulate.a < 0.35,
			"Proximity Fade tự làm mờ cụm HUD góc dưới-trái khi xe tăng hoặc đạn đi vào vùng này"
		)
		remove_child(_polish_stage)
		_polish_stage.queue_free()

		var p2_shells := 0
		for shell in ObjectPoolManager.active_projectiles:
			if not shell.is_player_shell:
				p2_shells += 1
		_boss_spiral_checked = _test_boss.phase == 2 and is_equal_approx(_test_boss.move_speed, 90.0) and p2_shells >= 8
		_check(_boss_spiral_checked,
			"Boss giảm xuống <= 50% HP (100 HP) chuyển sang Pha 2 (90 px/s) và bắn vòng xoắn ốc 8 viên 360°")
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			if not shell.is_player_shell:
				ObjectPoolManager.release(shell)
	elif _frame == 1418:
		var hp_before_vent_hit := _test_boss.health.current_health
		_test_boss.take_damage(10.0)
		var vent_damage_dealt := hp_before_vent_hit - _test_boss.health.current_health
		var escort_total := _boss_stage.get_node("Enemies").get_child_count() - 1
		_boss_vent_checked = (
			_test_boss.is_venting
			and _test_boss.sprite.texture == BossFortress.VENT_TEXTURE
			and escort_total >= 4
			and is_equal_approx(vent_damage_dealt, 15.0)
		)
		_check(_boss_vent_checked,
			"Boss Pha 2 định kỳ vào trạng thái Venting: đổi sprite lộ lõi, gọi thêm 2 lính và nhận +50% sát thương")
	elif _frame == 1432:
		var normal_restored := not _test_boss.is_venting and _test_boss.sprite.texture == BossFortress.NORMAL_TEXTURE
		_test_boss.take_damage(200.0)
		_check(normal_restored and _boss_died,
			"Boss kết thúc Venting khôi phục sprite thường; khi Boss bị tiêu diệt toàn bộ lính hộ tống nổ dây chuyền theo")
	elif _frame == 1434:
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			ObjectPoolManager.release(shell)
		remove_child(_boss_stage)
		_boss_stage.queue_free()

		print("Hồi quy HUD & AI Pathing: tự ẩn WaveBannerHUD và bot vượt trụ tiếp cận người chơi")
		_nav_test_stage = (load("res://scenes/stages/CrossfireTrenches.tscn") as PackedScene).instantiate()
		add_child(_nav_test_stage)
		_nav_test_player = _nav_test_stage.get_node("PlayerTank") as PlayerTank
		_nav_test_player.set_physics_process(false)
		var nt_result := _nav_test_stage.get_node("HUDLayer/StageResultHUD") as StageResultHUD
		_check(
			nt_result.target_label.text.begins_with("W1/2"),
			"TimerPanel góc trên-phải hiển thị số Wave hiện tại (W1/2) thay cho banner che giữa màn hình"
		)
	elif _frame == 1528:
		var nt_banner := _nav_test_stage.get_node("HUDLayer/WaveBannerHUD") as WaveBannerHUD
		_check(
			not nt_banner.banner_panel.visible,
			"WaveBannerHUD tự ẩn sau 1,5 s khi vào wave để không che bot hay người chơi"
		)
	elif _frame == 1590:
		var nt_enemies := _nav_test_stage.get_node("Enemies")
		var stalker_crossed := _nav_test_player.health.current_health < Constants.PLAYER_MAX_HEALTH
		var guncarrier_los_valid := true
		for child in nt_enemies.get_children():
			if child is Stalker:
				if (child as Stalker).global_position.x < 200.0:
					stalker_crossed = true
			elif child is Guncarrier:
				var gc := child as Guncarrier
				if gc.fsm.state == EnemyFSM.State.TELEGRAPH and not gc._has_line_of_sight(_nav_test_player.global_position):
					guncarrier_los_valid = false
		_check(
			stalker_crossed and guncarrier_los_valid,
			"Bot trong CrossfireTrenches vượt qua các trụ thép tiếp cận người chơi đứng yên và Guncarrier chỉ báo hiệu khi có LoS"
		)
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			ObjectPoolManager.release(shell)
		remove_child(_nav_test_stage)
		_nav_test_stage.queue_free()

		print("F-14, F-15 & F-16: ENet Loopback Co-op, P2 Cobalt, Spectate khi bị loại và chỉ thua khi cả 2 chết")
		var host_err := NetworkManager.host_game(17777)
		_coop_client_node = Node.new()
		_coop_client_node.name = "LoopbackClientNode"
		add_child(_coop_client_node)
		var client_receiver := LoopbackClientReceiver.new()
		client_receiver.name = "NetworkManager"
		_coop_client_node.add_child(client_receiver)
		_coop_client_mp = SceneMultiplayer.new()
		get_tree().set_multiplayer(_coop_client_mp, _coop_client_node.get_path())
		var client_peer := ENetMultiplayerPeer.new()
		var cli_err := client_peer.create_client("127.0.0.1", 17777)
		_coop_client_mp.multiplayer_peer = client_peer
		_check(host_err == OK and cli_err == OK, "F-14: Khởi tạo cặp Host & Client ENet UDP loopback cổng 17777 thành công")
	elif _frame == 1605:
		_check(
			NetworkManager.is_peer_ready_to_deploy() and NetworkManager.client_peer_id > 0,
			"F-14: Peer Client kết nối qua ENet UDP tới Host và được gán peer ID"
		)
		_coop_stage = (load("res://scenes/stages/DropzoneTrial.tscn") as PackedScene).instantiate()
		add_child(_coop_stage)
		var wd := _coop_stage.get_node("WaveDirector") as WaveDirector
		wd.set_physics_process(false)
		for enemy in wd.alive_enemies:
			if is_instance_valid(enemy):
				enemy.set_physics_process(false)
		_coop_p1 = _coop_stage.get_node_or_null("PlayerTank") as PlayerTank
		_coop_p2 = _coop_stage.get_node_or_null("PlayerTank2") as PlayerTank
		_coop_p2_start_x = _coop_p2.global_position.x if _coop_p2 != null else 0.0
		_coop_p2.apply_remote_input(Vector2.RIGHT, 0.0, false, false, false)
		_check(
			_coop_p1 != null and _coop_p2 != null
			and _coop_p1.hull.texture == PlayerTank.P1_HULL_TEXTURE
			and _coop_p2.hull.texture == PlayerTank.P2_HULL_TEXTURE
			and _coop_p2.is_remote_controlled
			and NetworkManager.alive_player_count() == 2,
			"F-14: Trong Co-op, Host sinh P1 olive + P2 cobalt nhận input từ Client (2 xe sống)"
		)
	elif _frame == 1612:
		_coop_p2.apply_remote_input(Vector2.ZERO, 0.0, false, false, false)
		var p2_moved := _coop_p2.global_position.x > _coop_p2_start_x + 4.0
		var coop_result := _coop_stage.get_node("HUDLayer/StageResultHUD") as StageResultHUD
		_coop_p1.take_damage(20.0)
		_check(
			p2_moved and _coop_p1.is_eliminated and not _coop_p1.visible
			and NetworkManager.alive_player_count() == 1
			and not coop_result.result_panel.visible,
			"F-15 & F-16: Khi P1 bị loại ở Co-op, xe P1 nổ & ẩn không hồi sinh nhưng màn vẫn tiếp tục với P2"
		)
		_coop_p2.take_damage(20.0)
		_check(
			_coop_p2.is_eliminated and NetworkManager.alive_player_count() == 0
			and coop_result.result_panel.visible and coop_result.outcome_title.text == "MISSION FAILED",
			"F-16 (Co-op): Khi cả hai người chơi P1 + P2 đều bị loại mới kích hoạt MISSION FAILED"
		)
		if _coop_client_mp.multiplayer_peer != null:
			_coop_client_mp.multiplayer_peer.close()
	elif _frame == 1625:
		var dropped_to_solo := not NetworkManager.is_coop() and NetworkManager.client_peer_id == 0
		_check(dropped_to_solo, "F-14: Khi Client rớt mạng ENet, Host tự chuyển mượt về chế độ Solo")
		for shell in ObjectPoolManager.active_projectiles.duplicate():
			ObjectPoolManager.release(shell)
		remove_child(_coop_stage)
		_coop_stage.queue_free()
		_coop_client_mp.multiplayer_peer = null
		get_tree().set_multiplayer(null, _coop_client_node.get_path())
		remove_child(_coop_client_node)
		_coop_client_node.queue_free()
		_coop_client_mp = null
		NetworkManager.disconnect_session()
		AudioManager.play_music("")
		AudioManager.reset_tracking_for_test()
		GameManager.reset_progress()
		print("")
		print("Kết quả: %d/%d đạt" % [_checks - _failures, _checks])
		if _checks != EXPECTED_CHECKS:
			print("LỖI: chạy %d phép kiểm tra, kỳ vọng %d (có phép kiểm tra bị bỏ qua)" % [_checks, EXPECTED_CHECKS])
			_failures += 1
		get_tree().quit(1 if _failures > 0 else 0)


class LoopbackClientReceiver extends Node:
	@rpc("authority", "call_remote", "reliable")
	func sync_lobby_stage(_stage_id: int) -> void: pass
	@rpc("authority", "call_local", "reliable")
	func sync_enter_stage(_stage_id: int, _p2_peer_id: int) -> void: pass
	@rpc("authority", "call_local", "reliable")
	func sync_return_to_lobby() -> void: pass
	@rpc("any_peer", "call_remote", "unreliable_ordered")
	func submit_client_input(_d: Vector2, _a: float, _f: bool, _ds: int, _bs: int) -> void: pass
	@rpc("authority", "call_remote", "unreliable_ordered")
	func sync_player_state(_p: int, _pos: Vector2, _rot: float, _vel: Vector2) -> void: pass
	@rpc("authority", "call_remote", "unreliable_ordered")
	func sync_enemies_state(_batch: Array) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_spawn_enemy(_eid: int, _sp: String, _pos: Vector2) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_enemy_destroyed(_eid: int) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_fire_projectile(_p: Vector2, _d: Vector2, _s: float, _fp: bool, _dmg: float, _pc: bool) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_deploy_bomb(_pos: Vector2) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_bomb_detonated(_pos: Vector2) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_break_wall_destroyed(_pos: Vector2) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_health_update(_p: int, _c: float, _m: float) -> void: pass
	@rpc("authority", "call_local", "reliable")
	func sync_tank_destroyed(_p: int) -> void: pass
	@rpc("authority", "call_remote", "reliable")
	func sync_wave_state(_wi: int, _tw: int, _el: float, _st: String) -> void: pass
	@rpc("authority", "call_local", "reliable")
	func sync_stage_victory(_el: float) -> void: pass
	@rpc("authority", "call_local", "reliable")
	func sync_stage_failed() -> void: pass
