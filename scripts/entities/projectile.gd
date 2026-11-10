class_name Projectile
extends CharacterBody2D

const PLAYER_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_player.png"
)
const ENEMY_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_enemy.png"
)

var is_player_shell: bool = true

@onready var sprite: Sprite2D = $Shell
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	deactivate()


func activate(
	spawn_position: Vector2,
	direction: Vector2,
	speed: float,
	from_player: bool
) -> void:
	is_player_shell = from_player

	global_position = spawn_position
	velocity = direction.normalized() * speed
	rotation = direction.angle()

	sprite.texture = PLAYER_TEXTURE if from_player else ENEMY_TEXTURE

	collision_layer = (
		Constants.LAYER_PLAYER_BULLET
		if from_player
		else Constants.LAYER_ENEMY_BULLET
	)
	collision_mask = (
		Constants.LAYER_ENEMY_TANK | Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL
		if from_player
		else Constants.LAYER_PLAYER_TANK | Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL
	)

	collision_shape.set_deferred("disabled", false)
	visible = true
	set_physics_process(true)


func deactivate() -> void:
	visible = false
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var collision := move_and_collide(velocity * delta)

	if collision:
		ObjectPoolManager.release(self)
