class_name DashComponent
extends Node

signal dash_started

@export var dash_speed: float = Constants.DASH_SPEED
@export var dash_duration: float = Constants.DASH_DURATION
@export var recharge_duration: float = Constants.DASH_RECHARGE
@export var emit_global_hud: bool = true

var stamina: float = 1.0
var _time_remaining: float = 0.0
var _direction: Vector2 = Vector2.ZERO

func can_dash() -> bool:
	return not is_dashing() and is_equal_approx(stamina, 1.0)

func try_start(input_direction: Vector2) -> bool:
	if not can_dash() or input_direction.length_squared() == 0.0:
		return false
	_direction = input_direction.normalized()
	_time_remaining = dash_duration
	stamina = 0.0
	dash_started.emit()
	if emit_global_hud:
		EventBus.player_stamina_changed.emit(0.0)
		EventBus.player_dash_started.emit()
	return true

func current_velocity(normal_velocity: Vector2) -> Vector2:
	if is_dashing():
		return _direction * dash_speed
	return normal_velocity

## Gọi sau khi CharacterBody2D đã di chuyển để frame kích hoạt được tính đủ vào 0,35 s.
func advance(delta: float) -> void:
	if is_dashing():
		_time_remaining -= delta
		if _time_remaining <= 0.000001:
			_time_remaining = 0.0
			if emit_global_hud:
				EventBus.player_dash_completed.emit()
		return
	if stamina < 1.0:
		stamina = minf(1.0, stamina + delta / recharge_duration)
		if emit_global_hud:
			EventBus.player_stamina_changed.emit(stamina)

func is_dashing() -> bool:
	return _time_remaining > 0.0

func is_invulnerable() -> bool:
	return is_dashing()

func stamina_ratio() -> float:
	return stamina
