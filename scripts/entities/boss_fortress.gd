class_name BossFortress
extends EnemyBase
## F-13: Boss Colossal Fortress (200 HP, 96x72 px).
## Pha 1 (200-100 HP): tuần tra ngang 60 px/s, 2 quạt 3 viên (40°, 240 px/s) mỗi 2,5 s,
## sinh 2 robot hộ tống mỗi 12,0 s.
## Pha 2 (<= 100 HP): 90 px/s, xoắn ốc 8 viên 360° mỗi 1,2 s; mỗi 15,0 s dừng 5,0 s xả nhiệt
## (Venting: gọi 2 lính, đổi sprite lộ lõi và nhận +50% sát thương).

signal boss_status_changed(current_hp: float, max_hp: float, phase: int, is_venting: bool)
signal phase_changed(new_phase: int)
signal venting_started
signal venting_ended

const NORMAL_TEXTURE: Texture2D = preload("res://assets/sprites/enemies/colossal_fortress.png")
const VENT_TEXTURE: Texture2D = preload("res://assets/sprites/enemies/colossal_fortress_vent.png")
const STALKER_SCENE: PackedScene = preload("res://scenes/entities/Stalker.tscn")
const GUNCARRIER_SCENE: PackedScene = preload("res://scenes/entities/Guncarrier.tscn")
const LARGE_EXPLOSION_SCENE: PackedScene = preload("res://scenes/effects/BombExplosionEffect.tscn")
const MAX_ACTIVE_ESCORTS := 6

@export var spawn_warmup_duration: float = Constants.ENEMY_SPAWN_WARMUP_TIME
@export var patrol_min_x: float = 180.0
@export var patrol_max_x: float = 460.0
@export var patrol_y: float = 90.0
@export var phase1_fire_interval: float = Constants.BOSS_PHASE1_FIRE_INTERVAL
@export var phase1_spawn_interval: float = Constants.BOSS_PHASE1_SPAWN_INTERVAL
@export var phase1_bullet_speed: float = Constants.BOSS_PHASE1_BULLET_SPEED
@export var phase1_spread_deg: float = Constants.BOSS_PHASE1_SPREAD_DEG
@export var phase2_fire_interval: float = Constants.BOSS_PHASE2_FIRE_INTERVAL
@export var phase2_bullet_speed: float = Constants.BOSS_PHASE2_BULLET_SPEED
@export var phase2_vent_interval: float = Constants.BOSS_PHASE2_VENT_INTERVAL
@export var phase2_vent_duration: float = Constants.BOSS_PHASE2_VENT_DURATION

var phase: int = 1
var is_venting: bool = false

var _patrol_dir: float = 1.0
var _fire_timer: float = 0.0
var _alt_fire_timer: float = -1.0
var _spawn_timer: float = 0.0
var _vent_cycle_timer: float = 0.0
var _vent_timer: float = 0.0
var _spiral_angle: float = PI * 0.5
var _escort_toggle: int = 0
var _hit_flash_timer: float = 0.0
var _spawned_escorts: Array[EnemyBase] = []


func _init() -> void:
	max_health = Constants.BOSS_HEALTH
	move_speed = Constants.BOSS_PHASE1_SPEED


func _ready() -> void:
	super._ready()
	if sprite != null:
		sprite.texture = NORMAL_TEXTURE
	_emit_status()


func take_damage(amount: float) -> bool:
	if fsm != null and fsm.state == EnemyFSM.State.DESTROYED:
		return false
	var effective_amount := amount * Constants.BOSS_VENT_DAMAGE_MULT if is_venting else amount
	var taken := super.take_damage(effective_amount)
	if taken:
		_hit_flash_timer = 0.08
		if fsm != null and fsm.state == EnemyFSM.State.SPAWN:
			if sprite != null:
				sprite.modulate = Color.WHITE
			fsm.transition_to(EnemyFSM.State.CHASE)
		if phase == 1 and health != null and health.current_health > 0.0 and health.current_health <= max_health * 0.5:
			_enter_phase_2()
		_emit_status()
	return taken


func _physics_process(delta: float) -> void:
	if fsm.state == EnemyFSM.State.DESTROYED:
		return
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if sprite != null and fsm.state != EnemyFSM.State.SPAWN:
			sprite.modulate = Color(2.0, 0.7, 0.7, 1.0) if _hit_flash_timer > 0.0 else Color.WHITE

	fsm.advance(delta)

	if fsm.state == EnemyFSM.State.SPAWN:
		velocity = Vector2.ZERO
		if sprite != null:
			sprite.modulate.a = 0.4 + 0.6 * absf(sin(fsm.state_time * 8.0))
		if fsm.state_time >= spawn_warmup_duration:
			if sprite != null:
				sprite.modulate = Color.WHITE
			fsm.transition_to(EnemyFSM.State.CHASE)
		return

	if phase == 1:
		_process_phase_1(delta)
	else:
		_process_phase_2(delta)


func _process_phase_1(delta: float) -> void:
	_patrol_horizontal(Constants.BOSS_PHASE1_SPEED, delta)

	_fire_timer += delta
	if _fire_timer >= phase1_fire_interval:
		_fire_timer = 0.0
		_fire_fan_from_offset(Vector2(-26.0, 24.0))
		_alt_fire_timer = 0.25

	if _alt_fire_timer >= 0.0:
		_alt_fire_timer -= delta
		if _alt_fire_timer <= 0.0:
			_alt_fire_timer = -1.0
			_fire_fan_from_offset(Vector2(26.0, 24.0))

	_spawn_timer += delta
	if _spawn_timer >= phase1_spawn_interval:
		_spawn_timer = 0.0
		_spawn_phase_1_escorts()


func _process_phase_2(delta: float) -> void:
	if is_venting:
		velocity = Vector2.ZERO
		_vent_timer += delta
		queue_redraw()
		if _vent_timer >= phase2_vent_duration:
			_end_venting()
		return

	_patrol_horizontal(Constants.BOSS_PHASE2_SPEED, delta)

	_fire_timer += delta
	if _fire_timer >= phase2_fire_interval:
		_fire_timer = 0.0
		_fire_spiral_ring()

	_vent_cycle_timer += delta
	if _vent_cycle_timer >= phase2_vent_interval:
		_start_venting()


func _patrol_horizontal(speed: float, delta: float) -> void:
	var next_x := global_position.x + _patrol_dir * speed * delta
	if next_x >= patrol_max_x:
		next_x = patrol_max_x
		_patrol_dir = -1.0
	elif next_x <= patrol_min_x:
		next_x = patrol_min_x
		_patrol_dir = 1.0
	var next_y := move_toward(global_position.y, patrol_y, 20.0 * delta)
	velocity = Vector2(_patrol_dir * speed, 0.0)
	global_position = Vector2(next_x, next_y)


func _enter_phase_2() -> void:
	phase = 2
	move_speed = Constants.BOSS_PHASE2_SPEED
	_fire_timer = 0.0
	_alt_fire_timer = -1.0
	_vent_cycle_timer = 0.0
	if AudioManager != null:
		AudioManager.play_sfx("siren_alert", -1.0)
	phase_changed.emit(2)
	_emit_status()


func _start_venting() -> void:
	is_venting = true
	_vent_timer = 0.0
	_vent_cycle_timer = 0.0
	velocity = Vector2.ZERO
	fsm.transition_to(EnemyFSM.State.RECOVER)
	if sprite != null:
		sprite.texture = VENT_TEXTURE
	_spawn_phase_2_escorts()
	if AudioManager != null:
		AudioManager.play_sfx("siren_alert", -1.5)
	venting_started.emit()
	_emit_status()
	queue_redraw()


func _end_venting() -> void:
	is_venting = false
	_vent_timer = 0.0
	_fire_timer = 0.0
	fsm.transition_to(EnemyFSM.State.CHASE)
	if sprite != null:
		sprite.texture = NORMAL_TEXTURE
	venting_ended.emit()
	_emit_status()
	queue_redraw()


func _fire_fan_from_offset(offset: Vector2) -> void:
	if AudioManager != null:
		AudioManager.play_sfx("enemy_fire", -2.0)
	var origin := global_position + offset
	var target := _find_nearest_player()
	var base_angle := PI * 0.5
	if target != null:
		base_angle = (target.global_position - origin).angle()
	var half_spread := deg_to_rad(phase1_spread_deg * 0.5)
	for angle in [base_angle - half_spread, base_angle, base_angle + half_spread]:
		var dir := Vector2.from_angle(angle)
		ObjectPoolManager.spawn_projectile(origin + dir * 12.0, dir, phase1_bullet_speed, false)


func _fire_spiral_ring() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("enemy_fire", -1.5)
	var step := TAU / 8.0
	for i in 8:
		var angle := _spiral_angle + float(i) * step
		var dir := Vector2.from_angle(angle)
		ObjectPoolManager.spawn_projectile(
			global_position + dir * 36.0, dir, phase2_bullet_speed, false
		)
	_spiral_angle = fposmod(_spiral_angle + deg_to_rad(15.0), TAU)


func _spawn_phase_1_escorts() -> void:
	var scenes: Array[PackedScene]
	if _escort_toggle % 2 == 0:
		scenes = [STALKER_SCENE, STALKER_SCENE]
	else:
		scenes = [GUNCARRIER_SCENE, STALKER_SCENE]
	_escort_toggle += 1
	_spawn_escort_pair(scenes)


func _spawn_phase_2_escorts() -> void:
	var scenes: Array[PackedScene]
	if _escort_toggle % 2 == 0:
		scenes = [GUNCARRIER_SCENE, GUNCARRIER_SCENE]
	else:
		scenes = [STALKER_SCENE, STALKER_SCENE]
	_escort_toggle += 1
	_spawn_escort_pair(scenes)


func _spawn_escort_pair(scenes: Array[PackedScene]) -> void:
	_prune_escorts()
	var parent := get_parent()
	if parent == null:
		return
	var offsets := [Vector2(-58.0, 26.0), Vector2(58.0, 26.0)]
	for i in mini(scenes.size(), offsets.size()):
		if _spawned_escorts.size() >= MAX_ACTIVE_ESCORTS:
			return
		var escort := scenes[i].instantiate() as EnemyBase
		if escort == null:
			continue
		escort.global_position = Vector2(
			clampf(global_position.x + offsets[i].x, 48.0, Constants.VIEWPORT_SIZE.x - 48.0),
			clampf(global_position.y + offsets[i].y, 48.0, Constants.VIEWPORT_SIZE.y - 48.0)
		)
		parent.add_child(escort)
		_spawned_escorts.append(escort)


func _prune_escorts() -> void:
	for i in range(_spawned_escorts.size() - 1, -1, -1):
		if not is_instance_valid(_spawned_escorts[i]):
			_spawned_escorts.remove_at(i)


func _draw() -> void:
	if not is_venting or fsm == null or fsm.state == EnemyFSM.State.DESTROYED:
		return
	var pulse := 0.55 + 0.45 * absf(sin(_vent_timer * 10.0))
	var ratio := 1.0 - clampf(_vent_timer / phase2_vent_duration, 0.0, 1.0)
	draw_circle(Vector2.ZERO, 44.0, Color(1.0, 0.78, 0.24, 0.16 * pulse))
	draw_arc(
		Vector2.ZERO,
		48.0,
		-PI * 0.5,
		-PI * 0.5 + TAU * ratio,
		48,
		Color(1.0, 0.78, 0.24, 0.9),
		2.5,
		true
	)


func _on_health_depleted() -> void:
	_prune_escorts()
	for escort in _spawned_escorts:
		if is_instance_valid(escort):
			escort.take_damage(999.0)
	_spawned_escorts.clear()

	if is_inside_tree():
		var large_fx := LARGE_EXPLOSION_SCENE.instantiate() as Node2D
		if large_fx != null:
			large_fx.global_position = global_position
			var effect_layer := get_tree().get_first_node_in_group("effect_layer")
			var parent: Node = effect_layer if effect_layer != null else get_parent()
			if parent != null:
				parent.add_child(large_fx)
	_emit_status()
	if AudioManager != null:
		AudioManager.play_sfx("bomb_explode")
	super._on_health_depleted()


func _emit_status() -> void:
	if health != null:
		boss_status_changed.emit(health.current_health, max_health, phase, is_venting)


func apply_network_snapshot(
	pos: Vector2, aim_angle: float, frame_idx: int,
	cur_hp: float, max_hp: float, state_val: int,
	venting: bool = false, cur_phase: int = 1
) -> void:
	is_venting = venting
	phase = cur_phase
	if sprite != null:
		sprite.texture = VENT_TEXTURE if venting else NORMAL_TEXTURE
	super.apply_network_snapshot(pos, aim_angle, frame_idx, cur_hp, max_hp, state_val, venting, cur_phase)
	_emit_status()
