class_name EnemyBase
extends CharacterBody2D

signal died(enemy: EnemyBase)

const WALL_LOS_MASK := Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL

@export var max_health: float = 2.0
@export var move_speed: float = 120.0

var is_network_proxy: bool = false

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
	add_to_group("tactical_actors")
	collision_layer = Constants.LAYER_ENEMY_TANK
	collision_mask = (
		Constants.LAYER_SOLID_WALL
		| Constants.LAYER_BREAK_WALL
		| Constants.LAYER_PLAYER_TANK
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
	if is_network_proxy:
		return false
	_ensure_health()
	if health:
		return health.take_damage(amount)
	return false


func set_network_proxy(enabled: bool) -> void:
	is_network_proxy = enabled
	set_physics_process(not enabled)


func apply_network_snapshot(
	pos: Vector2, aim_angle: float, frame_idx: int,
	cur_hp: float, max_hp: float, state_val: int,
	_venting: bool = false, _phase: int = 1
) -> void:
	global_position = pos
	if "_aim_angle" in self:
		set("_aim_angle", aim_angle)
	if sprite != null:
		sprite.frame = frame_idx
		if state_val != EnemyFSM.State.SPAWN:
			sprite.modulate = Color.WHITE
	if health != null:
		health.max_health = max_hp
		health.current_health = cur_hp
	if fsm != null:
		fsm.state = state_val
	queue_redraw()


func force_remote_destroyed() -> void:
	if fsm != null:
		fsm.transition_to(EnemyFSM.State.DESTROYED)
	if AudioManager != null:
		AudioManager.play_sfx("enemy_explode")
	died.emit(self)
	_spawn_explosion()
	queue_free()


func _on_health_depleted() -> void:
	if fsm != null:
		fsm.transition_to(EnemyFSM.State.DESTROYED)
	if AudioManager != null:
		AudioManager.play_sfx("enemy_explode")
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
			if is_instance_valid(pt) and not pt.is_eliminated and pt.health.current_health > 0.0:
				var d := global_position.distance_squared_to(pt.global_position)
				if d < best_dist_sq:
					best_dist_sq = d
					best = pt
		for child in node.get_children():
			stack.append(child)
	return best


func _has_line_of_sight(target_pos: Vector2, half_width: float = 0.0) -> bool:
	if not is_inside_tree():
		return true
	var space_state := get_world_2d().direct_space_state
	var diff := target_pos - global_position
	if diff.length_squared() < 1.0:
		return true
	var query := PhysicsRayQueryParameters2D.create(
		global_position, target_pos, WALL_LOS_MASK, [get_rid()]
	)
	if not space_state.intersect_ray(query).is_empty():
		return false
	if half_width <= 0.0:
		return true
	var perp := diff.normalized().orthogonal() * half_width
	for offset in [-perp, perp]:
		var side_query := PhysicsRayQueryParameters2D.create(
			global_position + offset, target_pos + offset, WALL_LOS_MASK, [get_rid()]
		)
		if not space_state.intersect_ray(side_query).is_empty():
			return false
	return true


func _direction_along_astar(target_pos: Vector2) -> Vector2:
	if _has_line_of_sight(target_pos, 12.0):
		var direct := target_pos - global_position
		return direct.normalized() if direct.length_squared() > 0.001 else Vector2.ZERO
	if is_inside_tree():
		var nav := get_tree().get_first_node_in_group("arena_navigation") as ArenaNavigation
		if nav != null:
			var path := nav.find_path_world(global_position, target_pos)
			if path.size() >= 2:
				var waypoint_idx := 1
				if path.size() >= 3 and global_position.distance_to(path[1]) <= 12.0:
					waypoint_idx = 2
				var next_pt := path[waypoint_idx]
				if global_position.distance_to(next_pt) > 2.0:
					return (next_pt - global_position).normalized()
	var diff := target_pos - global_position
	return diff.normalized() if diff.length_squared() > 0.001 else Vector2.ZERO


func _apply_enemy_separation(desired_dir: Vector2, radius: float = 22.0, weight: float = 0.35) -> Vector2:
	if desired_dir.length_squared() < 0.001 or not is_inside_tree():
		return desired_dir
	var parent := get_parent()
	if parent == null:
		return desired_dir
	var push := Vector2.ZERO
	for sibling in parent.get_children():
		if sibling == self or not (sibling is EnemyBase):
			continue
		var other := sibling as EnemyBase
		var away := global_position - other.global_position
		var dist := away.length()
		if dist > 0.01 and dist < radius:
			push += away.normalized() * ((radius - dist) / radius)
	if push.length_squared() < 0.0001:
		return desired_dir
	return (desired_dir + push.normalized() * weight).normalized()
