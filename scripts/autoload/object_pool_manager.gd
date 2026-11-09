extends Node
## Object pool cho đạn (GDD mục 8.2): tái dùng node thay vì queue_free() (RSK-02).
## Đạn nằm dưới node autoload này nên không bị mất khi đổi scene.

const SHELL_SCENE: PackedScene = preload("res://scenes/projectiles/PlayerShell.tscn")

var _free: Array[Projectile] = []
var active_projectiles: Array[Projectile] = []

func spawn_projectile(pos: Vector2, dir: Vector2, speed: float, from_player: bool) -> Projectile:
	var shell: Projectile
	if _free.is_empty():
		shell = SHELL_SCENE.instantiate() as Projectile
		add_child(shell)
	else:
		shell = _free.pop_back()
	active_projectiles.append(shell)
	shell.activate(pos, dir, speed, from_player)
	return shell

func release(shell: Projectile) -> void:
	if shell in active_projectiles:
		active_projectiles.erase(shell)
		_free.append(shell)
	shell.deactivate()
