class_name Projectile
extends CharacterBody2D
## Đạn pháo (F-03). Hiện tại đạn biến mất khi chạm tường; nảy 1 lần thêm ở F-06.

var is_player_shell: bool = true

@onready var _shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	deactivate()

func activate(pos: Vector2, dir: Vector2, speed: float, from_player: bool) -> void:
	is_player_shell = from_player
	global_position = pos
	velocity = dir * speed
	rotation = dir.angle()
	collision_layer = Constants.LAYER_PLAYER_BULLET if from_player else Constants.LAYER_ENEMY_BULLET
	_shape.set_deferred("disabled", false)
	visible = true
	set_physics_process(true)
	queue_redraw()

func deactivate() -> void:
	visible = false
	velocity = Vector2.ZERO
	_shape.set_deferred("disabled", true)
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	var collision := move_and_collide(velocity * delta)
	if collision:
		ObjectPoolManager.release(self)

func _draw() -> void:
	# Đạn sáng, có viền navy để rõ trên nền sáng (GDD mục 7).
	var c := Constants.COLOR_PLAYER_BULLET if is_player_shell else Constants.COLOR_ENEMY_BULLET
	draw_circle(Vector2.ZERO, 3.6, Constants.COLOR_OUTLINE)
	draw_circle(Vector2.ZERO, 2.6, c)
