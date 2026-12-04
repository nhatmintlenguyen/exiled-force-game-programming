class_name Guncarrier
extends EnemyBase
## F-11: Guncarrier: 4 HP, 120 px/s, giữ tầm trung (~250 px),
## báo hiệu 1,5 s rồi bắn quạt 3 viên (góc 30°, 200 px/s, 1 HP mỗi viên).

@export var spawn_warmup_duration: float = Constants.ENEMY_SPAWN_WARMUP_TIME
@export var preferred_range: float = Constants.GUNCARRIER_PREFERRED_RANGE
@export var telegraph_duration: float = Constants.GUNCARRIER_TELEGRAPH_TIME
@export var recover_duration: float = Constants.GUNCARRIER_RECOVER_TIME
@export var bullet_speed: float = Constants.GUNCARRIER_BULLET_SPEED
@export var spread_deg: float = Constants.GUNCARRIER_SPREAD_DEG

var _aim_angle: float = 0.0
var _burst_parity: int = 0


func _init() -> void:
	max_health = Constants.GUNCARRIER_HEALTH
	move_speed = Constants.GUNCARRIER_SPEED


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
			var to_target := target.global_position - global_position
			var dist := to_target.length()
			_aim_angle = to_target.angle()
			var has_los := _has_line_of_sight(target.global_position)
			if has_los and dist >= 160.0 and dist <= preferred_range + 30.0:
				velocity = Vector2.ZERO
				if sprite != null:
					sprite.frame = PlayerTank.hull_frame_for(_aim_angle)
				fsm.transition_to(EnemyFSM.State.TELEGRAPH)
				if AudioManager != null:
					AudioManager.play_sfx("siren_alert", -4.5)
				queue_redraw()
				return
			var dir: Vector2
			if not has_los or dist > preferred_range + 30.0:
				dir = _apply_enemy_separation(_direction_along_astar(target.global_position))
			else:
				dir = _apply_enemy_separation(-to_target.normalized())
			velocity = dir * move_speed
			move_and_slide()
			if sprite != null:
				sprite.frame = PlayerTank.hull_frame_for(_aim_angle)
		EnemyFSM.State.TELEGRAPH:
			velocity = Vector2.ZERO
			if target != null:
				_aim_angle = (target.global_position - global_position).angle()
				if sprite != null:
					sprite.frame = PlayerTank.hull_frame_for(_aim_angle)
			queue_redraw()
			if fsm.state_time >= telegraph_duration:
				_fire_fan()
				fsm.transition_to(EnemyFSM.State.RECOVER)
				queue_redraw()
		EnemyFSM.State.RECOVER:
			velocity = Vector2.ZERO
			if fsm.state_time >= recover_duration:
				fsm.transition_to(EnemyFSM.State.CHASE)


func _draw() -> void:
	if fsm != null and fsm.state == EnemyFSM.State.TELEGRAPH:
		var half_spread := deg_to_rad(spread_deg * 0.5)
		var ray_len := 42.0
		for offset in [-half_spread, 0.0, half_spread]:
			var dir := Vector2.from_angle(_aim_angle + offset)
			draw_line(
				dir * 12.0,
				dir * ray_len,
				Color(0.898, 0.09, 0.247, 0.65),
				1.5,
				true
			)


func _fire_fan() -> void:
	fsm.transition_to(EnemyFSM.State.ATTACK)
	if AudioManager != null:
		AudioManager.play_sfx("enemy_fire", -2.0)
	var half_spread := deg_to_rad(spread_deg * 0.5)
	var parity_offset := deg_to_rad(4.0 if _burst_parity % 2 == 1 else 0.0)
	_burst_parity += 1
	var angles := [
		_aim_angle - half_spread + parity_offset,
		_aim_angle + parity_offset,
		_aim_angle + half_spread + parity_offset,
	]
	for angle in angles:
		var dir := Vector2.from_angle(angle)
		var muzzle := global_position + dir * 16.0
		ObjectPoolManager.spawn_projectile(muzzle, dir, bullet_speed, false)
