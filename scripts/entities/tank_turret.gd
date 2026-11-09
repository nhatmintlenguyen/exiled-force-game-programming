class_name TankTurret
extends Node2D
## Tháp pháo xoay độc lập với thân xe (F-02). Hình ảnh là Sprite2D con.

@export var slew_deg_per_sec: float = Constants.TURRET_SLEW_DEG
@export var barrel_length: float = Constants.BARREL_LENGTH

func aim_at(world_target: Vector2, delta: float) -> void:
	var target_angle: float = (world_target - global_position).angle()
	global_rotation = MathUtils.rotate_toward_angle(global_rotation, target_angle, deg_to_rad(slew_deg_per_sec) * delta)

func aim_direction() -> Vector2:
	return Vector2.from_angle(global_rotation)

func muzzle_position() -> Vector2:
	return global_position + aim_direction() * barrel_length
