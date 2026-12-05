class_name BombController
extends Node

signal bombs_changed(remaining: int)
signal bomb_deployed(bomb: Bomb)

const BOMB_SCENE: PackedScene = preload("res://scenes/projectiles/Bomb.tscn")

@export var capacity: int = Constants.BOMB_COUNT
@export var emit_global_hud: bool = true

var _remaining: int = 0


func _ready() -> void:
	_remaining = capacity
	if emit_global_hud:
		EventBus.player_bombs_changed.emit(_remaining, capacity)


func set_capacity(new_capacity: int) -> void:
	capacity = maxi(0, new_capacity)
	_remaining = capacity
	if emit_global_hud:
		EventBus.player_bombs_changed.emit(_remaining, capacity)


func can_deploy() -> bool:
	return _remaining > 0


## Đặt bomb tại vị trí thế giới. Trả về null nếu đã dùng hết số bomb của trận.
func try_deploy(spawn_position: Vector2) -> Bomb:
	if not can_deploy():
		return null
	var bomb := BOMB_SCENE.instantiate() as Bomb
	var bomb_layer := get_tree().get_first_node_in_group("bomb_layer") as Node2D
	var target_parent: Node = bomb_layer if bomb_layer != null else get_tree().current_scene
	if target_parent == null:
		bomb.free()
		return null
	target_parent.add_child(bomb)
	bomb.global_position = spawn_position
	_remaining -= 1
	bombs_changed.emit(_remaining)
	bomb_deployed.emit(bomb)
	if emit_global_hud:
		EventBus.player_bombs_changed.emit(_remaining, capacity)
		EventBus.player_bomb_deployed.emit(bomb)
	if NetworkManager != null and NetworkManager.is_host():
		NetworkManager.broadcast_deploy_bomb(spawn_position)
	return bomb


func remaining_count() -> int:
	return _remaining
