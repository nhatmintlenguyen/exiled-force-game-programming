class_name Bomb
extends StaticBody2D

signal detonated

const EXPLOSION_SCENE: PackedScene = preload(
	"res://scenes/effects/BombExplosionEffect.tscn"
)

@export var fuse_time: float = Constants.BOMB_FUSE_TIME
@export var blast_radius: float = Constants.BOMB_BLAST_RADIUS
@export var max_damage: float = Constants.BOMB_MAX_DAMAGE

var fuse_remaining: float = 0.0
var _elapsed: float = 0.0
var _detonated: bool = false
var is_visual_only: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("active_bombs")
	fuse_remaining = fuse_time
	queue_redraw()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	fuse_remaining = maxf(0.0, fuse_remaining - delta)
	_update_flash()
	if is_visual_only:
		return
	if fuse_remaining <= 0.0:
		detonate()


func _draw() -> void:
	draw_circle(Vector2.ZERO, blast_radius, Color(0.898, 0.09, 0.247, 0.10))
	draw_arc(
		Vector2.ZERO,
		blast_radius,
		0.0,
		TAU,
		64,
		Color(0.898, 0.09, 0.247, 0.55),
		1.0,
		true
	)


func _update_flash() -> void:
	var fuse_progress := 1.0 - fuse_remaining / fuse_time
	var flashes_per_second := lerpf(2.0, 8.0, fuse_progress)
	sprite.frame = int(floor(_elapsed * flashes_per_second * 2.0)) % 2


## Có thể được gọi bởi timer hoặc Projectile khi đạn chạm bomb.
func detonate() -> void:
	if is_visual_only:
		detonate_visual_only()
		return
	if _detonated:
		return
	_detonated = true
	set_physics_process(false)
	collision_layer = 0
	collision_shape.set_deferred("disabled", true)

	_apply_blast_damage()
	_destroy_break_walls()
	_spawn_explosion()
	if AudioManager != null:
		AudioManager.play_sfx("bomb_explode")
	if NetworkManager != null and NetworkManager.is_host():
		NetworkManager.broadcast_bomb_detonated(global_position)
	detonated.emit()
	queue_free()


func detonate_visual_only() -> void:
	if _detonated:
		return
	_detonated = true
	set_physics_process(false)
	collision_layer = 0
	collision_shape.set_deferred("disabled", true)
	_spawn_explosion()
	if AudioManager != null:
		AudioManager.play_sfx("bomb_explode")
	detonated.emit()
	queue_free()


func _apply_blast_damage() -> void:
	var blast_shape := CircleShape2D.new()
	blast_shape.radius = blast_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = blast_shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = Constants.LAYER_PLAYER_TANK | Constants.LAYER_ENEMY_TANK
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [get_rid()]

	var hits := get_world_2d().direct_space_state.intersect_shape(query, 32)
	for hit: Dictionary in hits:
		var body := hit.get("collider") as Node2D
		if body == null or not body.has_method("take_damage"):
			continue
		var distance := global_position.distance_to(body.global_position)
		body.call("take_damage", damage_at_distance(distance, blast_radius, max_damage))


func _destroy_break_walls() -> void:
	var radius_squared := blast_radius * blast_radius
	for node in get_tree().get_nodes_in_group("break_walls"):
		var wall := node as BreakWall
		if wall != null and global_position.distance_squared_to(wall.global_position) <= radius_squared:
			wall.destroy_by_bomb()


func _spawn_explosion() -> void:
	var explosion := EXPLOSION_SCENE.instantiate() as ExplosionEffect
	var effect_layer := get_tree().get_first_node_in_group("effect_layer") as Node2D
	var effect_parent: Node = effect_layer if effect_layer != null else get_tree().current_scene
	if effect_parent == null:
		explosion.free()
		return
	effect_parent.add_child(explosion)
	explosion.global_position = global_position


## D = 3 * (1 - 0,5 * d / 80) HP trong bán kính nổ; ngoài bán kính không gây damage.
static func damage_at_distance(
	distance: float,
	radius: float = Constants.BOMB_BLAST_RADIUS,
	peak_damage: float = Constants.BOMB_MAX_DAMAGE
) -> float:
	if distance < 0.0 or distance > radius or radius <= 0.0:
		return 0.0
	return peak_damage * (1.0 - 0.5 * distance / radius)
