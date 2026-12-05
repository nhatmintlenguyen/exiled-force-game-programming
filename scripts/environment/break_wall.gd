class_name BreakWall
extends StaticBody2D

signal destroyed

const EXPLOSION_SCENE: PackedScene = preload("res://scenes/effects/ExplosionEffect.tscn")

var _destroyed: bool = false

## F-07 gọi hàm này khi tâm tile nằm trong bán kính nổ của bomb.
## Đạn thường không gọi: chúng ricochet giống khi chạm SolidWall.
func destroy_by_bomb() -> void:
	if _destroyed:
		return
	_destroyed = true
	collision_layer = 0
	$CollisionShape2D.set_deferred("disabled", true)

	var explosion := EXPLOSION_SCENE.instantiate() as ExplosionEffect
	var effect_layer := get_tree().get_first_node_in_group("effect_layer") as Node2D
	var effect_parent: Node = effect_layer if effect_layer != null else get_tree().current_scene
	effect_parent.add_child(explosion)
	explosion.global_position = global_position
	if AudioManager != null:
		AudioManager.play_sfx("wall_break", -1.0)
	if NetworkManager != null and NetworkManager.is_host():
		NetworkManager.broadcast_break_wall_destroyed(global_position)
	destroyed.emit()
	queue_free()
