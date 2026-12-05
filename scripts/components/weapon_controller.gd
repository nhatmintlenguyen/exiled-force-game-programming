class_name WeaponController
extends Node
## Pháo chính (F-03). Băng đạn và tự nạp thêm ở F-05, bomb ở F-07.

signal fired(projectile: Projectile)
signal reload_started
signal reload_completed

@export var shell_speed: float = Constants.SHELL_SPEED
@export var fire_interval: float = Constants.FIRE_INTERVAL
@export var magazine_size: int = Constants.MAGAZINE_SIZE
@export var reload_duration: float = Constants.RELOAD_DURATION
@export var shell_damage: float = 1.0
@export var emit_global_hud: bool = true

var _cooldown: float = 0.0
var _ammo: int = 0
var _reload_remaining: float = 0.0

func _ready() -> void:
	_ammo = magazine_size
	if emit_global_hud:
		EventBus.player_ammo_changed.emit(_ammo, magazine_size)


func set_upgrade_stats(new_mag: int, new_reload: float, new_damage: float) -> void:
	magazine_size = maxi(1, new_mag)
	reload_duration = maxf(0.1, new_reload)
	shell_damage = maxf(0.5, new_damage)
	_ammo = magazine_size
	_reload_remaining = 0.0
	if emit_global_hud:
		EventBus.player_ammo_changed.emit(_ammo, magazine_size)

func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if is_reloading():
		_reload_remaining -= delta
		if emit_global_hud:
			EventBus.player_reload_progress.emit(reload_progress())
		if _reload_remaining <= 0.000001:
			_reload_remaining = 0.0
			_ammo = magazine_size
			reload_completed.emit()
			if emit_global_hud:
				EventBus.player_ammo_changed.emit(_ammo, magazine_size)
				EventBus.player_reload_completed.emit()

func can_fire() -> bool:
	return _cooldown <= 0.0 and _ammo > 0 and not is_reloading()

## Bắn một viên đạn từ `muzzle_pos` theo hướng `direction`. Trả về true nếu đã bắn.
func try_fire(muzzle_pos: Vector2, direction: Vector2) -> bool:
	if not can_fire():
		return false
	var projectile := ObjectPoolManager.spawn_projectile(
		muzzle_pos, direction.normalized(), shell_speed, true, shell_damage
	)
	_ammo -= 1
	_cooldown = fire_interval
	if AudioManager != null:
		AudioManager.play_sfx("player_fire", -1.5)
	fired.emit(projectile)
	if emit_global_hud:
		EventBus.player_ammo_changed.emit(_ammo, magazine_size)
	if _ammo == 0:
		_reload_remaining = reload_duration
		reload_started.emit()
		if emit_global_hud:
			EventBus.player_reload_started.emit(reload_duration)
	return true

func ammo_count() -> int:
	return _ammo

func is_reloading() -> bool:
	return _reload_remaining > 0.0

func reload_progress() -> float:
	if not is_reloading():
		return 1.0
	return clampf(1.0 - _reload_remaining / reload_duration, 0.0, 1.0)
