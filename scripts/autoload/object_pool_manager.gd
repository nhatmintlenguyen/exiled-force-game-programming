extends Node
## Object pool cho đạn (GDD mục 8.2): tái dùng node thay vì queue_free() (RSK-02).
## Đạn đang bay nằm trong ProjectileLayer của màn hiện tại; đạn rảnh được giữ dưới autoload.

const SHELL_SCENE: PackedScene = preload("res://scenes/projectiles/PlayerShell.tscn")

var _free: Array[Projectile] = []
var active_projectiles: Array[Projectile] = []

func spawn_projectile(
	pos: Vector2,
	dir: Vector2,
	speed: float,
	from_player: bool,
	damage: float = 1.0,
	piercing: bool = false
) -> Projectile:
	_prune_invalid_references()
	var projectile_layer := get_tree().get_first_node_in_group("projectile_layer") as Node2D
	if projectile_layer == null:
		push_error("Không tìm thấy Node2D thuộc group 'projectile_layer' trong màn hiện tại")
		return null

	var shell: Projectile
	if _free.is_empty():
		shell = SHELL_SCENE.instantiate() as Projectile
		add_child(shell)
	else:
		shell = _free.pop_back()
	shell.reparent(projectile_layer, false)
	active_projectiles.append(shell)
	shell.activate(pos, dir, speed, from_player, damage, piercing)
	if NetworkManager != null and NetworkManager.is_host() and not shell.is_visual_only:
		NetworkManager.broadcast_fire_projectile(pos, dir, speed, from_player, damage, piercing)
	return shell

func release(shell: Projectile) -> void:
	if not is_instance_valid(shell):
		return
	if shell in active_projectiles:
		active_projectiles.erase(shell)
	shell.deactivate()
	if shell.get_parent() != self:
		shell.reparent(self, false)
	if shell not in _free:
		_free.append(shell)

## Đạn đang bay sẽ bị giải phóng cùng màn khi đổi scene; loại các tham chiếu cũ trước lần bắn kế tiếp.
func _prune_invalid_references() -> void:
	for i in range(active_projectiles.size() - 1, -1, -1):
		if not is_instance_valid(active_projectiles[i]):
			active_projectiles.remove_at(i)
	for i in range(_free.size() - 1, -1, -1):
		if not is_instance_valid(_free[i]):
			_free.remove_at(i)
