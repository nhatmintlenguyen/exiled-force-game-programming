class_name Projectile
extends CharacterBody2D

signal ricocheted

const MAX_RICOCHETS := 1
const MAX_PIERCE_STEPS_PER_FRAME := 8
const PLAYER_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_player.png"
)
const ENEMY_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_enemy.png"
)
const SNIPER_PIERCE_TEXTURE := preload(
	"res://assets/sprites/projectiles/shell_sniper_pierce.png"
)
const IMPACT_EFFECT_SCENE: PackedScene = preload(
	"res://scenes/effects/ExplosionEffect.tscn"
)

var is_player_shell: bool = true
var is_piercing: bool = false
var is_visual_only: bool = false
var ricochets_used: int = 0
@export var damage: float = 1.0

var _collision_exceptions: Array[Node] = []

@onready var sprite: Sprite2D = $Shell
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	deactivate()


func activate(
	spawn_position: Vector2,
	direction: Vector2,
	speed: float,
	from_player: bool,
	shell_damage: float = 1.0,
	piercing: bool = false
) -> void:
	_clear_collision_exceptions()
	is_player_shell = from_player
	is_piercing = piercing
	damage = shell_damage
	ricochets_used = 0

	global_position = spawn_position
	velocity = direction.normalized() * speed
	rotation = direction.angle()

	if piercing:
		sprite.texture = SNIPER_PIERCE_TEXTURE
	else:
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
	_clear_collision_exceptions()
	is_piercing = false
	is_visual_only = false
	damage = 1.0
	visible = false
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	set_physics_process(false)


func _clear_collision_exceptions() -> void:
	for body in _collision_exceptions:
		if is_instance_valid(body):
			remove_collision_exception_with(body)
	_collision_exceptions.clear()


func _add_pierce_exception(collider: Node) -> void:
	if collider == null or collider in _collision_exceptions:
		return
	add_collision_exception_with(collider)
	_collision_exceptions.append(collider)


func _physics_process(delta: float) -> void:
	if is_piercing:
		_process_piercing_motion(velocity * delta)
		return

	var collision := move_and_collide(velocity * delta)
	if collision == null:
		return
	var collider := collision.get_collider() as CollisionObject2D
	if collider != null and (collider.collision_layer & Constants.LAYER_BOMB) != 0:
		if not is_visual_only:
			_try_detonate_bomb(collider)
		_explode()
		return

	if collider != null and collider.has_method("take_damage"):
		if not is_visual_only:
			collider.call("take_damage", damage)
		_explode()
		return

	if ricochets_used < MAX_RICOCHETS and _hit_ricochet_wall(collision):
		var normal := collision.get_normal()
		ricochets_used += 1
		velocity = reflected_velocity(velocity, normal)
		rotation = velocity.angle()
		if AudioManager != null:
			AudioManager.play_ricochet()
		ricocheted.emit()

		# Đi tiếp phần quãng đường còn lại trong frame theo hướng phản xạ.
		# Nếu góc tường tạo va chạm thứ hai ngay trong cùng frame, đạn nổ luôn.
		var reflected_remainder := collision.get_remainder().bounce(normal)
		if reflected_remainder.length_squared() > 0.0:
			var second_collision := move_and_collide(reflected_remainder)
			if second_collision != null:
				var second_collider := second_collision.get_collider() as CollisionObject2D
				if second_collider != null and second_collider.has_method("take_damage"):
					if not is_visual_only:
						second_collider.call("take_damage", damage)
				elif AudioManager != null:
					AudioManager.play_sfx("shell_impact", -4.0)
				_explode()
		return

	if AudioManager != null:
		AudioManager.play_sfx("shell_impact", -4.0)
	_explode()


func _process_piercing_motion(motion: Vector2) -> void:
	var remaining := motion
	for _step in MAX_PIERCE_STEPS_PER_FRAME:
		if remaining.length_squared() <= 0.0001:
			return
		var collision := move_and_collide(remaining)
		if collision == null:
			return
		var collider := collision.get_collider() as CollisionObject2D
		if collider != null and (collider.collision_layer & Constants.LAYER_BOMB) != 0:
			if not is_visual_only:
				_try_detonate_bomb(collider)
			_add_pierce_exception(collider)
			remaining = collision.get_remainder()
			continue
		if collider != null and collider.has_method("take_damage"):
			if not is_visual_only:
				collider.call("take_damage", damage)
			_add_pierce_exception(collider)
			remaining = collision.get_remainder()
			continue
		# Tường đặc / tường phá được chặn đạn xuyên (không nảy).
		if AudioManager != null:
			AudioManager.play_sfx("shell_impact", -3.0)
		_explode()
		return
	_explode()


func _try_detonate_bomb(collider: CollisionObject2D) -> bool:
	var hit_bomb := (
		collider != null
		and (collider.collision_layer & Constants.LAYER_BOMB) != 0
		and collider.has_method("detonate")
	)
	if hit_bomb:
		collider.call("detonate")
	return hit_bomb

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
	if is_inside_tree():
		var proj_parent := get_parent()
		if proj_parent != null and proj_parent != ObjectPoolManager:
			var spark := IMPACT_EFFECT_SCENE.instantiate() as ExplosionEffect
			if spark != null:
				spark.scale = Vector2(0.15, 0.15)
				spark.frame_duration = 0.03
				spark.global_position = global_position
				proj_parent.add_child(spark)
	ObjectPoolManager.release(self)
