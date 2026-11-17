class_name Projectile
extends CharacterBody2D

signal ricocheted

const MAX_RICOCHETS := 1
const PLAYER_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_player.png"
)
const ENEMY_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_enemy.png"
)

var is_player_shell: bool = true
var ricochets_used: int = 0
@export var damage: float = 1.0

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
	ricochets_used = 0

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
		Constants.LAYER_ENEMY_TANK | Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL | Constants.LAYER_BOMB
		if from_player
		else Constants.LAYER_PLAYER_TANK | Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL | Constants.LAYER_BOMB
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
	if collision == null:
		return
	var collider := collision.get_collider() as CollisionObject2D
	var hit_bomb := (
		collider != null
		and (collider.collision_layer & Constants.LAYER_BOMB) != 0
		and collider.has_method("detonate")
	)
	if hit_bomb:
		collider.call("detonate")
		_explode()
		return

	if collider != null and collider.has_method("take_damage"):
		collider.call("take_damage", damage)
		_explode()
		return

	if ricochets_used < MAX_RICOCHETS and _hit_ricochet_wall(collision):
		var normal := collision.get_normal()
		ricochets_used += 1
		velocity = reflected_velocity(velocity, normal)
		rotation = velocity.angle()
		ricocheted.emit()

		# Đi tiếp phần quãng đường còn lại trong frame theo hướng phản xạ.
		# Nếu góc tường tạo va chạm thứ hai ngay trong cùng frame, đạn nổ luôn.
		var reflected_remainder := collision.get_remainder().bounce(normal)
		if reflected_remainder.length_squared() > 0.0:
			var second_collision := move_and_collide(reflected_remainder)
			if second_collision != null:
				var second_collider := second_collision.get_collider() as CollisionObject2D
				if second_collider != null and second_collider.has_method("take_damage"):
					second_collider.call("take_damage", damage)
				_explode()
		return

	_explode()

func _hit_ricochet_wall(collision: KinematicCollision2D) -> bool:
	var collider := collision.get_collider() as CollisionObject2D
	if collider == null:
		return false
	var ricochet_layers := Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL
	return (collider.collision_layer & ricochet_layers) != 0

## Phản xạ gương: v' = v - 2(v · n)n. Normal từ physics đã chuẩn hóa;
## normalized() giữ hàm an toàn nếu được gọi độc lập trong kiểm thử.
static func reflected_velocity(incoming: Vector2, normal: Vector2) -> Vector2:
	var unit_normal := normal.normalized()
	return incoming - 2.0 * incoming.dot(unit_normal) * unit_normal

func _explode() -> void:
	# F-06 hiện biểu diễn nổ bằng việc trả đạn về pool; FX sẽ được nối sau.
	ObjectPoolManager.release(self)
