class_name SniperStrider
extends EnemyBase
## F-12: Sniper Strider: 3 HP, 60 px/s (gần như đứng yên khi có LoS),
## chiếu tia laser đỏ 2,0 s rồi bắn đạn xuyên 650 px/s gây 2 HP sát thương.

const WALL_MASK := Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL
const MAX_LASER_LENGTH := 800.0
const MUZZLE_OFFSET := 16.0

@export var spawn_warmup_duration: float = Constants.ENEMY_SPAWN_WARMUP_TIME
@export var telegraph_duration: float = Constants.SNIPER_TELEGRAPH_TIME
@export var lock_lead_time: float = Constants.SNIPER_LOCK_LEAD_TIME
@export var recover_duration: float = Constants.SNIPER_RECOVER_TIME
@export var bullet_speed: float = Constants.SNIPER_BULLET_SPEED
@export var bullet_damage: float = Constants.SNIPER_BULLET_DAMAGE
@export var track_turn_speed_deg: float = 120.0

var _aim_angle: float = 0.0
var _aim_locked: bool = false


func _init() -> void:
	max_health = Constants.SNIPER_HEALTH
	move_speed = Constants.SNIPER_SPEED


func _ready() -> void:
	super._ready()


func take_damage(amount: float) -> bool:
	var taken := super.take_damage(amount)
	if taken and fsm != null and fsm.state == EnemyFSM.State.SPAWN:
		if sprite != null:
			sprite.modulate = Color.WHITE
		fsm.transition_to(EnemyFSM.State.CHASE)
	return taken


func _physics_process(delta: float) -> void:
	if fsm.state == EnemyFSM.State.DESTROYED:
		return
	fsm.advance(delta)

	var target := _find_nearest_player()
	match fsm.state:
		EnemyFSM.State.SPAWN:
			velocity = Vector2.ZERO
			if sprite != null:
				sprite.modulate.a = 0.4 + 0.6 * absf(sin(fsm.state_time * 8.0))
			if fsm.state_time >= spawn_warmup_duration:
				if sprite != null:
					sprite.modulate = Color.WHITE
				fsm.transition_to(EnemyFSM.State.CHASE)
		EnemyFSM.State.CHASE:
			if target == null:
				velocity = Vector2.ZERO
				return
			if _has_line_of_sight(target.global_position):
				velocity = Vector2.ZERO
				_aim_angle = (target.global_position - global_position).angle()
				_aim_locked = false
				if sprite != null:
					sprite.frame = PlayerTank.hull_frame_for(_aim_angle)
				fsm.transition_to(EnemyFSM.State.TELEGRAPH)
				queue_redraw()
				return
			var dir := _direction_along_astar(target.global_position)
			velocity = dir * move_speed
			move_and_slide()
			if velocity.length_squared() > 1.0 and sprite != null:
				sprite.frame = PlayerTank.hull_frame_for(velocity.angle())
		EnemyFSM.State.TELEGRAPH:
			velocity = Vector2.ZERO
			var lock_start := maxf(0.0, telegraph_duration - lock_lead_time)
			if fsm.state_time < lock_start and target != null:
				_aim_locked = false
				var desired_angle := (target.global_position - global_position).angle()
				_aim_angle = rotate_toward(
					_aim_angle, desired_angle, deg_to_rad(track_turn_speed_deg) * delta
				)
			else:
				_aim_locked = true
			if sprite != null:
				sprite.frame = PlayerTank.hull_frame_for(_aim_angle)
			queue_redraw()
			if fsm.state_time >= telegraph_duration:
				_fire_rail_slug()
				fsm.transition_to(EnemyFSM.State.RECOVER)
				queue_redraw()
		EnemyFSM.State.RECOVER:
			velocity = Vector2.ZERO
			if fsm.state_time >= recover_duration:
				fsm.transition_to(EnemyFSM.State.CHASE)


func _draw() -> void:
	if fsm == null or fsm.state != EnemyFSM.State.TELEGRAPH:
		return
	var dir := Vector2.from_angle(_aim_angle)
	var hit_dist := _laser_hit_distance(global_position, dir, MAX_LASER_LENGTH)
	var start_pt := dir * minf(MUZZLE_OFFSET, hit_dist)
	var end_pt := dir * hit_dist
	if _aim_locked:
		var pulse := 0.75 + 0.25 * absf(sin(fsm.state_time * 24.0))
		draw_line(start_pt, end_pt, Color(0.898, 0.09, 0.247, 0.28 * pulse), 4.0, true)
		draw_line(start_pt, end_pt, Color(0.898, 0.09, 0.247, 0.95 * pulse), 1.8, true)
		draw_line(start_pt, end_pt, Color(1.0, 0.85, 0.85, 0.85 * pulse), 0.7, true)
	else:
		draw_line(start_pt, end_pt, Color(0.898, 0.09, 0.247, 0.16), 3.0, true)
		draw_line(start_pt, end_pt, Color(0.898, 0.09, 0.247, 0.65), 1.2, true)
	draw_circle(end_pt, 2.2, Color(0.898, 0.09, 0.247, 0.9))


func _has_line_of_sight(target_pos: Vector2) -> bool:
	if not is_inside_tree():
		return true
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		global_position, target_pos, WALL_MASK, [get_rid()]
	)
	return space_state.intersect_ray(query).is_empty()


func _laser_hit_distance(origin: Vector2, dir: Vector2, max_len: float) -> float:
	if not is_inside_tree():
		return max_len
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		origin, origin + dir * max_len, WALL_MASK, [get_rid()]
	)
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return max_len
	return origin.distance_to(result["position"])


func _fire_rail_slug() -> void:
	fsm.transition_to(EnemyFSM.State.ATTACK)
	var dir := Vector2.from_angle(_aim_angle)
	var muzzle := global_position + dir * MUZZLE_OFFSET
	ObjectPoolManager.spawn_projectile(
		muzzle, dir, bullet_speed, false, bullet_damage, true
	)
