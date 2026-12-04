class_name Stalker
extends EnemyBase
## F-10: Stalker (robot hai chân cảm tử): 2 HP, 240 px/s, dò đường A* tới xe gần nhất,
## khi cách <= 40 px thì báo hiệu 1,5 s (vòng AoE 80 px) rồi tự nổ gây 2 HP.

@export var spawn_warmup_duration: float = Constants.ENEMY_SPAWN_WARMUP_TIME
@export var trigger_range: float = Constants.STALKER_TRIGGER_RANGE
@export var telegraph_duration: float = Constants.STALKER_TELEGRAPH_TIME
@export var blast_radius: float = Constants.STALKER_BLAST_RADIUS
@export var blast_damage: float = Constants.STALKER_BLAST_DAMAGE

var _walk_timer: float = 0.0


func _init() -> void:
	max_health = Constants.STALKER_HEALTH
	move_speed = Constants.STALKER_SPEED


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
			var dist := global_position.distance_to(target.global_position)
			if dist <= trigger_range:
				velocity = Vector2.ZERO
				fsm.transition_to(EnemyFSM.State.TELEGRAPH)
				if AudioManager != null:
					AudioManager.play_sfx("siren_alert", -2.5)
				queue_redraw()
				return
			var dir := _apply_enemy_separation(_direction_along_astar(target.global_position))
			velocity = dir * move_speed
			move_and_slide()
			if velocity.length_squared() > 1.0 and sprite != null:
				_walk_timer += delta * 8.0
				var dir_idx := PlayerTank.hull_frame_for(velocity.angle())
				if sprite.hframes == 16:
					var step := int(_walk_timer) % 2
					sprite.frame = dir_idx * 2 + step
				else:
					sprite.frame = dir_idx
		EnemyFSM.State.TELEGRAPH:
			velocity = Vector2.ZERO
			queue_redraw()
			if fsm.state_time >= telegraph_duration:
				_self_destruct()


func _draw() -> void:
	if fsm != null and fsm.state == EnemyFSM.State.TELEGRAPH:
		var progress := clampf(fsm.state_time / telegraph_duration, 0.0, 1.0)
		draw_circle(Vector2.ZERO, blast_radius, Color(0.95, 0.25, 0.15, 0.12))
		draw_circle(Vector2.ZERO, blast_radius * progress, Color(0.95, 0.2, 0.15, 0.25))
		draw_arc(
			Vector2.ZERO,
			blast_radius,
			0.0,
			TAU,
			64,
			Color(0.898, 0.09, 0.247, 0.75),
			1.5,
			true
		)


func _self_destruct() -> void:
	if fsm.state == EnemyFSM.State.DESTROYED:
		return
	fsm.transition_to(EnemyFSM.State.ATTACK)
	if is_inside_tree():
		var stack: Array[Node] = [get_tree().root]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			if node is PlayerTank:
				var pt := node as PlayerTank
				if is_instance_valid(pt) and global_position.distance_to(pt.global_position) <= blast_radius:
					pt.take_damage(blast_damage)
			for child in node.get_children():
				stack.append(child)
	fsm.transition_to(EnemyFSM.State.DESTROYED)
	if AudioManager != null:
		AudioManager.play_sfx("bomb_explode", -3.0)
	died.emit(self)
	_spawn_explosion()
	queue_free()
