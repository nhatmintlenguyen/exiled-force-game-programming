class_name MovementComponent
extends Node
## Di chuyển 8 hướng chuẩn hóa (F-01). Dash sẽ thêm ở F-04.

@export var speed: float = Constants.TANK_SPEED

func velocity_from_input(input_dir: Vector2) -> Vector2:
	return MathUtils.normalized_velocity(input_dir, speed)
