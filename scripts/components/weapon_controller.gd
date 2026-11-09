class_name WeaponController
extends Node
## Pháo chính (F-03). Băng đạn và tự nạp thêm ở F-05, bomb ở F-07.

@export var shell_speed: float = Constants.SHELL_SPEED
@export var fire_interval: float = Constants.FIRE_INTERVAL

var _cooldown: float = 0.0

func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)

func can_fire() -> bool:
	return _cooldown <= 0.0

## Bắn một viên đạn từ `muzzle_pos` theo hướng `direction`. Trả về true nếu đã bắn.
func try_fire(muzzle_pos: Vector2, direction: Vector2) -> bool:
	if not can_fire():
		return false
	ObjectPoolManager.spawn_projectile(muzzle_pos, direction.normalized(), shell_speed, true)
	_cooldown = fire_interval
	return true
