extends Node
## Kiểm thử tự động (chạy không giao diện, như một scene để autoload hoạt động):
##   godot --headless --path . res://tests/TestRunner.tscn
## Thoát với mã 0 nếu tất cả đạt, 1 nếu có lỗi hoặc thiếu phép kiểm tra.

const EXPECTED_CHECKS := 24

var _failures: int = 0
var _checks: int = 0
var _frame: int = 0
var _arena: Node
var _player: PlayerTank
var _shell: Projectile
var _fire_angle := deg_to_rad(30.0)
var _shell_start: Vector2
var _move_start: Vector2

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
	_arena = load("res://scenes/stages/TestArena.tscn").instantiate()
	add_child(_arena)
	_player = _arena.get_node("PlayerTank") as PlayerTank
	print("== Kiểm thử tích hợp (chạy vật lý) ==")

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

func _physics_process(_delta: float) -> void:
	_frame += 1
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
	elif _frame == 14:
		var dist := _shell.global_position.distance_to(_shell_start)
		var expected_dist := Constants.SHELL_SPEED * 10.0 / 60.0
		_check(absf(dist - expected_dist) < 1.0, "sau 10 khung đạn đi %.1f px (kỳ vọng %.1f)" % [dist, expected_dist])
		var dir := (_shell.global_position - _shell_start).normalized()
		_check(rad_to_deg(dir.angle()) > 29.9 and rad_to_deg(dir.angle()) < 30.1, "hướng bay giữ nguyên 30° (thực tế %.2f°)" % rad_to_deg(dir.angle()))
	elif _frame == 40:
		_check(_player.weapon.can_fire(), "sau 0,25 s pháo sẵn sàng bắn lại")
	elif _frame == 160:
		_check(ObjectPoolManager.active_projectiles.is_empty(), "đạn chạm tường thì được trả về pool")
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
		print("")
		print("Kết quả: %d/%d đạt" % [_checks - _failures, _checks])
		if _checks != EXPECTED_CHECKS:
			print("LỖI: chạy %d phép kiểm tra, kỳ vọng %d (có phép kiểm tra bị bỏ qua)" % [_checks, EXPECTED_CHECKS])
			_failures += 1
		get_tree().quit(1 if _failures > 0 else 0)
