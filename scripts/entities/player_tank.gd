class_name PlayerTank
extends CharacterBody2D

const EXPLOSION_EFFECT_SCENE: PackedScene = preload("res://scenes/effects/ExplosionEffect.tscn")
const P1_HULL_TEXTURE: Texture2D = preload("res://assets/sprites/tanks/m4_scrapper_hull_8dir.png")
const P1_TURRET_TEXTURE: Texture2D = preload("res://assets/sprites/tanks/m4_scrapper_turret.png")
const P2_HULL_TEXTURE: Texture2D = preload("res://assets/sprites/tanks/m4_scrapper_p2_hull_8dir.png")
const P2_TURRET_TEXTURE: Texture2D = preload("res://assets/sprites/tanks/m4_scrapper_p2_turret.png")
const HIT_FLASH_COLOR := Color(2.2, 0.65, 0.65, 1.0)

@export var player_index: int = 1
@export var owner_peer_id: int = 1

@onready var hull: Sprite2D = $Hull
@onready var turret: TankTurret = $Turret
@onready var turret_sprite: Sprite2D = $Turret/Sprite
@onready var movement: MovementComponent = $MovementComponent
@onready var weapon: WeaponController = $WeaponController
@onready var dash: DashComponent = $DashComponent
@onready var bombs: BombController = $BombController
@onready var health: HealthComponent = $HealthComponent

var input_locked: bool = false
var is_eliminated: bool = false
var is_remote_controlled: bool = false
var is_network_proxy: bool = false
var _wait_fire_release: bool = false
var _wait_dash_release: bool = false
var _hit_invuln_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _remote_dir: Vector2 = Vector2.ZERO
var _remote_aim: float = 0.0
var _remote_firing: bool = false
var _remote_dash_queued: bool = false
var _remote_bomb_queued: bool = false

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("tactical_actors")
	_apply_identity_visuals()
	apply_campaign_upgrades()


func set_player_identity(p_index: int, peer_id: int) -> void:
	player_index = p_index
	owner_peer_id = peer_id
	_apply_identity_visuals()
	var local := is_local_controlled()
	if weapon != null:
		weapon.emit_global_hud = local
	if dash != null:
		dash.emit_global_hud = local
	if bombs != null:
		bombs.emit_global_hud = local
	if local and health != null:
		EventBus.player_health_changed.emit(health.current_health, health.max_health)


func set_remote_controlled(enabled: bool) -> void:
	is_remote_controlled = enabled
	set_player_identity(player_index, owner_peer_id)


func set_network_proxy(enabled: bool) -> void:
	is_network_proxy = enabled
	set_player_identity(player_index, owner_peer_id)


func is_local_controlled() -> bool:
	if NetworkManager == null or not NetworkManager.is_coop():
		return true
	return owner_peer_id == NetworkManager.local_peer_id and not is_remote_controlled and not is_network_proxy


func _apply_identity_visuals() -> void:
	if hull != null:
		hull.texture = P2_HULL_TEXTURE if player_index == 2 else P1_HULL_TEXTURE
	if turret_sprite != null:
		turret_sprite.texture = P2_TURRET_TEXTURE if player_index == 2 else P1_TURRET_TEXTURE


func apply_campaign_upgrades() -> void:
	var mods := GameManager.get_player_modifiers() if GameManager != null else {}
	if health != null:
		health.set_max_health(float(mods.get("max_health", Constants.PLAYER_MAX_HEALTH)))
		if is_local_controlled():
			EventBus.player_health_changed.emit(health.current_health, health.max_health)
	if weapon != null:
		weapon.set_upgrade_stats(
			int(mods.get("magazine_size", Constants.MAGAZINE_SIZE)),
			float(mods.get("reload_duration", Constants.RELOAD_DURATION)),
			float(mods.get("shell_damage", 1.0))
		)
	if dash != null:
		dash.recharge_duration = float(mods.get("dash_recharge", Constants.DASH_RECHARGE))
	if bombs != null:
		bombs.set_capacity(int(mods.get("bomb_capacity", Constants.BOMB_COUNT)))

func _process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _hit_invuln_timer > 0.0:
		_hit_invuln_timer = maxf(0.0, _hit_invuln_timer - delta)
	_update_hit_visuals()

func _update_hit_visuals() -> void:
	var tint := Color.WHITE
	if _hit_flash_timer > 0.0:
		tint = HIT_FLASH_COLOR
	elif _hit_invuln_timer > 0.0:
		tint.a = 0.35 + 0.65 * absf(sin(_hit_invuln_timer * 28.0))
	if hull != null:
		hull.modulate = tint
	if turret != null:
		turret.modulate = tint

func reset_combat_state() -> void:
	_hit_invuln_timer = 0.0
	_hit_flash_timer = 0.0
	_update_hit_visuals()

func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity = Vector2.ZERO
		if AudioManager != null:
			AudioManager.set_tracks_moving(false)
	else:
		_wait_fire_release = Input.is_action_pressed("fire")
		_wait_dash_release = Input.is_action_pressed("dash")


func _exit_tree() -> void:
	if AudioManager != null:
		AudioManager.set_tracks_moving(false)

func _physics_process(delta: float) -> void:
	if input_locked or is_eliminated:
		velocity = Vector2.ZERO
		return
	if is_network_proxy:
		return

	var input_dir: Vector2
	var want_dash := false
	var want_fire := false
	var want_bomb := false

	if is_remote_controlled:
		input_dir = _remote_dir
		want_dash = _remote_dash_queued
		want_fire = _remote_firing
		want_bomb = _remote_bomb_queued
		_remote_dash_queued = false
		_remote_bomb_queued = false
	else:
		if _wait_fire_release and not Input.is_action_pressed("fire"):
			_wait_fire_release = false
		if _wait_dash_release and not Input.is_action_pressed("dash"):
			_wait_dash_release = false
		input_dir = Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_up", "move_down"))
		want_dash = not _wait_dash_release and Input.is_action_just_pressed("dash")
		want_fire = not _wait_fire_release and Input.is_action_pressed("fire")
		want_bomb = Input.is_action_just_pressed("bomb")

	if want_dash:
		dash.try_start(input_dir)
	var normal_velocity := movement.velocity_from_input(input_dir)
	velocity = dash.current_velocity(normal_velocity)
	move_and_slide()
	if is_local_controlled() and AudioManager != null:
		AudioManager.set_tracks_moving(velocity.length_squared() > 25.0 and not dash.is_dashing())
	if velocity != Vector2.ZERO:
		hull.frame = hull_frame_for(velocity.angle())
	dash.advance(delta)

	if is_remote_controlled:
		turret.global_rotation = MathUtils.rotate_toward_angle(
			turret.global_rotation, _remote_aim, deg_to_rad(turret.slew_deg_per_sec) * delta
		)
	else:
		turret.aim_at(get_global_mouse_position(), delta)

	if NetworkManager != null and NetworkManager.is_client():
		# Client dự đoán di chuyển; bắn & bomb do Host xử lý thẩm quyền.
		return

	if want_fire:
		weapon.try_fire(turret.muzzle_position(), turret.aim_direction())
	if want_bomb:
		bombs.try_deploy(global_position)


func apply_remote_input(input_dir: Vector2, aim_angle: float, firing: bool, dash_triggered: bool, bomb_triggered: bool) -> void:
	_remote_dir = input_dir
	_remote_aim = aim_angle
	_remote_firing = firing
	if dash_triggered:
		_remote_dash_queued = true
	if bomb_triggered:
		_remote_bomb_queued = true


func apply_network_snapshot(pos: Vector2, turret_rot: float, vel: Vector2) -> void:
	global_position = pos
	velocity = vel
	if turret != null:
		turret.global_rotation = turret_rot
	if hull != null and vel.length_squared() > 1.0:
		hull.frame = hull_frame_for(vel.angle())


func apply_network_health(current_hp: float, max_hp: float) -> void:
	if health == null:
		return
	var prev := health.current_health
	health.max_health = max_hp
	health.current_health = clampf(current_hp, 0.0, max_hp)
	if health.current_health < prev:
		_hit_invuln_timer = Constants.PLAYER_HIT_INVULN_DURATION
		_hit_flash_timer = Constants.PLAYER_HIT_FLASH_DURATION
		_update_hit_visuals()
		if is_local_controlled() and health.current_health > 0.0 and AudioManager != null:
			AudioManager.play_sfx("player_hit")
			if health.current_health <= 1.0:
				AudioManager.play_sfx("siren_alert", -2.5)
	if is_local_controlled():
		EventBus.player_health_changed.emit(health.current_health, health.max_health)


func eliminate() -> void:
	if is_eliminated:
		return
	is_eliminated = true
	velocity = Vector2.ZERO
	_spawn_death_explosion()
	visible = false
	collision_layer = 0
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", true)
	if health != null:
		health.current_health = 0.0
	if is_local_controlled():
		if AudioManager != null:
			AudioManager.set_tracks_moving(false)
		EventBus.player_health_changed.emit(0.0, health.max_health if health != null else Constants.PLAYER_MAX_HEALTH)

## Chọn frame thân xe (0 đến 7) gần nhất với hướng `angle` (radian, 0 = hướng phải, dương = theo chiều kim đồng hồ).
static func hull_frame_for(angle: float) -> int:
	return int(round(fposmod(angle, TAU) / (TAU / 8.0))) % 8

func is_invulnerable() -> bool:
	return dash.is_invulnerable() or _hit_invuln_timer > 0.0

func take_damage(amount: float) -> bool:
	if is_eliminated or is_invulnerable():
		return false
	if NetworkManager != null and NetworkManager.is_client():
		return false
	var taken := health.take_damage(amount)
	if taken:
		_hit_invuln_timer = Constants.PLAYER_HIT_INVULN_DURATION
		_hit_flash_timer = Constants.PLAYER_HIT_FLASH_DURATION
		_update_hit_visuals()
		if is_local_controlled():
			EventBus.player_health_changed.emit(health.current_health, health.max_health)
		if NetworkManager != null and NetworkManager.is_host():
			NetworkManager.broadcast_health_update(player_index, health.current_health, health.max_health)
		if health.current_health <= 0.0:
			if NetworkManager != null and NetworkManager.is_coop():
				NetworkManager.notify_player_health_zero(player_index)
			else:
				_spawn_death_explosion()
				if NetworkManager != null:
					NetworkManager.notify_player_health_zero(player_index)
				else:
					EventBus.player_died.emit()
		else:
			if is_local_controlled() and AudioManager != null:
				AudioManager.play_sfx("player_hit")
				if health.current_health <= 1.0:
					AudioManager.play_sfx("siren_alert", -2.5)
	return taken

func _spawn_death_explosion() -> void:
	if not is_inside_tree():
		return
	var effect := EXPLOSION_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.global_position = global_position
	var effect_layer := get_tree().get_first_node_in_group("effect_layer") as Node2D
	var parent: Node = effect_layer if effect_layer != null else get_parent()
	if parent != null:
		parent.add_child(effect)
