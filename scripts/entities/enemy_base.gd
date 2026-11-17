class_name EnemyBase
extends CharacterBody2D

signal died(enemy: EnemyBase)

@export var max_health: float = 2.0
@export var move_speed: float = 120.0

var health: HealthComponent:
	get:
		if health == null:
			health = get_node_or_null("HealthComponent") as HealthComponent
		return health
var fsm: EnemyFSM:
	get:
		if fsm == null:
			fsm = get_node_or_null("EnemyFSM") as EnemyFSM
			if fsm == null:
				fsm = EnemyFSM.new()
				fsm.name = "EnemyFSM"
				add_child(fsm)
		return fsm

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var sprite: Sprite2D = $Sprite2D


func _enter_tree() -> void:
	_ensure_health()


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = Constants.LAYER_ENEMY_TANK
	collision_mask = (
		Constants.LAYER_SOLID_WALL
		| Constants.LAYER_BREAK_WALL
		| Constants.LAYER_PLAYER_TANK
		| Constants.LAYER_ENEMY_TANK
	)
	_ensure_health()


func _ensure_health() -> void:
	if health == null:
		health = get_node_or_null("HealthComponent") as HealthComponent
	if health and not health.depleted.is_connected(_on_health_depleted):
		health.max_health = max_health
		health.current_health = max_health
		health.depleted.connect(_on_health_depleted)


func take_damage(amount: float) -> bool:
	_ensure_health()
	if health:
		return health.take_damage(amount)
	return false


func _on_health_depleted() -> void:
	if fsm != null:
		fsm.transition_to(EnemyFSM.State.DESTROYED)
	died.emit(self)
	_spawn_explosion()
	queue_free()


func _spawn_explosion() -> void:
	var effect_scene := load("res://scenes/effects/ExplosionEffect.tscn") as PackedScene
	if effect_scene != null:
		var effect := effect_scene.instantiate() as Node2D
		effect.global_position = global_position
		var effect_layer := get_tree().get_first_node_in_group("effect_layer") if is_inside_tree() else null
		var parent: Node = effect_layer if effect_layer != null else get_parent()
		if parent != null:
			parent.add_child(effect)


func _find_nearest_player() -> PlayerTank:
	if not is_inside_tree():
		return null
	var best: PlayerTank = null
	var best_dist_sq := INF
	var root := get_tree().root
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is PlayerTank:
			var pt := node as PlayerTank
			if is_instance_valid(pt) and pt.health.current_health > 0.0:
				var d := global_position.distance_squared_to(pt.global_position)
				if d < best_dist_sq:
					best_dist_sq = d
					best = pt
		for child in node.get_children():
			stack.append(child)
	return best


func _direction_along_astar(target_pos: Vector2) -> Vector2:
	if is_inside_tree():
		var nav := get_tree().get_first_node_in_group("arena_navigation") as ArenaNavigation
		if nav != null:
			var path := nav.find_path_world(global_position, target_pos)
			if path.size() >= 2:
				var next_pt := path[1]
				if global_position.distance_to(next_pt) > 2.0:
					return (next_pt - global_position).normalized()
	var diff := target_pos - global_position
	return diff.normalized() if diff.length_squared() > 0.001 else Vector2.ZERO
