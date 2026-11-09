class_name MathUtils
extends RefCounted
## Hàm toán thuần (không phụ thuộc scene) để dễ kiểm thử.

## F-01: vector vận tốc chuẩn hóa. Đi chéo có độ lớn bằng đi thẳng.
static func normalized_velocity(direction: Vector2, speed: float) -> Vector2:
	if direction.length_squared() == 0.0:
		return Vector2.ZERO
	return direction.normalized() * speed

## F-02: quay góc `current` về `target` theo đường ngắn nhất, tối đa `max_step` radian mỗi lần gọi.
static func rotate_toward_angle(current: float, target: float, max_step: float) -> float:
	var diff: float = wrapf(target - current, -PI, PI)
	if absf(diff) <= max_step:
		return current + diff
	return current + signf(diff) * max_step
